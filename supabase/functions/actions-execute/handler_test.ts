import { actionMac } from "../_shared/action_signature.ts";
import { type VoiceContext, VoiceError } from "../_shared/guard.ts";
import { execute } from "./handler.ts";

Deno.test("tampered stored price cannot reach the business RPC", async () => {
  const userId = "73000000-0000-0000-0000-000000000001";
  const id = "73000000-0000-0000-0000-000000000002";
  const env = (name: string) =>
    name === "ACTION_HMAC_SECRET"
      ? "offline-test-signing-value-for-fixtures"
      : undefined;
  const original = { productId: "bowl", price: 300 };
  const hmac = await actionMac(env, userId, id, "updateProductPrice", original);
  const context: VoiceContext = {
    userId,
    env,
    token: "fixture",
    fetcher: () => {
      throw Error("network disabled");
    },
    db: async (path) => {
      if (path === "saathi_audit_log") return null;
      if (!path.startsWith("pending_actions?")) {
        throw Error("tampered action reached the RPC");
      }
      return [{
        id,
        intent: "updateProductPrice",
        payload: { ...original, price: 900 },
        hmac,
        expires_at: new Date(Date.now() + 60000).toISOString(),
      }];
    },
  };
  try {
    await execute(
      new Request("https://fixture.example.test", {
        method: "POST",
        body: JSON.stringify({ pendingActionId: id, decision: true }),
      }),
      context,
    );
  } catch (error) {
    if (error instanceof VoiceError && error.status === 409) return;
    throw error;
  }
  throw Error("tampered payload was accepted");
});

Deno.test("malformed, expired and failed confirmations each leave one refusal record", async () => {
  const userId = "73000000-0000-0000-0000-000000000001";
  const id = "73000000-0000-0000-0000-000000000002";
  const env = () => "offline-test-signing-value-for-fixtures";
  const payload = { productId: "fixture", price: 300 };
  const hmac = await actionMac(env, userId, id, "updateProductPrice", payload);
  for (const test of ["malformed", "expired", "downstream"]) {
    const records: Record<string, unknown>[] = [];
    const context: VoiceContext = {
      userId,
      env,
      token: "fixture",
      fetcher: () => { throw Error("network disabled"); },
      db: async (path, body) => {
        if (path === "saathi_audit_log") {
          records.push(body as Record<string, unknown>);
          return null;
        }
        if (path.startsWith("pending_actions?")) {
          return [{
            id, intent: "updateProductPrice", payload, hmac,
            expires_at: new Date(Date.now() + (test === "expired" ? -1000 : 60000)).toISOString(),
          }];
        }
        throw new VoiceError(409, "voice_action_unavailable");
      },
    };
    const status = await execute(new Request("https://fixture.example.test", {
      method: "POST",
      body: JSON.stringify(test === "malformed" ? {} : { pendingActionId: id, decision: true }),
    }), context).then(() => 200, (error) => (error as VoiceError).status);
    if (status !== (test === "malformed" ? 400 : 409) ||
      records.length !== 1 || records[0].outcome !== "refused") {
      throw Error(`Missing refusal for ${test}`);
    }
  }
});
