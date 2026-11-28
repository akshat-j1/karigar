import { guard } from "../_shared/guard.ts";
import { interpret } from "./handler.ts";

Deno.serve(guard("voice-interpret", interpret, (name) => Deno.env.get(name)));
