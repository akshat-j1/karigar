import type { VoiceContext } from "../_shared/guard.ts";
import { VoiceError } from "../_shared/guard.ts";
import { fallbackIntent, spokenNumbers } from "../_shared/intents.ts";
import { execute } from "../actions-execute/handler.ts";
import { interpret } from "./handler.ts";

const request = (body: object) =>
  new Request("https://fixture.example.test", {
    method: "POST",
    body: JSON.stringify(body),
  });

Deno.test("transcript fixtures preserve Hindi, Hinglish and English amounts", () => {
  for (
    const [text, expected] of [
      ["पच्चीस रुपये", 25],
      ["पचास", 50],
      ["do sau", 200],
      ["twenty five rupees", 25],
      ["नहीं, बीस नहीं, पच्चीस रुपये", 25],
      ["२५ रुपये", 25],
      ["two hundred and five", 205],
      ["1,200 rupees", 1200],
    ] as const
  ) {
    if (spokenNumbers(text).join(",") !== String(expected)) {
      throw Error("unexpected number: " + text);
    }
  }
  for (
    const invalid of [
      "price not 25",
      "- twenty five",
      "5e2",
      "2.5",
      "1/2",
      "12,00",
    ]
  ) {
    if (spokenNumbers(invalid).length) throw Error("ambiguous amount accepted");
  }
  for (
    const [text, expected] of [
      ["नई दुकान बनाएँ", "createShop"],
      ["add a new product", "createProduct"],
      ["aaj kitne orders", "todayOrders"],
      ["ऑर्डर दिखाओ", "showOrders"],
      ["aaj ki kamai", "todayEarnings"],
      ["saved products", "openSaved"],
    ]
  ) {
    if (fallbackIntent(text) !== expected) {
      throw Error("unexpected intent: " + text);
    }
  }
});

Deno.test("fallback fills slots, supersedes a correction and executes only the revised action", async () => {
  const owner = "10000000-0000-0000-0000-000000000001";
  const rows = new Map<string, Record<string, unknown>>();
  const context: VoiceContext = {
    userId: owner,
    token: "fixture",
    env: (name) =>
      name === "ACTION_HMAC_SECRET"
        ? "fixture-signing-value-for-offline-tests"
        : undefined,
    fetcher: () => {
      throw Error("network disabled");
    },
    db: async (path, data, asUser) => {
      const args = data as Record<string, unknown>;
      if (path.startsWith("seller_profiles?")) return [{ id: "shop" }];
      if (path === "rpc/stage_voice_action") {
        if (args.p_previous) rows.delete(args.p_previous as string);
        rows.set(args.p_id as string, {
          id: args.p_id,
          intent: args.p_intent,
          payload: args.p_payload,
          hmac: args.p_hmac,
          expires_at: new Date(Date.now() + 60000).toISOString(),
        });
        return true;
      }
      if (path.startsWith("pending_actions?")) {
        const match = path.match(/id=eq\.([^&]+)/)?.[1];
        return match && rows.has(match) ? [rows.get(match)] : [];
      }
      if (path === "rpc/execute_voice_action" && asUser) {
        const row = rows.get(args.p_id as string);
        if (!row || row.hmac !== args.p_hmac) throw Error("broken signature");
        rows.delete(args.p_id as string);
        return { kind: "confirmationReply", ...(row.payload as object) };
      }
      throw Error("unexpected database call");
    },
  };
  const turn = (transcript: string, conversationToken?: string) =>
    interpret(
      request({ scope: "seller", transcript, conversationToken }),
      context,
    );
  const started = await turn("नया उत्पाद जोड़ो");
  if (
    started.kind !== "clarify" || started.field !== "name" ||
    !started.simpleMode
  ) throw Error("missing clarification");
  const proposal = await turn(
    "name: मिट्टी का कटोरा\ncategory: pottery\nprice: बीस\nquantity: दो\ndescription: हाथ से बना",
    started.conversationToken,
  );
  if (proposal.kind !== "confirmation" || proposal.slots?.price !== 20) {
    throw Error("missing proposal");
  }
  const reset = await interpret(
    request({
      scope: "seller",
      transcript: "name: नया कटोरा",
      conversationToken: proposal.conversationToken,
      replaceTranscript: true,
    }),
    context,
  );
  if (reset.kind !== "clarify" || reset.field !== "category") {
    throw Error("replacement kept old slots");
  }
  const reseeded = await turn(
    "category: pottery\nprice: 20\nquantity: 2\ndescription: Clay",
    reset.conversationToken,
  );
  if (reseeded.kind !== "confirmation") {
    throw Error("missing replacement proposal");
  }
  const invalid = await turn(
    "price: 2.5\nname: नया कटोरा",
    reseeded.conversationToken,
  );
  if (invalid.kind !== "clarify" || invalid.field !== "price") {
    throw Error("kept unedited price after an invalid edit");
  }
  const repaired = await turn("बीस", invalid.conversationToken);
  if (repaired.kind !== "confirmation") {
    throw Error("missing repaired proposal");
  }
  const revision = await turn(
    "नहीं, बीस नहीं, पच्चीस रुपये",
    repaired.conversationToken,
  );
  if (
    revision.kind !== "confirmation" || revision.slots?.price !== 25 ||
    revision.pendingActionId === proposal.pendingActionId
  ) {
    throw Error("correction did not supersede");
  }
  const confirm = (pendingActionId: string | undefined) =>
    execute(request({ pendingActionId, decision: true }), context);
  try {
    await confirm(proposal.pendingActionId);
    throw Error("old action executed");
  } catch (e) {
    if (!(e instanceof VoiceError) || e.status !== 409) throw e;
  }
  const result = await confirm(revision.pendingActionId) as Record<
    string,
    unknown
  >;
  if (result.price !== 25 || result.quantity !== 2) {
    throw Error("wrong payload executed");
  }
});

Deno.test("Groq uses strict structured output but mismatched amounts still require clarification", async () => {
  const context: VoiceContext = {
    userId: "fixture",
    token: "fixture",
    env: (name) => name === "GROQ_API_KEY" ? "fixture" : undefined,
    db: async (path) =>
      path.startsWith("seller_profiles") ? [{ id: "shop" }] : true,
    fetcher: async (url, options) => {
      const body = JSON.parse(String(options?.body));
      if (
        url !== "https://api.groq.com/openai/v1/chat/completions" ||
        body.model !== "openai/gpt-oss-120b" ||
        body.response_format.json_schema.strict !== true
      ) {
        throw Error("bad provider request");
      }
      return Response.json({
        choices: [{
          message: {
            content: JSON.stringify({
              intent: "createProduct",
              name: "Bowl",
              category: "pottery",
              price: 50,
              quantity: null,
              description: "Clay bowl",
            }),
          },
        }],
      });
    },
  };
  const result = await interpret(
    request({
      scope: "seller",
      transcript: "add product Bowl for twenty five rupees",
    }),
    context,
  );
  if (result.kind !== "clarify" || result.field !== "price") {
    throw Error("mismatched price accepted");
  }
});
