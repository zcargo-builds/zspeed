import * as admin from "firebase-admin";
import { SecretManagerServiceClient } from "@google-cloud/secret-manager";

const CACHE: Record<string, unknown> = {};

export interface CyberSourceConfig {
  accessKey: string;
  profileId: string;
  secretKey: string;
  restApiKey: string;
  restApiSecret: string;
  endpointUrl: string;
  restApiBaseUrl: string;
}

async function getSecret(secretName: string): Promise<string> {
  const projectId = process.env.GCP_PROJECT || admin.instanceId().app.options.projectId;
  const client = new SecretManagerServiceClient();
  const secretResourceName = `projects/${projectId}/secrets/${secretName}/versions/latest`;

  try {
    const [version] = await client.accessSecretVersion({ name: secretResourceName });
    const payload = version.payload?.data?.toString();
    if (payload) return payload;
  } catch {
    // Fall through to Firestore fallback
  }

  const doc = await admin.firestore().collection("sys_settings").doc("secrets").get();
  if (doc.exists && doc.data()?.[secretName]) {
    return doc.data()![secretName];
  }
  throw new Error(`Secret ${secretName} not found`);
}

export async function getCyberSourceConfig(env: "test" | "prod"): Promise<CyberSourceConfig> {
  const cacheKey = `cybersource_${env}`;
  if (CACHE[cacheKey]) {
    return CACHE[cacheKey] as CyberSourceConfig;
  }

  const prefix = `cybersource-${env}`;
  const [accessKey, profileId, secretKey, restApiKey, restApiSecret] = await Promise.all([
    getSecret(`${prefix}-access-key`),
    getSecret(`${prefix}-profile-id`),
    getSecret(`${prefix}-secret-key`),
    getSecret(`${prefix}-rest-api-key`),
    getSecret(`${prefix}-rest-shared-secret`),
  ]);

  const endpointUrl = env === "test" ?
    "https://testsecureacceptance.cybersource.com/pay" :
    "https://secureacceptance.cybersource.com/pay";

  const restApiBaseUrl = env === "test" ?
    "https://apitest.cybersource.com" :
    "https://api.cybersource.com";

  const config: CyberSourceConfig = {
    accessKey,
    profileId,
    secretKey,
    restApiKey,
    restApiSecret,
    endpointUrl,
    restApiBaseUrl,
  };

  CACHE[cacheKey] = config;
  return config;
}
