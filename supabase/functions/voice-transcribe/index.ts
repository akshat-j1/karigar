import { guard } from "../_shared/guard.ts";
import { transcribe } from "./handler.ts";

Deno.serve(guard("voice-transcribe", transcribe, (name) => Deno.env.get(name)));
