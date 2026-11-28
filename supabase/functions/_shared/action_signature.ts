import { type Environment, required, VoiceError } from "./guard.ts";

function canonical(value: unknown): string {
  if (value && typeof value === "object" && !Array.isArray(value)) {
    const row = value as Record<string, unknown>;
    return "{" + Object.keys(row).sort().map((key) =>
      JSON.stringify(key) + ":" + canonical(row[key])
    ).join(",") + "}";
  }
  return JSON.stringify(value);
}

export async function actionMac(
  env: Environment,
  user: string,
  id: string,
  intent: string,
  payload: unknown,
) {
  const keyBytes = new TextEncoder().encode(
    required(env, "ACTION_HMAC_SECRET"),
  );
  if (keyBytes.length < 32) throw new VoiceError(503, "provider_unconfigured");
  const key = await crypto.subtle.importKey(
    "raw",
    keyBytes,
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const content = new TextEncoder().encode(
    canonical({ user, id, intent, payload }),
  );
  const signature = await crypto.subtle.sign("HMAC", key, content);
  return Array.from(
    new Uint8Array(signature),
    (byte) => byte.toString(16).padStart(2, "0"),
  ).join("");
}

export function sameMac(expected: string, actual: string) {
  if (expected.length !== actual.length) return false;
  let diff = 0;
  for (let i = 0; i < expected.length; i++) {
    diff |= expected.charCodeAt(i) ^ actual.charCodeAt(i);
  }
  return diff === 0;
}
