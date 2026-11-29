import { guard } from "../_shared/guard.ts";
import { speechProvider } from "../_shared/provider_usage.ts";

Deno.serve(guard("voice-capabilities", async (_request, context) => ({
  transcription: Boolean(speechProvider(context, "STT")),
  spokenReplies: Boolean(speechProvider(context, "TTS")),
}), (name) => Deno.env.get(name)));
