import * as crypto from "crypto";
import * as querystring from "querystring";

export interface VerifyResult {
  ok: boolean;
  parsed?: Record<string, string>;
  signedFieldNames?: string[];
}

export function verifyWebhookSignature(
  rawBody: string,
  secretKey: string
): VerifyResult {
  try {
    const parsed = querystring.parse(rawBody);
    const signedFieldNamesStr = parsed.signed_field_names as string | undefined;

    if (!signedFieldNamesStr) {
      return { ok: false };
    }

    const signedFieldNames = signedFieldNamesStr.split(",").map((s) => s.trim());
    const signatureBase = signedFieldNames
      .map((name) => {
        const value = parsed[name as keyof typeof parsed];
        return `${name}=${value ?? ""}`;
      })
      .join(",");

    const expectedSignature = crypto
      .createHmac("sha256", secretKey)
      .update(signatureBase)
      .digest("base64");

    const incomingSignature = parsed.signature as string | undefined;
    if (!incomingSignature) {
      return { ok: false };
    }

    const signatureBuffer = Buffer.from(expectedSignature, "base64");
    const incomingBuffer = Buffer.from(incomingSignature, "base64");

    if (signatureBuffer.length !== incomingBuffer.length) {
      return { ok: false };
    }

    let equal = true;
    for (let i = 0; i < signatureBuffer.length; i++) {
      if (signatureBuffer[i] !== incomingBuffer[i]) {
        equal = false;
        break;
      }
    }

    if (!equal) {
      return { ok: false };
    }

    return { ok: true, parsed: parsed as Record<string, string>, signedFieldNames };
  } catch {
    return { ok: false };
  }
}
