import { guard } from "../_shared/guard.ts";
import { speak } from "./handler.ts";

Deno.serve(guard("voice-speak", speak, (name) => Deno.env.get(name)));
