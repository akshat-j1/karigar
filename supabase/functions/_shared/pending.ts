import { type VoiceContext, VoiceError } from "./guard.ts";
import type { Field, MutationIntent, Slots } from "./intents.ts";

export type Pending = {
  id: string;
  intent: MutationIntent;
  payload: Slots & { nextField?: Field; recentFields?: Field[][] };
  hmac: string | null;
  expires_at: string;
};

export async function auditRefusal(
  context: VoiceContext,
  tool: string,
  code: string,
) {
  const rejected = new TextEncoder().encode(`${tool}:${code}`);
  const digest = await crypto.subtle.digest("SHA-256", rejected);
  await context.db("saathi_audit_log", {
    user_id: context.userId,
    task_id: context.taskId ?? null,
    tool,
    payload_hash: Array.from(
      new Uint8Array(digest),
      (byte) => byte.toString(16).padStart(2, "0"),
    ).join(""),
    outcome: "refused",
    error_code: code,
  });
}

export async function loadPending(
  context: VoiceContext,
  id: unknown,
): Promise<Pending> {
  if (
    typeof id !== "string" ||
    !/^[\da-f]{8}(?:-[\da-f]{4}){3}-[\da-f]{12}$/i.test(id)
  ) {
    throw new VoiceError(400, "invalid_action");
  }
  const matching = await context.db(
    `pending_actions?id=eq.${id}&user_id=eq.${context.userId}&used_at=is.null&superseded_at=is.null&select=id,intent,payload,hmac,expires_at`,
  ) as Pending[];
  if (!matching[0] || Date.parse(matching[0].expires_at) <= Date.now()) {
    throw new VoiceError(409, "voice_action_unavailable");
  }
  return matching[0];
}
