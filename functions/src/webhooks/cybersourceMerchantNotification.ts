import { verifyWebhookSignature } from "../services/cybersource/verifyWebhook";
import { getCyberSourceConfig } from "../services/cybersource/config";
import { logPaymentEvent } from "../services/logging/paymentLogger";
import { loggerReady } from "../services/logging/ready";
import * as admin from "firebase-admin";
import { onRequest } from "firebase-functions/v2/https";

export const cybersourceMerchantNotification = onRequest(async (req, res) => {
  await loggerReady;
  if (req.method !== "POST") {
    res.status(405).send("Method Not Allowed");
    return;
  }

  const rawBody = req.rawBody?.toString() || "";
  if (!rawBody) {
    logPaymentEvent({
      name: "payment.webhook.received",
      resultCode: "missing_body",
    });
    res.status(400).send("Missing body");
    return;
  }

  logPaymentEvent({
    name: "payment.webhook.received",
    orderId: req.body?.req_reference_number,
    attemptId: req.body?.req_transaction_uuid,
  });

  let secretKey: string;
  try {
    const config = await getCyberSourceConfig("test");
    secretKey = config.secretKey;
  } catch {
    res.status(500).send("Configuration error");
    return;
  }

  const verifyResult = verifyWebhookSignature(rawBody, secretKey);
  if (!verifyResult.ok || !verifyResult.parsed) {
    logPaymentEvent({
      name: "payment.webhook.invalid_signature",
      orderId: req.body?.req_reference_number,
      attemptId: req.body?.req_transaction_uuid,
      resultCode: "invalid_signature",
    });
    res.status(400).send("Invalid signature");
    return;
  }

  const payload = verifyResult.parsed;
  const orderId = payload.req_reference_number as string;
  const attemptId = payload.req_transaction_uuid as string;

  const db = admin.firestore();
  const attemptRef = db.collection("orders").doc(orderId).collection("paymentAttempts").doc(attemptId);

  try {
    const result = await db.runTransaction(async (tx) => {
      const attemptDoc = await tx.get(attemptRef);
      if (!attemptDoc.exists) {
        return { duplicate: true };
      }

      const attemptData = attemptDoc.data()!;
      if (["succeeded", "declined", "failed", "cancelled", "expired"].includes(attemptData.status)) {
        return { duplicate: true };
      }

      const authAmount = parseFloat(payload.auth_amount || "0");
      const reqAmount = parseFloat(payload.req_amount || "0");
      const expectedAmount = attemptData.amount as number;
      if (Math.abs(authAmount - expectedAmount) > 0.01 && Math.abs(reqAmount - expectedAmount) > 0.01) {
        logPaymentEvent({
          name: "payment.webhook.amount_mismatch",
          orderId,
          attemptId,
          resultCode: "amount_mismatch",
        });
        throw new Error("Amount mismatch");
      }

      const decision = payload.decision as string;
      const reasonCode = payload.reason_code as string;
      let newStatus: string;
      let newPaymentState: string;

      if (decision === "ACCEPT" && reasonCode === "100") {
        newStatus = "succeeded";
        newPaymentState = "paid";
      } else if (decision === "DECLINE" || decision === "ERROR") {
        newStatus = reasonCode === "203" ? "declined" : "failed";
        newPaymentState = "failed";
      } else {
        newStatus = "failed";
        newPaymentState = "failed";
      }

      const orderRef = db.collection("orders").doc(orderId);
      const updates: Record<string, unknown> = {
        status: newStatus,
        gatewayDecision: decision,
        gatewayReasonCode: reasonCode,
        gatewayTransactionId: payload.transaction_id,
        maskedCardBrand: payload.req_card_type_name,
        maskedCardLast4: (payload.req_card_number_masked as string | undefined)?.slice(-4) ?? (payload.req_card_suffix as string | undefined),
        resolvedAt: admin.firestore.FieldValue.serverTimestamp(),
        resolvedBy: "webhook",
      };

      tx.update(attemptRef, updates);

      const orderUpdates: Record<string, unknown> = {
        paymentState: newPaymentState,
      };

      if (newPaymentState === "failed") {
        const orderDoc = await tx.get(orderRef);
        const currentCount = orderDoc.data()?.paymentAttemptCount || 0;
        orderUpdates.paymentAttemptCount = currentCount + 1;

        if (currentCount + 1 >= 3) {
          orderUpdates.paymentState = "locked_for_cooldown";
          orderUpdates.cooldownUntil = admin.firestore.Timestamp.fromMillis(Date.now() + 30 * 60 * 1000);
        }
      }

      tx.update(orderRef, orderUpdates);

      return {
        decision,
        reasonCode,
        newStatus,
        newPaymentState,
        resolvedStateTransition: `${attemptData.status}->${newStatus}`,
      };
    });

    if (result.duplicate) {
      logPaymentEvent({
        name: "payment.webhook.duplicate",
        orderId,
        attemptId,
      });
      res.status(200).send("Duplicate");
      return;
    }

    logPaymentEvent({
      name: "payment.webhook.resolved",
      orderId,
      attemptId,
      decision: result.decision,
      reasonCode: result.reasonCode,
      resolvedStateTransition: result.resolvedStateTransition,
    });

    res.status(200).send("OK");
  } catch (e) {
    const message = e instanceof Error ? e.message : String(e);
    console.error("Webhook processing error:", e);
    if (message === "Amount mismatch") {
      res.status(400).send("Bad request");
    } else {
      res.status(500).send("Internal error");
    }
  }
});
