import axios from "axios";
import { getCyberSourceConfig } from "./config";

export interface TransactionStatusResult {
  terminalState: boolean;
  reasonCode: string;
  decision: string;
  gatewayTransactionId: string;
  maskedBrand: string;
  maskedLast4: string;
}

export interface TransactionStatusPending {
  pending: true;
}

export async function queryTransactionStatus(params: {
  attemptId: string;
  transactionId?: string;
  checkoutSessionId?: string;
}): Promise<TransactionStatusResult | TransactionStatusPending> {
  const config = await getCyberSourceConfig("test");

  let transactionId = params.transactionId;

  if (!transactionId && params.checkoutSessionId) {
    try {
      const searchResponse = await axios.get(
        `${config.restApiBaseUrl}/pts/v2/payments/links/${params.checkoutSessionId}`,
        {
          auth: {
            username: config.restApiKey,
            password: config.restApiSecret,
          },
          timeout: 8000,
        }
      );

      if (searchResponse.data?.id) {
        transactionId = searchResponse.data.id;
      }
    } catch {
      // Fall through to pending
    }
  }

  if (!transactionId) {
    return { pending: true };
  }

  try {
    const response = await axios.get(
      `${config.restApiBaseUrl}/pts/v2/payments/${transactionId}`,
      {
        auth: {
          username: config.restApiKey,
          password: config.restApiSecret,
        },
        timeout: 8000,
      }
    );

    const data = response.data;
    const status = data.status as string;
    const decision = data.decision as string;
    const reasonCode = String(data.reasonCode || "");

    const terminalStates = ["AUTHORIZED", "CAPTURED", "DECLINED", "VOIDED"];
    const isTerminal = terminalStates.includes(status) ||
                       reasonCode === "100" ||
                       reasonCode.startsWith("2");

    return {
      terminalState: isTerminal,
      reasonCode,
      decision: decision || "PENDING",
      gatewayTransactionId: transactionId,
      maskedBrand: data.paymentSummary?.card?.type || "",
      maskedLast4: data.paymentSummary?.card?.last4 || "",
    };
  } catch {
    return { pending: true };
  }
}
