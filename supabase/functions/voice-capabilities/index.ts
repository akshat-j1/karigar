import { guard } from "../_shared/guard.ts";

Deno.serve(guard("voice-capabilities", async (_request, { env }) => ({
  transcription: Boolean(env("SARVAM_API_KEY")),
  spokenReplies: Boolean(env("SARVAM_API_KEY")),
}), (name) => Deno.env.get(name)));
