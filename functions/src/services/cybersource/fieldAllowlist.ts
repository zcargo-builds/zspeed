export const REQUIRED_SIGNED_FIELDS = [
  "access_key",
  "profile_id",
  "transaction_uuid",
  "signed_date_time",
  "locale",
  "transaction_type",
  "reference_number",
  "amount",
  "currency",
  "bill_to_forename",
  "bill_to_surname",
  "bill_to_email",
  "bill_to_phone",
  "bill_to_address_line1",
  "bill_to_address_city",
  "bill_to_address_state",
  "bill_to_address_postal_code",
  "bill_to_address_country",
  "customer_ip_address",
  "customer_browser_screen_height",
  "customer_browser_screen_width",
  "signed_field_names",
  "unsigned_field_names",
];

const SENTINELS = [
  "test", "n/a", "null", "none", "xxx", "dummy",
  "TEST", "N/A", "NULL", "NONE", "XXX", "DUMMY",
  "Test", "N/A", "Null", "None", "Xxx", "Dummy",
];

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const COUNTRY_REGEX = /^[A-Z]{2}$/;
const CURRENCY_REGEX = /^[A-Z]{3}$/;
const AMOUNT_REGEX = /^\d+\.\d{2}$/;
const PHONE_E164_REGEX = /^\+?[1-9]\d{1,14}$/;
const PHONE_EGYPT_REGEX = /^01[0-9]{9}$/;

const SKIP_EMPTY_CHECK = new Set(["bill_to_address_state", "unsigned_field_names", "signed_field_names"]);

export function validateNoDummyValues(fields: Record<string, string>): void {
  const errors: string[] = [];

  for (const [key, value] of Object.entries(fields)) {
    if (value === undefined || value === null) continue;

    const trimmed = value.trim();
    if (trimmed === "") {
      if (!SKIP_EMPTY_CHECK.has(key)) {
        errors.push(`Field '${key}' is empty`);
      }
      continue;
    }

    if (SENTINELS.includes(trimmed)) {
      errors.push(`Field '${key}' has sentinel placeholder value '${trimmed}'`);
      continue;
    }

    switch (key) {
    case "bill_to_email":
      if (!EMAIL_REGEX.test(trimmed)) {
        errors.push(`Field '${key}' fails email format validation`);
      }
      break;
    case "bill_to_address_country":
      if (!COUNTRY_REGEX.test(trimmed)) {
        errors.push(`Field '${key}' must be 2-letter ISO country code`);
      }
      break;
    case "currency":
      if (!CURRENCY_REGEX.test(trimmed)) {
        errors.push(`Field '${key}' must be 3-letter ISO currency code`);
      }
      break;
    case "amount":
      if (!AMOUNT_REGEX.test(trimmed)) {
        errors.push(`Field '${key}' must be decimal with exactly 2 decimal places`);
      }
      break;
    case "bill_to_phone":
      if (!PHONE_E164_REGEX.test(trimmed) && !PHONE_EGYPT_REGEX.test(trimmed)) {
        errors.push(`Field '${key}' must be E.164 format or Egyptian mobile format`);
      }
      break;
    }
  }

  if (errors.length > 0) {
    throw new Error(`Validation failed: ${errors.join("; ")}`);
  }

  const country = fields["bill_to_address_country"];
  const state = fields["bill_to_address_state"];
  const isUsCaCn = country && ["US", "CA", "CN"].includes(country);
  if (isUsCaCn && (!state || state.trim() === "")) {
    throw new Error("Validation failed: State is required for US/CA/CN countries");
  }
}
