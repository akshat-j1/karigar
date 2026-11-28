import { guard } from "../_shared/guard.ts";
import { execute } from "./handler.ts";

Deno.serve(guard("actions-execute", execute, (name) => Deno.env.get(name)));
