import { speak } from "./handler.ts";

Deno.test("spoken replies use the optional Hindi Bulbul MP3 contract", async () => {
  const result = await speak(
    new Request("https://fixture.example.test", {
      method: "POST",
      body: JSON.stringify({ text: "आज कोई ऑर्डर नहीं है।", languageCode: "hi" }),
    }),
    {
      userId: "fixture",
      token: "fixture",
      env: (name) => name === "SARVAM_API_KEY" ? "fixture" : undefined,
      db: async () => true,
      fetcher: async (url, options) => {
        const body = JSON.parse(String(options?.body));
        if (
          url !== "https://api.sarvam.ai/text-to-speech" ||
          body.model !== "bulbul:v3" ||
          body.language_code !== "hi-IN" || body.output_audio_codec !== "mp3"
        ) {
          throw new Error("unexpected synthesis request");
        }
        return Response.json({ audios: ["Zml4dHVyZQ=="] });
      },
    },
  );
  if (result.mimeType !== "audio/mpeg" || result.audio !== "Zml4dHVyZQ==") {
    throw Error("unexpected audio");
  }
});
