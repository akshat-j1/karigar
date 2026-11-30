import type { VoiceContext } from "../_shared/guard.ts";
import {
  extractConversationalSlots,
  fallbackIntent,
  type Intent,
  type MutationIntent,
} from "../_shared/intents.ts";
import { interpret } from "./handler.ts";

const request = (body: object) =>
  new Request("https://fixture.example.test", {
    method: "POST",
    body: JSON.stringify(body),
  });

function makeContext(): {
  ctx: VoiceContext;
  rows: Map<string, Record<string, unknown>>;
} {
  const rows = new Map<string, Record<string, unknown>>();
  const ctx: VoiceContext = {
    userId: "10000000-0000-0000-0000-000000000001",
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
      if (path === "saathi_audit_log") return null;
      if (path.startsWith("seller_profiles?")) return [{ id: "shop-1" }];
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
      if (path === "rpc/cancel_pending_voice_action" && asUser) {
        return rows.delete(args.p_id as string);
      }
      throw Error(`unexpected db path: ${path}`);
    },
  };
  return { ctx, rows };
}

Deno.test("15 conversational Hindi/Hinglish/English utterances extract slots & mid-flow corrections", async () => {
  const singleTurnCases: Array<{
    text: string;
    intent: Intent;
    expectedSlots?: Record<string, unknown>;
  }> = [
    {
      text: "एक नया प्रोडक्ट जोड़ो, हाथ से बना मिट्टी का कुल्हड़",
      intent: "createProduct",
      expectedSlots: { name: "हाथ से बना मिट्टी का कुल्हड़" },
    },
    {
      text: "ek kulhad ka daam do sau rupaye",
      intent: "updateProductPrice",
      expectedSlots: { price: 200 },
    },
    {
      text: "bhai category to textile hai",
      intent: "createProduct",
      expectedSlots: { category: "textiles" },
    },
    {
      text: "नहीं नहीं, कीमत दो सौ पचास कर दो और कैटेगरी मिट्टी के बर्तन",
      intent: "createProduct",
      expectedSlots: { price: 250, category: "pottery" },
    },
    {
      text: "बारह पीस हैं",
      intent: "createProduct",
      expectedSlots: { quantity: 12 },
    },
    {
      text: "Add a new product, Terracotta Diya",
      intent: "createProduct",
      expectedSlots: { name: "Terracotta Diya" },
    },
    {
      text: "category decor kar do",
      intent: "createProduct",
      expectedSlots: { category: "decor" },
    },
    {
      text: "price 350 rupees",
      intent: "updateProductPrice",
      expectedSlots: { price: 350 },
    },
    {
      text: "stock 24 pieces",
      intent: "updateStock",
      expectedSlots: { quantity: 24 },
    },
    {
      text: "नमस्ते साथी, मेरी नई दुकान बनानी है",
      intent: "createShop",
    },
    {
      text: "I want to create a new shop",
      intent: "createShop",
    },
    {
      text: "आज कितने ऑर्डर आए?",
      intent: "todayOrders",
    },
    {
      text: "aaj kitne order aaye",
      intent: "todayOrders",
    },
    {
      text: "how many orders today",
      intent: "todayOrders",
    },
    {
      text: "category वस्त्र कर दो, कीमत 450",
      intent: "createProduct",
      expectedSlots: { category: "textiles", price: 450 },
    },
  ];

  if (singleTurnCases.length !== 15) {
    throw Error(`Expected 15 cases, got ${singleTurnCases.length}`);
  }

  for (const item of singleTurnCases) {
    if (item.expectedSlots) {
      const { slots } = extractConversationalSlots(
        item.text,
        item.intent as MutationIntent,
      );
      for (const [k, v] of Object.entries(item.expectedSlots)) {
        if (slots[k as keyof typeof slots] !== v) {
          throw Error(
            `Slot mismatch for "${item.text}": ${k} expected ${v}, got ${slots[k as keyof typeof slots]}`,
          );
        }
      }
    } else if (fallbackIntent(item.text) !== item.intent) {
      throw Error(`Intent mismatch for "${item.text}"`);
    }
  }

  // Multi-turn loop with mid-flow category & price correction, repeat, and skip.
  const { ctx, rows } = makeContext();
  const turn = (transcript: string, conversationToken?: string | null) =>
    interpret(
      request({ scope: "seller", transcript, conversationToken }),
      ctx,
    );

  const s1 = await turn("एक नया प्रोडक्ट जोड़ो, हाथ से बना मिट्टी का कुल्हड़");
  if (
    s1.kind !== "clarify" ||
    s1.slots?.name !== "हाथ से बना मिट्टी का कुल्हड़" ||
    s1.field !== "category" ||
    !s1.changedSlots?.includes("name")
  ) {
    throw Error(`Unexpected s1: ${JSON.stringify(s1)}`);
  }

  const s2 = await turn("bhai category to textile hai", s1.conversationToken);
  if (
    s2.kind !== "clarify" ||
    s2.slots?.category !== "textiles" ||
    s2.field !== "price"
  ) {
    throw Error(`Unexpected s2: ${JSON.stringify(s2)}`);
  }

  const s2Repeat = await turn("repeat", s2.conversationToken);
  if (
    s2Repeat.kind !== "clarify" ||
    s2Repeat.field !== "price" ||
    s2Repeat.slots?.category !== "textiles"
  ) {
    throw Error(`Unexpected repeat: ${JSON.stringify(s2Repeat)}`);
  }

  const s3 = await turn("ek kulhad ka daam do sau rupaye", s2Repeat.conversationToken);
  if (
    s3.kind !== "clarify" ||
    s3.slots?.price !== 200 ||
    s3.field !== "quantity"
  ) {
    throw Error(`Unexpected s3: ${JSON.stringify(s3)}`);
  }

  const s4 = await turn("बारह पीस हैं", s3.conversationToken);
  if (
    s4.kind !== "clarify" ||
    s4.slots?.quantity !== 12 ||
    s4.field !== "description"
  ) {
    throw Error(`Unexpected s4: ${JSON.stringify(s4)}`);
  }

  // Correct both price (200 -> 250) and category (textiles -> pottery) mid-flow!
  const s5 = await turn(
    "नहीं नहीं, कीमत दो सौ पचास कर दो और कैटेगरी मिट्टी के बर्तन",
    s4.conversationToken,
  );
  if (
    s5.kind !== "clarify" ||
    s5.slots?.price !== 250 ||
    s5.slots?.category !== "pottery" ||
    !s5.correctedSlots?.includes("price") ||
    !s5.correctedSlots?.includes("category")
  ) {
    throw Error(`Unexpected mid-flow correction s5: ${JSON.stringify(s5)}`);
  }

  // Skip description -> reaches confirmation summary with canonical English category.
  const s6 = await turn("skip", s5.conversationToken);
  if (
    s6.kind !== "confirmation" ||
    s6.confirmationNeeded !== true ||
    s6.slots?.category !== "pottery" ||
    s6.slots?.price !== 250 ||
    s6.slots?.quantity !== 12 ||
    !rows.has(s6.pendingActionId!)
  ) {
    throw Error(`Unexpected summary s6: ${JSON.stringify(s6)}`);
  }
});
