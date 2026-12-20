import * as admin from "firebase-admin";
import * as crypto from "crypto";
import { onCall, HttpsError } from "firebase-functions/v2/https";
import { z } from "zod";
import { assertCustomerOwnsOrder } from "../middleware/enforceCustomerRole";
import { assertUserNotBlocked } from "../middleware/assertUserNotBlocked";
import { buildSignedFields } from "../services/cybersource/signRequest";
import { revalidateCartForPayment } from "../services/orders/revalidateCartForPayment";
import { applyAttemptCapIfNeeded } from "../services/orders/lockOrderAfterAttemptCap";
import { logPaymentEvent } from "../services/logging/paymentLogger";
import { loggerReady } from "../services/logging/ready";

const RequestSchema = z.object({
  orderId: z.string(),
  locale: z.enum(["en", "ar"]).default("en"),
  deviceContext: z.object({
    ipAddress: z.string(),
    viewportHeight: z.number(),
    viewportWidth: z.number(),
    userAgent: z.string(),
  }),
});

interface CustomerProfile {
  firstName: string;
  lastName: string;
  email: string;
  phone: string;
  addressLine1: string;
  city: string;
  state: string;
  postalCode: string;
  country: string;
}

export const createCheckoutSession = onCall(async (request) => {
  await loggerReady;
  const authContext = request.auth;
  if (!authContext) {
    throw new HttpsError("unauthenticated", "User is not authenticated");
  }

  const db = admin.firestore();

  // Enforcement: Block banned, suspended, or blacklisted users
  const userData = await assertUserNotBlocked(authContext.uid, db);

  const role = authContext.token?.role;
  let isForbidden = Boolean(role && role.toLowerCase() !== "customer");
  if (!isForbidden && userData) {
    const userType = userData.type;
    if (userType && userType.toLowerCase() !== "customer") {
      isForbidden = true;
    }
  }
  if (isForbidden) {
    logPaymentEvent({
      name: "payment.session.rejected",
      orderId: request.data.orderId,
      reasonCode: "role_forbidden",
    });
    throw new HttpsError("permission-denied", "Only customers can create checkout sessions");
  }

  const parseResult = RequestSchema.safeParse(request.data);
  if (!parseResult.success) {
    throw new HttpsError("invalid-argument", "Invalid request body");
  }

  const { orderId, locale, deviceContext } = parseResult.data;

  let orderData;
  try {
    orderData = await assertCustomerOwnsOrder({ uid: authContext.uid, token: authContext.token }, orderId, db);
  } catch (e) {
    if (e instanceof HttpsError) throw e;
    throw new HttpsError("internal", "Failed to verify order ownership");
  }

  const validStates = ["unpaid", "failed"];
  if (!validStates.includes(orderData.paymentState)) {
    logPaymentEvent({
      name: "payment.session.rejected",
      orderId,
      reasonCode: "invalid_order_state",
    });
    throw new HttpsError("failed-precondition", `Order is in ${orderData.paymentState} state`);
  }

  if (orderData.cooldownUntil && orderData.cooldownUntil.toDate() > new Date()) {
    logPaymentEvent({
      name: "payment.session.rejected",
      orderId,
      reasonCode: "order_locked_for_cooldown",
    });
    throw new HttpsError("failed-precondition", "order_locked_for_cooldown");
  }

  const paymentAttemptCount = orderData.paymentAttemptCount || 0;
  if (paymentAttemptCount >= 3) {
    logPaymentEvent({
      name: "payment.session.rejected",
      orderId,
      reasonCode: "attempt_cap_reached",
    });
    throw new HttpsError("failed-precondition", "attempt_cap_reached");
  }

  const cartValidation = await revalidateCartForPayment(orderId, db);
  if (!cartValidation.ok) {
    throw new HttpsError("failed-precondition", "cart_changed", cartValidation.diff);
  }

  const customerProfile = await db.collection("users").doc(authContext.uid).get();
  const profileData = customerProfile.data() as CustomerProfile | undefined;

  const requiredFields = ["firstName", "lastName", "email", "phone", "addressLine1", "city", "postalCode", "country"];
  const missingFields = requiredFields.filter((f) => !profileData?.[f as keyof CustomerProfile]);

  if (missingFields.length > 0) {
    logPaymentEvent({
      name: "payment.session.rejected",
      orderId,
      reasonCode: "billing_profile_incomplete",
    });
    throw new HttpsError("failed-precondition", "billing_profile_incomplete", { missingFields });
  }

  const rawForwardedFor = request.rawRequest?.headers?.["x-forwarded-for"];
  const forwardedIp = Array.isArray(rawForwardedFor) ?
    rawForwardedFor[0] :
    typeof rawForwardedFor === "string" ?
      rawForwardedFor.split(",")[0] :
      undefined;
  const serverIp = forwardedIp || request.rawRequest?.ip || deviceContext.ipAddress;

  const attemptId = crypto.randomUUID();
  const amount = (orderData.total as number).toFixed(2);
  const currency = "EGP";

  let signedFieldsResult;
  try {
    signedFieldsResult = await buildSignedFields({
      orderId,
      amount,
      currency,
      locale,
      customerProfile: {
        firstName: profileData!.firstName,
        lastName: profileData!.lastName,
        email: profileData!.email,
        phone: profileData!.phone,
        addressLine1: profileData!.addressLine1,
        city: profileData!.city,
        state: profileData!.state || "",
        postalCode: profileData!.postalCode,
        country: profileData!.country,
      },
      deviceContext: {
        ipAddress: serverIp,
        viewportHeight: deviceContext.viewportHeight,
        viewportWidth: deviceContext.viewportWidth,
        userAgent: deviceContext.userAgent,
      },
      env: "test",
    });
  } catch (e) {
    throw new HttpsError("internal", "Failed to build signed fields");
  }

  const expiresAt = new Date(Date.now() + 15 * 60 * 1000);

  await db.runTransaction(async (tx) => {
    const orderRef = db.collection("orders").doc(orderId);
    const capResult = await applyAttemptCapIfNeeded(orderRef, tx);
    if (capResult.locked) {
      throw new HttpsError("failed-precondition", "attempt_cap_reached");
    }

    const attemptRef = db.collection("orders").doc(orderId).collection("paymentAttempts").doc(attemptId);
    tx.create(attemptRef, {
      attemptId,
      orderId,
      customerId: authContext.uid,
      status: "initiated",
      amount: orderData.total,
      currency: "EGP",
      checkoutSessionId: signedFieldsResult.fields.transaction_uuid,
      cartSnapshotHash: cartValidation.cartSnapshotHash,
      deviceContext: {
        ipAddress: serverIp,
        viewportHeight: deviceContext.viewportHeight,
        viewportWidth: deviceContext.viewportWidth,
        userAgent: deviceContext.userAgent,
      },
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      expiresAt,
      idempotencyKey: `${orderId}:${paymentAttemptCount + 1}`,
    });

    tx.update(orderRef, {
      paymentState: "pending_gateway",
      activePaymentAttemptId: attemptId,
      cartSnapshotHash: cartValidation.cartSnapshotHash,
    });
  });

  return {
    attemptId,
    checkoutSession: {
      endpointUrl: signedFieldsResult.endpointUrl,
      signedFields: signedFieldsResult.fields,
      expiresAt: expiresAt.toISOString(),
    },
  };
});
