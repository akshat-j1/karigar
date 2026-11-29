import { readJson, type VoiceContext, VoiceError } from "../_shared/guard.ts";
import { actionMac, sameMac } from "../_shared/action_signature.ts";
import { auditRefusal, loadPending } from "../_shared/pending.ts";
import { isMutation } from "../_shared/intents.ts";

export async function execute(request: Request, context: VoiceContext) {
  const input = await readJson(request);
  if (
    Object.keys(input).some((key) =>
      key !== "pendingActionId" && key !== "decision"
    ) ||
    typeof input.decision !== "boolean"
  ) throw new VoiceError(400, "invalid_action");
  const pending = await loadPending(context, input.pendingActionId);
  if (!isMutation(pending.intent)) {
    await auditRefusal(context, "actions-execute", "action_refused");
    throw new VoiceError(409, "voice_action_unavailable");
  }
  const expected = await actionMac(
    context.env,
    context.userId,
    pending.id,
    pending.intent,
    pending.payload,
  );
  if (!pending.hmac || !sameMac(expected, pending.hmac)) {
    await auditRefusal(context, pending.intent, "confirmation_unavailable");
    throw new VoiceError(409, "voice_action_unavailable");
  }
  return context.db("rpc/execute_voice_action", {
    p_id: pending.id,
    p_decision: input.decision,
    p_hmac: expected,
  }, true);
}
