import {
  checkDailyQuota,
  speechProvider,
  trackProvider,
} from "../_shared/provider_usage.ts";
import {
  readBody,
  required,
  type VoiceContext,
  VoiceError,
} from "../_shared/guard.ts";

const maxSamples = 25 * 16000;
export function validateWav(bytes: Uint8Array) {
  if (bytes.length <= 44 || bytes.length > 44 + maxSamples * 2) {
    throw new VoiceError(400, "invalid_audio");
  }
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  const tag = (offset: number) =>
    String.fromCharCode(...bytes.subarray(offset, offset + 4));
  const u32 = (offset: number) => view.getUint32(offset, true);
  const u16 = (offset: number) => view.getUint16(offset, true);
  // Only the uncompressed format emitted by the recorder is accepted.
  if (
    tag(0) !== "RIFF" || u32(4) !== bytes.length - 8 ||
    tag(8) !== "WAVE" || tag(12) !== "fmt " || u32(16) !== 16 ||
    u16(20) !== 1 || u16(22) !== 1 || u32(24) !== 16000 ||
    u32(28) !== 32000 || u16(32) !== 2 || u16(34) !== 16 ||
    tag(36) !== "data" || u32(40) !== bytes.length - 44 ||
    bytes.length % 2 !== 0
  ) {
    throw new VoiceError(400, "invalid_audio");
  }
}

export async function transcribe(request: Request, context: VoiceContext) {
  if (request.headers.get("content-type")?.split(";")[0] !== "audio/wav") {
    throw new VoiceError(415, "unsupported_audio");
  }
  const clip = await readBody(request, 44 + maxSamples * 2);
  validateWav(clip);
  const provider = speechProvider(context, "STT");
  if (!provider) throw new VoiceError(503, "provider_unconfigured");
  await checkDailyQuota(context);
  return trackProvider(context, {
    stage: "stt",
    provider,
    model: "saaras:v4",
    audio_seconds: (clip.length - 44) / 32000,
    input_path: "sarvam_mic",
  }, async () => {
    const apiKey = required(context.env, "SARVAM_API_KEY");
    const form = new FormData();
    form.set(
      "file",
      new Blob([new Uint8Array(clip)], { type: "audio/wav" }),
      "voice.wav",
    );
    form.set("model", "saaras:v4");
    form.set("mode", "codemix");
    form.set("language_code", "unknown");
    const started = performance.now();
    let response: Response;
    try {
      response = await context.fetcher("https://api.sarvam.ai/speech-to-text", {
        method: "POST",
        headers: { "api-subscription-key": apiKey },
        body: form,
        signal: AbortSignal.timeout(12000),
      });
    } catch {
      throw new VoiceError(503, "speech_unavailable");
    }
    if (response.status === 429) throw new VoiceError(503, "speech_busy");
    if (!response.ok) throw new VoiceError(503, "speech_unavailable");
    const result = await response.json().catch(() => null);
    if (
      typeof result?.transcript !== "string" || result.transcript.length > 2000
    ) {
      throw new VoiceError(502, "invalid_transcript");
    }
    const transcript = result.transcript.trim();
    if (!transcript) throw new VoiceError(422, "no_speech");
    return {
      transcript,
      languageCode:
        result.language_code === "hi-IN" || result.language_code === "en-IN"
          ? result.language_code
          : (request.headers.get("x-language-code") === "hi"
            ? "hi-IN"
            : "en-IN"),
      latencyMs: Math.round(performance.now() - started),
    };
  });
}
