import * as admin from "firebase-admin";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { queryTransactionStatus } from "../services/cybersource/queryTransactionStatus";
import { recordReconciliationJob } from "../services/orders/reconciliationJob";
import { logPaymentEvent } from "../services/logging/paymentLogger";
import { loggerReady } from "../services/logging/ready";

export const reconcilePendingPayments = onSchedule(
  "every 2 minutes",
  async (event) => {
    await loggerReady;
    const db = admin.firestore();
    const jobId = `reconcile-${Date.now()}`;
    const startedAt = new Date();
    const sweptAttemptIds: string[] = [];
    let resolved = 0;
    let stillPending = 0;
    const errors: Array<{ attemptId: string; errorCode: string; message: string }> = [];

    const cutoff = new Date(Date.now() - 90 * 1000);

    const pendingSnapshot = await db
      .collection("orders")
      .where("paymentState", "==", "pending_gateway")
      .get();

    for (const orderDoc of pendingSnapshot.docs) {
      const orderData = orderDoc.data();
      const activeAttemptId = orderData.activePaymentAttemptId;

      if (!activeAttemptId) continue;

      const attemptRef = db
        .collection("orders")
        .doc(orderDoc.id)
        .collection("paymentAttempts")
        .doc(activeAttemptId);

      const attemptDoc = await attemptRef.get();
      if (!attemptDoc.exists) continue;

      const attemptData = attemptDoc.data()!;
      const createdAt = attemptData.createdAt as admin.firestore.Timestamp;

      if (createdAt.toDate() > cutoff) continue;

      sweptAttemptIds.push(activeAttemptId);

      try {
        const statusResult = await queryTransactionStatus({
          attemptId: activeAttemptId,
          transactionId: attemptData.gatewayTransactionId,
          checkoutSessionId: attemptData.checkoutSessionId,
        });

        if ("pending" in statusResult) {
          stillPending++;
          continue;
        }

        const decision = statusResult.decision.toLowerCase();
        let newStatus: string;
        let newPaymentState: string;

        if (decision === "accept" || decision === "captured") {
          newStatus = "succeeded";
          newPaymentState = "paid";
        } else if (decision === "decline") {
          newStatus = "declined";
          newPaymentState = "failed";
        } else {
          newStatus = "failed";
          newPaymentState = "failed";
        }

        await db.runTransaction(async (tx) => {
          const freshAttempt = await tx.get(attemptRef);
          const freshOrder = await tx.get(orderDoc.ref);
          if (!freshAttempt.exists || !freshOrder.exists) return;

          const freshOrderData = freshOrder.data()!;

          tx.update(attemptRef, {
            status: newStatus,
            gatewayDecision: statusResult.decision,
            gatewayReasonCode: statusResult.reasonCode,
            gatewayTransactionId: statusResult.gatewayTransactionId,
            maskedCardBrand: statusResult.maskedBrand,
            maskedCardLast4: statusResult.maskedLast4,
            resolvedAt: admin.firestore.FieldValue.serverTimestamp(),
            resolvedBy: "status_query",
          });

          const orderUpdates: Record<string, unknown> = {
            paymentState: newPaymentState,
          };

          if (newPaymentState === "failed") {
            const currentCount = (freshOrderData.paymentAttemptCount as number) || 0;
            orderUpdates.paymentAttemptCount = currentCount + 1;

            if (currentCount + 1 >= 3) {
              orderUpdates.paymentState = "locked_for_cooldown";
              orderUpdates.cooldownUntil = admin.firestore.Timestamp.fromMillis(Date.now() + 30 * 60 * 1000);
            }
          }

          tx.update(orderDoc.ref, orderUpdates);
        });

        resolved++;

        logPaymentEvent({
          name: "payment.webhook.resolved",
          orderId: orderDoc.id,
          attemptId: activeAttemptId,
          decision: statusResult.decision,
          reasonCode: statusResult.reasonCode,
          resolvedStateTransition: `${attemptData.status}->${newStatus}`,
        });
      } catch (e) {
        errors.push({
          attemptId: activeAttemptId,
          errorCode: "reconciliation_error",
          message: e instanceof Error ? e.message : "Unknown error",
        });
      }
    }

    await recordReconciliationJob({
      jobId,
      startedAt,
      finishedAt: new Date(),
      sweptAttemptIds,
      resolved,
      stillPending,
      errors,
    });

    logPaymentEvent({
      name: "payment.reconciler.run",
      orderId: undefined,
      resultCode: `resolved:${resolved}/stillPending:${stillPending}`,
    });

    console.log(`Reconciliation job ${jobId} completed: ${resolved} resolved, ${stillPending} still pending, ${errors.length} errors`);
  }
);
