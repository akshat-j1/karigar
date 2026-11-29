import { readJson, type VoiceContext, VoiceError } from "../_shared/guard.ts";
import { actionMac, sameMac } from "../_shared/action_signature.ts";
import { loadPending } from "../_shared/pending.ts";
import { auditRefusal } from "../_shared/refusal_audit.ts";
import { isMutation, permission } from "../_shared/intents.ts";

export async function execute(request: Request, context: VoiceContext) {
  let tool = "actions-execute";
  try {
    const input = await readJson(request);
    if (
      Object.keys(input).some((key) =>
        key !== "pendingActionId" && key !== "decision"
      ) ||
      typeof input.decision !== "boolean"
    ) throw new VoiceError(400, "invalid_action");
    const pending = await loadPending(context, input.pendingActionId);
    if (permission(pending.intent)) tool = pending.intent;
    if (!isMutation(pending.intent) || !pending.hmac) {
      throw new VoiceError(409, "voice_action_unavailable");
    }
    const expected = await actionMac(
      context.env,
      context.userId,
      pending.id,
      pending.intent,
      pending.payload,
    );
    if (!sameMac(expected, pending.hmac)) {
      throw new VoiceError(409, "voice_action_unavailable");
    }
    return await context.db("rpc/execute_voice_action", {
      p_id: pending.id,
      p_decision: input.decision,
      p_hmac: expected,
    }, true);
  } catch (error) {
    await auditRefusal(
      context,
      tool,
      error instanceof VoiceError ? error.code : "backend_unavailable",
    );
    throw error;
  }
}
