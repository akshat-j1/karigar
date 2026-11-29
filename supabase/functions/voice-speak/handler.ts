import {
  checkDailyQuota,
  speechProvider,
  trackProvider,
} from "../_shared/provider_usage.ts";
import {
  readJson,
  required,
  type VoiceContext,
  VoiceError,
} from "../_shared/guard.ts";

export async function speak(request: Request, context: VoiceContext) {
  const input = await readJson(request);
  if (
    typeof input.text !== "string" || !input.text.trim() ||
    input.text.length > 400 ||
    (input.languageCode !== "hi" && input.languageCode !== "en")
  ) {
    throw new VoiceError(400, "invalid_reply");
  }
  const text = input.text;
  const provider = speechProvider(context, "TTS");
  if (!provider) throw new VoiceError(503, "provider_unconfigured");
  await checkDailyQuota(context);
  return trackProvider(context, {
    stage: "tts",
    provider,
    model: "bulbul:v3",
    chars: [...text].length,
  }, async () => {
    const response = await context.fetcher(
      "https://api.sarvam.ai/text-to-speech",
      {
        method: "POST",
        headers: {
          "api-subscription-key": required(context.env, "SARVAM_API_KEY"),
          "content-type": "application/json",
        },
        body: JSON.stringify({
          text: text,
          language_code: input.languageCode === "hi" ? "hi-IN" : "en-IN",
          model: "bulbul:v3",
          speaker: "shubh",
          output_audio_codec: "mp3",
        }),
        signal: AbortSignal.timeout(8000),
      },
    );
    if (!response.ok) throw new VoiceError(503, "speech_unavailable");
    const payload = await response.json();
    const audio = payload.audios?.[0];
    if (
      typeof audio !== "string" || audio.length > 400000 ||
      !/^[\w+/=]+$/.test(audio)
    ) {
      throw new VoiceError(502, "invalid_audio");
    }
    return { audio, mimeType: "audio/mpeg" };
  });
}
