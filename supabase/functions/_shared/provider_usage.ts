import { type VoiceContext, VoiceError } from "./guard.ts";

export type VoiceInputPath = "sarvam_mic" | "typed_or_flow";

type Usage = {
  stage: "stt" | "llm" | "tts";
  provider: string;
  model: string;
  input_tokens?: number;
  output_tokens?: number;
  audio_seconds?: number;
  chars?: number;
  input_path?: VoiceInputPath;
};

export function speechProvider(
  context: VoiceContext,
  stage: "STT" | "TTS",
): string | null {
  const provider = context.env(`${stage}_PROVIDER`) ?? "sarvam";
  return provider === "sarvam" && context.env("SARVAM_API_KEY")
    ? provider
    : null;
}

export async function trackProvider<T>(
  context: VoiceContext,
  usage: Usage,
  call: () => Promise<T>,
): Promise<T> {
  const started = performance.now();
  let ok = false;
  try {
    const result = await call();
    ok = result !== null;
    return result;
  } finally {
    await context.db("ai_usage_events", {
      user_id: context.userId,
      task_id: context.taskId ?? crypto.randomUUID(),
      ...usage,
      latency_ms: Math.round(performance.now() - started),
      ok,
    }).catch(() => {
      console.warn("voice usage write failed", usage.stage);
    });
  }
}

export async function checkDailyQuota(context: VoiceContext) {
  if (
    await context.db("rpc/consume_voice_daily_quota", {
      p_user: context.userId,
    }) !== true
  ) {
    throw new VoiceError(429, "daily_voice_quota");
  }
}
