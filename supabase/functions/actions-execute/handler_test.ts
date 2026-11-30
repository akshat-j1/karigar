import { actionMac } from "../_shared/action_signature.ts";
import { type VoiceContext, VoiceError } from "../_shared/guard.ts";
import { execute } from "./handler.ts";
import { intents, isMutation } from "../_shared/intents.ts";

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

Deno.test("every registered write refuses missing, expired, replayed, foreign and changed confirmations", async () => {
  const owner = "73000000-0000-0000-0000-000000000001";
  const other = "73000000-0000-0000-0000-000000000002";
  const id = "73000000-0000-0000-0000-000000000010";
  const env = () => "offline-test-signing-value-for-fixtures";
  const writes = intents.filter(isMutation);
  if (writes.length !== 8) throw Error("Audit the changed write registry");
  for (const intent of writes) {
    const payload = { name: "Synthetic owner record" };
    const hmac = await actionMac(env, owner, id, intent, payload);
    for (const scenario of ["missing", "expired", "replayed", "foreign", "changed"] as const) {
      const actor = scenario === "foreign" ? other : owner;
      const audit: Record<string, unknown>[] = [];
      let writeAttempts = 0;
      const context: VoiceContext = {
        userId: actor, token: "fixture", env,
        fetcher: () => { throw Error("network disabled"); },
        db: async (path, body) => {
          if (path === "saathi_audit_log") {
            audit.push(body as Record<string, unknown>);
            return null;
          }
          if (path.startsWith("pending_actions?")) {
            if (scenario === "foreign" && path.includes(`&user_id=eq.${other}&`)) return [];
            if (scenario === "replayed" && path.includes("&used_at=is.null&")) return [];
            return [{
              id, intent, hmac,
              payload: scenario === "changed" ? { name: "Modified data" } : payload,
              expires_at: new Date(Date.now() + (scenario === "expired" ? -1000 : 60000)).toISOString(),
            }];
          }
          writeAttempts++;
          throw Error("A rejected confirmation reached the write boundary");
        },
      };
      const status = await execute(new Request("https://fixture.example.test", {
        method: "POST",
        body: JSON.stringify(scenario === "missing" ? { decision: true } : { pendingActionId: id, decision: true }),
      }), context).then(() => 200, (error) => (error as VoiceError).status);
      if (status !== (scenario === "missing" ? 400 : 409) || writeAttempts !== 0 ||
        audit.length !== 1 || audit[0].outcome !== "refused" || audit[0].user_id !== actor) {
        throw Error(`Confirmation audit failed for ${intent}/${scenario}`);
      }
    }
  }
  console.log("40/40 forbidden confirmation cases audited; zero write RPC calls");
});
