import { type VoiceContext, VoiceError } from "../_shared/guard.ts";
import { transcribe } from "./handler.ts";

function request() {
  const header = new Uint8Array(46);
  const view = new DataView(header.buffer);
  for (
    const [offset, tag] of [[0, "RIFF"], [8, "WAVE"], [12, "fmt "], [
      36,
      "data",
    ]] as const
  ) {
    header.set(new TextEncoder().encode(tag), offset);
  }
  for (
    const [offset, value] of [[4, 38], [16, 16], [24, 16000], [28, 32000], [
      40,
      2,
    ]]
  ) {
    view.setUint32(offset, value, true);
  }
  for (const [offset, value] of [[20, 1], [22, 1], [32, 2], [34, 16]]) {
    view.setUint16(offset, value, true);
  }
  return new Request("https://example.test", {
    method: "POST",
    headers: { "content-type": "audio/wav" },
    body: header,
  });
}

const stub: VoiceContext = {
  userId: "fixture",
  token: "fixture",
  env: (name) => name === "SARVAM_API_KEY" ? "fixture" : undefined,
  db: async () => true,
  fetcher: fetch,
};
Deno.test("uses Saaras codemix with a bounded WAV upload", async () => {
  const result = await transcribe(request(), {
    ...stub,
    fetcher: async (url, options) => {
      const form = options?.body as FormData;
      if (
        url !== "https://api.sarvam.ai/speech-to-text" ||
        form.get("model") !== "saaras:v4" ||
        form.get("mode") !== "codemix" || (form.get("file") as File).size !== 46
      ) throw new Error("request shape");
      return Response.json({ transcript: "पच्चीस रुपये", language_code: "hi-IN" });
    },
  });
  if (result.transcript !== "पच्चीस रुपये" || result.languageCode !== "hi-IN") {
    throw Error("response shape");
  }
});

Deno.test("maps upstream limits without forwarding response content", async () => {
  try {
    await transcribe(request(), {
      ...stub,
      fetcher: async () => new Response("private", { status: 429 }),
    });
  } catch (error) {
    if (error instanceof VoiceError && error.code === "speech_busy") return;
    throw error;
  }
  throw Error("missing provider error");
});
