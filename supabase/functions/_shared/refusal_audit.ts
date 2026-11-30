import type { VoiceContext } from "./guard.ts";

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
