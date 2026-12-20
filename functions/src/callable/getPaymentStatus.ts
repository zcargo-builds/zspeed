import * as admin from "firebase-admin";
import { onCall, HttpsError } from "firebase-functions/v2/https";
import { z } from "zod";
import { assertCustomerOwnsOrder } from "../middleware/enforceCustomerRole";
import { queryTransactionStatus } from "../services/cybersource/queryTransactionStatus";
import { logPaymentEvent } from "../services/logging/paymentLogger";
import { loggerReady } from "../services/logging/ready";

const RequestSchema = z.object({
  orderId: z.string(),
  attemptId: z.string(),
});

export const getPaymentStatus = onCall(async (request) => {
  await loggerReady;
  const authContext = request.auth;
  if (!authContext) {
    throw new HttpsError("unauthenticated", "User is not authenticated");
  }

  const parseResult = RequestSchema.safeParse(request.data);
  if (!parseResult.success) {
    throw new HttpsError("invalid-argument", "Invalid request body");
  }

  const { orderId, attemptId } = parseResult.data;

  const db = admin.firestore();

  try {
    await assertCustomerOwnsOrder({ uid: authContext.uid, token: authContext.token }, orderId, db);
  } catch (e) {
    if (e instanceof HttpsError) throw e;
    throw new HttpsError("internal", "Failed to verify order ownership");
  }

  const attemptRef = db.collection("orders").doc(orderId).collection("paymentAttempts").doc(attemptId);
  const attemptDoc = await attemptRef.get();

  if (!attemptDoc.exists) {
    throw new HttpsError("not-found", "Payment attempt not found");
  }

  const attemptData = attemptDoc.data()!;
  const status = attemptData.status as string;

  const terminalStatuses = ["succeeded", "declined", "failed", "cancelled", "expired"];
  if (terminalStatuses.includes(status)) {
    logPaymentEvent({
      name: "payment.status.read",
      orderId,
      attemptId,
      resultCode: status,
    });

    return {
      status,
      order: {
        orderId,
        paymentState: attemptData.paymentState || "pending_gateway",
        paymentAttemptCount: attemptData.paymentAttemptCount || 0,
        cooldownUntil: attemptData.cooldownUntil?.toDate?.()?.toISOString() || null,
      },
      attempt: {
        attemptId,
        amount: attemptData.amount,
        currency: attemptData.currency,
        maskedCardBrand: attemptData.maskedCardBrand || null,
        maskedCardLast4: attemptData.maskedCardLast4 || null,
        resolvedBy: attemptData.resolvedBy || null,
        reasonCode: attemptData.gatewayReasonCode || null,
      },
    };
  }

  const createdAt = attemptData.createdAt as admin.firestore.Timestamp;
  const ageMs = Date.now() - createdAt.toDate().getTime();

  if (ageMs > 20000) {
    const statusResult = await queryTransactionStatus({
      attemptId,
      transactionId: attemptData.gatewayTransactionId,
      checkoutSessionId: attemptData.checkoutSessionId,
    });

    if ("pending" in statusResult) {
      logPaymentEvent({
        name: "payment.status.read",
        orderId,
        attemptId,
        resultCode: "pending_gateway",
        triggeredFallbackQuery: true,
      });

      return {
        status: "pending_gateway",
        order: {
          orderId,
          paymentState: "pending_gateway",
          paymentAttemptCount: attemptData.paymentAttemptCount || 0,
          cooldownUntil: null,
        },
        attempt: {
          attemptId,
          amount: attemptData.amount,
          currency: attemptData.currency,
          maskedCardBrand: null,
          maskedCardLast4: null,
          resolvedBy: null,
          reasonCode: null,
        },
        pollAfterMs: 3000,
      };
    }

    await db.runTransaction(async (tx) => {
      const updates: Record<string, unknown> = {
        status: statusResult.terminalState ? statusResult.decision.toLowerCase() : "pending_gateway",
        gatewayDecision: statusResult.decision,
        gatewayReasonCode: statusResult.reasonCode,
        gatewayTransactionId: statusResult.gatewayTransactionId,
        maskedCardBrand: statusResult.maskedBrand,
        maskedCardLast4: statusResult.maskedLast4,
        resolvedAt: admin.firestore.FieldValue.serverTimestamp(),
        resolvedBy: "status_query",
      };
      tx.update(attemptRef, updates);
    });

    logPaymentEvent({
      name: "payment.status.read",
      orderId,
      attemptId,
      resultCode: statusResult.decision.toLowerCase(),
      triggeredFallbackQuery: true,
    });

    return {
      status: statusResult.decision.toLowerCase(),
      order: {
        orderId,
        paymentState: statusResult.terminalState ? "paid" : "pending_gateway",
        paymentAttemptCount: attemptData.paymentAttemptCount || 0,
        cooldownUntil: null,
      },
      attempt: {
        attemptId,
        amount: attemptData.amount,
        currency: attemptData.currency,
        maskedCardBrand: statusResult.maskedBrand || null,
        maskedCardLast4: statusResult.maskedLast4 || null,
        resolvedBy: "status_query",
        reasonCode: statusResult.reasonCode,
      },
    };
  }

  return {
    status: "pending_gateway",
    order: {
      orderId,
      paymentState: "pending_gateway",
      paymentAttemptCount: attemptData.paymentAttemptCount || 0,
      cooldownUntil: null,
    },
    attempt: {
      attemptId,
      amount: attemptData.amount,
      currency: attemptData.currency,
      maskedCardBrand: null,
      maskedCardLast4: null,
      resolvedBy: null,
      reasonCode: null,
    },
    pollAfterMs: 3000,
  };
});
