import type { VoiceContext } from "../_shared/guard.ts";
import { interpret } from "./handler.ts";

Deno.test("price edits stage only spoken prices for an unambiguous seller product", async () => {
  const drafts: {
    id: string;
    previous: string | null;
    intent: string;
    payload: Record<string, unknown>;
    mac: string | null;
  }[] = [];
  const context: VoiceContext = {
    userId: "fixture",
    token: "fixture",
    env: (name) =>
      name === "ACTION_HMAC_SECRET"
        ? "fixture-signing-value-for-tests-only"
        : undefined,
    fetcher: () => {
      throw Error("network disabled");
    },
    db: async (path, body, asUser) => {
      if (path.startsWith("seller_profiles?")) return [{ id: "shop" }];
      if (path.startsWith("products?shop_id=eq.shop&") && asUser) {
        return [
          { id: "bowl", title_en: "Bowl", title_hi: "कटोरा" },
          { id: "green-bowl", title_en: "Green Bowl", title_hi: "हरा कटोरा" },
        ];
      }
      if (path.startsWith("pending_actions?id=eq.")) {
        const id = path.slice("pending_actions?id=eq.".length).split("&")[0];
        const draft = drafts.find((item) => item.id === id);
        return draft && !drafts.some((item) => item.previous === id)
          ? [{
            ...draft,
            hmac: draft.mac,
            expires_at: new Date(Date.now() + 60000).toISOString(),
          }]
          : [];
      }
      if (path === "rpc/stage_voice_action") {
        const row = body as {
          p_id: string;
          p_previous: string | null;
          p_intent: string;
          p_payload: Record<string, unknown>;
          p_hmac: string | null;
        };
        drafts.push({
          id: row.p_id,
          previous: row.p_previous,
          intent: row.p_intent,
          payload: row.p_payload,
          mac: row.p_hmac,
        });
        return true;
      }
      throw Error("unexpected database operation before confirmation");
    },
  };

  for (
    const [transcript, price] of [
      ["Set Bowl price to 250", 250],
      ["कटोरा की कीमत दो सौ कर दो", 200],
      ["Bowl ka daam 250 kar do", 250],
      ["product: Green Bowl\nprice: 250", 250],
    ] as const
  ) {
    const reply = await turn(transcript);
    const draft = drafts.at(-1)!;
    if (
      reply.kind !== "confirmation" || reply.slots?.price !== price ||
      "productId" in (reply.slots ?? {}) ||
      draft.intent !== "updateProductPrice" ||
      draft.payload.productId !==
        (transcript.includes("Green Bowl") ? "green-bowl" : "bowl") ||
      !draft.mac || !/^[0-9a-f]{64}$/.test(draft.mac)
    ) throw Error(`invalid confirmation for ${transcript}`);
  }

  for (
    const [transcript, field] of [
      ["Set Cup price to 250", "product"],
      ["Set Green Bowl price to 250", "product"],
      ["What is the price of Bowl 2?", "price"],
      ["Set Bowl price to 0", "price"],
    ] as const
  ) {
    const reply = await turn(transcript);
    const draft = drafts.at(-1)!;
    if (
      reply.kind !== "clarify" || reply.field !== field || draft.mac !== null
    ) {
      throw Error(`unsafe proposal for ${transcript}`);
    }
  }

  const first = await turn("Set Bowl price to 250");
  if (first.kind !== "confirmation") {
    throw Error("initial price proposal missing");
  }
  const corrected = await turn(
    "nahi, daam 300 kar do",
    first.conversationToken,
  );
  const revision = drafts.at(-1)!;
  if (
    corrected.kind !== "confirmation" || corrected.slots?.price !== 300 ||
    revision.payload.productId !== "bowl" ||
    revision.previous !== first.conversationToken ||
    !revision.mac
  ) throw Error("price correction did not supersede the proposal");

  function turn(transcript: string, conversationToken?: string) {
    return interpret(
      new Request("https://fixture.example.test", {
        method: "POST",
        body: JSON.stringify({
          scope: "seller",
          transcript,
          conversationToken,
        }),
      }),
      context,
    );
  }
});
