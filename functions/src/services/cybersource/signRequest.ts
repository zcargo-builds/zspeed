import * as crypto from "crypto";
import { validateNoDummyValues } from "./fieldAllowlist";
import { getCyberSourceConfig } from "./config";

export const TRANSACTION_TYPE = "sale";

export interface SignedFieldsResult {
  fields: Record<string, string>;
  signature: string;
  signedFieldNames: string[];
  endpointUrl: string;
}

export async function buildSignedFields(params: {
  orderId: string;
  amount: string;
  currency: string;
  locale: "en" | "ar";
  customerProfile: {
    firstName: string;
    lastName: string;
    email: string;
    phone: string;
    addressLine1: string;
    city: string;
    state: string;
    postalCode: string;
    country: string;
  };
  deviceContext: {
    ipAddress: string;
    viewportHeight: number;
    viewportWidth: number;
    userAgent: string;
  };
  env: "test" | "prod";
}): Promise<SignedFieldsResult> {
  const config = await getCyberSourceConfig(params.env);
  const transactionUuid = crypto.randomUUID();
  const signedDateTime = new Date().toISOString().replace(/\.\d{3}Z$/, "Z");

  const fields: Record<string, string> = {
    access_key: config.accessKey,
    profile_id: config.profileId,
    transaction_uuid: transactionUuid,
    signed_date_time: signedDateTime,
    locale: params.locale,
    transaction_type: TRANSACTION_TYPE,
    reference_number: params.orderId,
    amount: params.amount,
    currency: params.currency,
    bill_to_forename: params.customerProfile.firstName,
    bill_to_surname: params.customerProfile.lastName,
    bill_to_email: params.customerProfile.email,
    bill_to_phone: params.customerProfile.phone,
    bill_to_address_line1: params.customerProfile.addressLine1,
    bill_to_address_city: params.customerProfile.city,
    bill_to_address_state: params.customerProfile.state || "",
    bill_to_address_postal_code: params.customerProfile.postalCode,
    bill_to_address_country: params.customerProfile.country,
    customer_ip_address: params.deviceContext.ipAddress,
    customer_browser_screen_height: String(params.deviceContext.viewportHeight),
    customer_browser_screen_width: String(params.deviceContext.viewportWidth),
    signed_field_names: "",
    unsigned_field_names: "",
  };

  validateNoDummyValues(fields);

  const signedFieldNames = Object.keys(fields).filter(
    (k) => k !== "signed_field_names" && k !== "unsigned_field_names"
  );

  fields.signed_field_names = signedFieldNames.join(",");
  fields.unsigned_field_names = "";

  const signatureBase = signedFieldNames.map((name) => `${name}=${fields[name]}`).join(",");
  const signature = crypto
    .createHmac("sha256", config.secretKey)
    .update(signatureBase)
    .digest("base64");

  fields.signature = signature;

  return { fields, signature, signedFieldNames, endpointUrl: config.endpointUrl };
}
