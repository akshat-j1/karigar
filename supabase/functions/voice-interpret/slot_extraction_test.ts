import type { VoiceContext } from "../_shared/guard.ts";
import { interpret } from "./handler.ts";

const request = (body: object) =>
  new Request("https://fixture.example.test", {
    method: "POST",
    body: JSON.stringify(body),
  });

function makeContext(
  groqReplies?: Array<Record<string, unknown>>,
): {
  ctx: VoiceContext;
  rows: Map<string, Record<string, unknown>>;
  usageEvents: Record<string, unknown>[];
} {
  const rows = new Map<string, Record<string, unknown>>();
  const usageEvents: Record<string, unknown>[] = [];
  let replyIndex = 0;

  const ctx: VoiceContext = {
    userId: "10000000-0000-0000-0000-000000000001",
    token: "fixture",
    env: (name) => {
      if (name === "ACTION_HMAC_SECRET") {
        return "fixture-signing-value-for-offline-tests";
      }
      if (name === "GROQ_API_KEY" && groqReplies) {
        return "fixture-groq-key";
      }
      return undefined;
    },
    fetcher: async () => {
      if (!groqReplies || replyIndex >= groqReplies.length) {
        throw Error("unexpected network call");
      }
      const next = groqReplies[replyIndex++];
      return Response.json({
        usage: { prompt_tokens: 45, completion_tokens: 18 },
        choices: [{ message: { content: JSON.stringify(next) } }],
      });
    },
    db: async (path, data, asUser) => {
      const args = data as Record<string, unknown>;
      if (path === "saathi_audit_log") return null;
      if (path === "rpc/consume_voice_daily_quota") return true;
      if (path === "ai_usage_events") {
        usageEvents.push(args);
        return null;
      }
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
      if (path === "rpc/seller_voice_order_reference" && asUser) {
        return args.p_reference === "bcae6712"
          ? [{ id: "bcae6712-0000-4000-8000-000000000001", status: "confirmed" }]
          : [];
      }
      throw Error(`unexpected db path: ${path}`);
    },
  };
  return { ctx, rows, usageEvents };
}

function seedPending(
  rows: Map<string, Record<string, unknown>>,
  intent: "createShop" | "createProduct",
  nextField: string,
  extra: Record<string, unknown> = {},
): string {
  const token = crypto.randomUUID();
  rows.set(token, {
    id: token,
    intent,
    payload: {
      nextField,
      ...extra,
      recentFields: [],
      turns: [`start ${intent}`],
    },
    hmac: null,
    expires_at: new Date(Date.now() + 60000).toISOString(),
  });
  return token;
}

Deno.test("shop confirmation signs a canonical category while keeping the spoken craft for review", async () => {
  const { ctx, rows } = makeContext();
  const token = seedPending(rows, "createShop", "craft", {
    name: "Jaipur Looms",
    artisan: "Meera",
    city: "Jaipur",
  });
  const result = await interpret(request({
    scope: "seller",
    transcript: "Handloom",
    conversationToken: token,
  }), ctx);
  const row = rows.get(result.pendingActionId ?? "");
  const payload = row?.payload as Record<string, unknown> | undefined;
  if (
    result.kind !== "confirmation" || result.slots?.craft !== "Handloom" ||
    payload?.craftCategory !== "textiles" || !row?.hmac
  ) throw Error("The voiced craft did not stage a signed marketplace category");
});

Deno.test("12 Prompt 1 answer-to-question utterances extract clean slot values (rule fallback)", async () => {
  const cases: Array<{
    intent: "createShop" | "createProduct";
    nextField: string;
    seed?: Record<string, unknown>;
    transcript: string;
    expected: string | number;
  }> = [
    {
      intent: "createShop",
      nextField: "name",
      transcript: "dukan ka naam Rajasthan Textile",
      expected: "Rajasthan Textile",
    },
    {
      intent: "createShop",
      nextField: "name",
      transcript: "मेरी दुकान का नाम राजस्थान टेक्सटाइल है",
      expected: "राजस्थान टेक्सटाइल",
    },
    {
      intent: "createShop",
      nextField: "name",
      transcript: "naam rakh do Meera Pottery",
      expected: "Meera Pottery",
    },
    {
      intent: "createShop",
      nextField: "name",
      transcript: "haan toh Rajesh Handicrafts rakh lo",
      expected: "Rajesh Handicrafts",
    },
    {
      intent: "createShop",
      nextField: "name",
      transcript: "Rajasthan Textile",
      expected: "Rajasthan Textile",
    },
    {
      intent: "createShop",
      nextField: "name",
      transcript: "arre bhai shop ka name Sharma Silks hai",
      expected: "Sharma Silks",
    },
    {
      intent: "createShop",
      nextField: "city",
      seed: { name: "Rajasthan Textile", artisan: "Rajesh" },
      transcript: "Jaipur mein hai",
      expected: "Jaipur",
    },
    {
      intent: "createShop",
      nextField: "city",
      seed: { name: "Rajasthan Textile", artisan: "Rajesh" },
      transcript: "meri dukan jaipur me hai bhaiya",
      expected: "Jaipur",
    },
    {
      intent: "createProduct",
      nextField: "name",
      transcript: "ek kulhad hai haath se bana",
      expected: "kulhad (hand-made)",
    },
    {
      intent: "createProduct",
      nextField: "price",
      seed: { name: "Kulhad", category: "pottery" },
      transcript: "daam do sau pachaas rupaye hai",
      expected: 250,
    },
    {
      intent: "createProduct",
      nextField: "quantity",
      seed: { name: "Kulhad", category: "pottery", price: 250 },
      transcript: "barah piece hain",
      expected: 12,
    },
    {
      intent: "createProduct",
      nextField: "category",
      seed: { name: "Kurta" },
      transcript: "bhai category to textile hai",
      expected: "textiles",
    },
  ];

  const { ctx, rows } = makeContext();
  for (const item of cases) {
    const token = seedPending(rows, item.intent, item.nextField, item.seed);
    const result = await interpret(
      request({
        scope: "seller",
        transcript: item.transcript,
        conversationToken: token,
      }),
      ctx,
    );
    const actual = result.slots?.[item.nextField as keyof typeof result.slots];
    if (actual !== item.expected) {
      throw Error(
        `[${item.intent}.${item.nextField}] "${item.transcript}": expected ${JSON.stringify(item.expected)}, got ${JSON.stringify(actual)}`,
      );
    }
  }
});

Deno.test("12 Prompt 1 utterances pass with Groq mocked & strict schema, plus 12 new mixed utterances and deterministic guards", async () => {
  const groq12Cases: Array<{
    intent: "createShop" | "createProduct";
    nextField: string;
    expectedPendingSlot: string;
    seed?: Record<string, unknown>;
    transcript: string;
    groqValue: string | number;
    expected: string | number;
  }> = [
    {
      intent: "createShop",
      nextField: "name",
      expectedPendingSlot: "shopName",
      transcript: "dukan ka naam Rajasthan Textile",
      groqValue: "Rajasthan Textile",
      expected: "Rajasthan Textile",
    },
    {
      intent: "createShop",
      nextField: "name",
      expectedPendingSlot: "shopName",
      transcript: "मेरी दुकान का नाम राजस्थान टेक्सटाइल है",
      groqValue: "राजस्थान टेक्सटाइल",
      expected: "राजस्थान टेक्सटाइल",
    },
    {
      intent: "createShop",
      nextField: "name",
      expectedPendingSlot: "shopName",
      transcript: "naam rakh do Meera Pottery",
      groqValue: "Meera Pottery",
      expected: "Meera Pottery",
    },
    {
      intent: "createShop",
      nextField: "name",
      expectedPendingSlot: "shopName",
      transcript: "haan toh Rajesh Handicrafts rakh lo",
      groqValue: "Rajesh Handicrafts",
      expected: "Rajesh Handicrafts",
    },
    {
      intent: "createShop",
      nextField: "name",
      expectedPendingSlot: "shopName",
      transcript: "Rajasthan Textile",
      groqValue: "Rajasthan Textile",
      expected: "Rajasthan Textile",
    },
    {
      intent: "createShop",
      nextField: "name",
      expectedPendingSlot: "shopName",
      transcript: "arre bhai shop ka name Sharma Silks hai",
      groqValue: "Sharma Silks",
      expected: "Sharma Silks",
    },
    {
      intent: "createShop",
      nextField: "city",
      expectedPendingSlot: "city",
      seed: { name: "Rajasthan Textile", artisan: "Rajesh" },
      transcript: "Jaipur mein hai",
      groqValue: "Jaipur",
      expected: "Jaipur",
    },
    {
      intent: "createShop",
      nextField: "city",
      expectedPendingSlot: "city",
      seed: { name: "Rajasthan Textile", artisan: "Rajesh" },
      transcript: "meri dukan jaipur me hai bhaiya",
      groqValue: "Jaipur",
      expected: "Jaipur",
    },
    {
      intent: "createProduct",
      nextField: "name",
      expectedPendingSlot: "productName",
      transcript: "ek kulhad hai haath se bana",
      groqValue: "kulhad (hand-made)",
      expected: "kulhad (hand-made)",
    },
    {
      intent: "createProduct",
      nextField: "price",
      expectedPendingSlot: "price",
      seed: { name: "Kulhad", category: "pottery" },
      transcript: "daam do sau pachaas rupaye hai",
      groqValue: 250,
      expected: 250,
    },
    {
      intent: "createProduct",
      nextField: "quantity",
      expectedPendingSlot: "quantity",
      seed: { name: "Kulhad", category: "pottery", price: 250 },
      transcript: "barah piece hain",
      groqValue: 12,
      expected: 12,
    },
    {
      intent: "createProduct",
      nextField: "category",
      expectedPendingSlot: "category",
      seed: { name: "Kurta" },
      transcript: "bhai category to textile hai",
      groqValue: "textiles",
      expected: "textiles",
    },
  ];

  const emptyChangedSlots = {
    shopName: null,
    productName: null,
    name: null,
    artisan: null,
    city: null,
    craft: null,
    category: null,
    description: null,
    price: null,
    quantity: null,
    product: null,
    customer: null,
    amount: null,
    orderRef: null,
    nextStatus: null,
  };

  for (const item of groq12Cases) {
    const rows = new Map<string, Record<string, unknown>>();
    const usageEvents: Record<string, unknown>[] = [];
    const ctx: VoiceContext = {
      userId: "10000000-0000-0000-0000-000000000001",
      token: "fixture",
      env: (name) =>
        name === "ACTION_HMAC_SECRET"
          ? "fixture-signing-value-for-offline-tests"
          : name === "GROQ_API_KEY"
          ? "fixture-groq-key"
          : undefined,
      fetcher: async (_url, options) => {
        const reqBody = JSON.parse(String(options?.body));
        const sysPrompt = String(reqBody.messages?.[0]?.content ?? "");
        if (
          reqBody.response_format?.json_schema?.name !==
            "slot_answer_extraction" ||
          reqBody.response_format?.json_schema?.strict !== true ||
          !sysPrompt.includes(item.expectedPendingSlot)
        ) {
          throw Error(`Unexpected Groq prompt/schema for ${item.expectedPendingSlot}`);
        }
        return Response.json({
          usage: { prompt_tokens: 40, completion_tokens: 15 },
          choices: [{
            message: {
              content: JSON.stringify({
                value: item.groqValue,
                changed_slots: emptyChangedSlots,
                needs_clarification: null,
                confidence: 0.95,
              }),
            },
          }],
        });
      },
      db: async (path, data) => {
        const args = data as Record<string, unknown>;
        if (path === "rpc/consume_voice_daily_quota") return true;
        if (path === "ai_usage_events") {
          usageEvents.push(args);
          return null;
        }
        if (path.startsWith("seller_profiles?")) return [{ id: "shop-1" }];
        if (path === "rpc/stage_voice_action") {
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
        throw Error(`unexpected db path: ${path}`);
      },
    };
    const token = seedPending(rows, item.intent, item.nextField, {
      ...item.seed,
      pendingSlot: item.expectedPendingSlot,
      lastQuestion: "test question",
    });
    const res = await interpret(
      request({
        scope: "seller",
        transcript: item.transcript,
        conversationToken: token,
        appLanguage: "en",
      }),
      ctx,
    );
    const actual = res.slots?.[item.nextField as keyof typeof res.slots];
    if (actual !== item.expected || res.extractionSource !== "groq") {
      throw Error(
        `Groq case failed for "${item.transcript}": got ${JSON.stringify(actual)} (source=${res.extractionSource})`,
      );
    }
    if (usageEvents.length !== 1 || usageEvents[0].provider !== "groq") {
      throw Error(`Expected groq usage event for "${item.transcript}"`);
    }
  }

  // 12 new mixed Hindi/Hinglish/English, STT-error & filler utterances (rule fallback)
  const new12Cases: Array<{
    intent: "createShop" | "createProduct";
    nextField: string;
    seed?: Record<string, unknown>;
    transcript: string;
    expected: string | number;
  }> = [
    {
      intent: "createShop",
      nextField: "name",
      transcript: "dukaan ka naam Kaveri Looms",
      expected: "Kaveri Looms",
    },
    {
      intent: "createShop",
      nextField: "name",
      transcript: "arre yaar meri shop name Bikaner Crafts rakh do",
      expected: "Bikaner Crafts",
    },
    {
      intent: "createShop",
      nextField: "name",
      transcript: "नाम रख दो गंगा पॉटरी",
      expected: "गंगा पॉटरी",
    },
    {
      intent: "createShop",
      nextField: "artisan",
      seed: { name: "Kaveri Looms" },
      transcript: "mera naam Sunita Devi hai bhaiya",
      expected: "Sunita Devi",
    },
    {
      intent: "createShop",
      nextField: "city",
      seed: { name: "Kaveri Looms", artisan: "Sunita Devi" },
      transcript: "hamari dukan jodhpur mein hai",
      expected: "Jodhpur",
    },
    {
      intent: "createShop",
      nextField: "craft",
      seed: { name: "Kaveri Looms", artisan: "Sunita Devi", city: "Jodhpur" },
      transcript: "hamara kaam Blue Pottery hai",
      expected: "Blue Pottery",
    },
    {
      intent: "createProduct",
      nextField: "name",
      transcript: "mera product hai Brass Diya",
      expected: "Brass Diya",
    },
    {
      intent: "createProduct",
      nextField: "name",
      transcript: "ek mitti ka ghada hai haath se bana",
      expected: "mitti ka ghada (hand-made)",
    },
    {
      intent: "createProduct",
      nextField: "category",
      seed: { name: "Brass Diya" },
      transcript: "bhai category sajawat kar do",
      expected: "decor",
    },
    {
      intent: "createProduct",
      nextField: "price",
      seed: { name: "Brass Diya", category: "decor" },
      transcript: "keemat teen sau rupaye hai",
      expected: 300,
    },
    {
      intent: "createProduct",
      nextField: "quantity",
      seed: { name: "Brass Diya", category: "decor", price: 300 },
      transcript: "solah piece hain bhai",
      expected: 16,
    },
    {
      intent: "createProduct",
      nextField: "description",
      seed: { name: "Brass Diya", category: "decor", price: 300, quantity: 16 },
      transcript: "haan hand painted brass diya for Diwali",
      expected: "hand painted brass diya for Diwali",
    },
  ];

  const { ctx: fallbackCtx, rows: fallbackRows } = makeContext();
  for (const item of new12Cases) {
    const token = seedPending(fallbackRows, item.intent, item.nextField, item.seed);
    const res = await interpret(
      request({
        scope: "seller",
        transcript: item.transcript,
        conversationToken: token,
      }),
      fallbackCtx,
    );
    const actual = res.slots?.[item.nextField as keyof typeof res.slots];
    if (actual !== item.expected) {
      throw Error(
        `New case [${item.intent}.${item.nextField}] "${item.transcript}": expected ${JSON.stringify(item.expected)}, got ${JSON.stringify(actual)}`,
      );
    }
  }

  // Deterministic guards:
  // 1) Groq echoes the whole transcript containing question-echo -> guard strips it anyway!
  const echoCtx = makeContext([
    {
      value: "dukan ka naam Rajasthan Textile",
      changed_slots: emptyChangedSlots,
      needs_clarification: null,
      confidence: 0.9,
    },
    // 2) Groq returns invalid URL -> guard rejects and re-asks
    {
      value: "https://spam.example.com",
      changed_slots: emptyChangedSlots,
      needs_clarification: null,
      confidence: 0.9,
    },
    // 3) Groq updates a different slot via changed_slots while answering city
    {
      value: "Jaipur",
      changed_slots: { ...emptyChangedSlots, shopName: "Sharma Silks" },
      needs_clarification: null,
      confidence: 0.92,
    },
    // 4) Groq asks for clarification with low confidence -> does not guess
    {
      value: null,
      changed_slots: emptyChangedSlots,
      needs_clarification: "Which shop name?",
      confidence: 0.2,
    },
  ]);

  const t1 = seedPending(echoCtx.rows, "createShop", "name");
  const r1 = await interpret(
    request({
      scope: "seller",
      transcript: "dukan ka naam Rajasthan Textile",
      conversationToken: t1,
    }),
    echoCtx.ctx,
  );
  if (r1.slots?.name !== "Rajasthan Textile") {
    throw Error(`Expected echo guard to strip name, got ${JSON.stringify(r1.slots)}`);
  }

  const t2 = seedPending(echoCtx.rows, "createShop", "name");
  const r2 = await interpret(
    request({
      scope: "seller",
      transcript: "https://spam.example.com",
      conversationToken: t2,
    }),
    echoCtx.ctx,
  );
  if (r2.kind !== "clarify" || r2.field !== "name" || r2.slots?.name !== undefined) {
    throw Error(`Expected URL rejection, got ${JSON.stringify(r2)}`);
  }

  const t3 = seedPending(echoCtx.rows, "createShop", "city", {
    name: "Old Shop",
    artisan: "Raj",
  });
  const r3 = await interpret(
    request({
      scope: "seller",
      transcript: "naam Sharma Silks aur Jaipur mein hai",
      conversationToken: t3,
    }),
    echoCtx.ctx,
  );
  if (
    r3.slots?.city !== "Jaipur" ||
    r3.slots?.name !== "Sharma Silks" ||
    !r3.correctedSlots?.includes("name")
  ) {
    throw Error(`Expected changed_slots correction, got ${JSON.stringify(r3)}`);
  }

  const t4 = seedPending(echoCtx.rows, "createShop", "name");
  const r4 = await interpret(
    request({
      scope: "seller",
      transcript: "hmm pata nahi",
      conversationToken: t4,
    }),
    echoCtx.ctx,
  );
  if (r4.kind !== "clarify" || r4.field !== "name" || r4.slots?.name !== undefined) {
    throw Error(`Expected clarification re-ask, got ${JSON.stringify(r4)}`);
  }

  // 5) Groq throws/times out -> logs rule_fallback usage event
  const { ctx: timeoutCtx, rows: timeoutRows, usageEvents: timeoutEvents } = makeContext([]);
  const t5 = seedPending(timeoutRows, "createShop", "name");
  const r5 = await interpret(
    request({
      scope: "seller",
      transcript: "dukan ka naam Meera Pottery",
      conversationToken: t5,
    }),
    timeoutCtx,
  );
  if (
    r5.slots?.name !== "Meera Pottery" ||
    r5.extractionSource !== "rule_fallback" ||
    !timeoutEvents.some((e) => e.provider === "rule_fallback")
  ) {
    throw Error(`Expected rule_fallback usage event, got ${JSON.stringify({ r5, timeoutEvents })}`);
  }

  // 6) Prompt 6 BH-04: craft answer during createShop must not falsely trigger topicSwitch,
  //    checklist nextStatus edit preserves orderRef, and confirmation-stage correction keeps price.
  const craftToken = seedPending(timeoutRows, "createShop", "craft", {
    name: "Kaveri Looms",
    artisan: "Sunita Devi",
    city: "Jodhpur",
  });
  const craftRes = await interpret(
    request({
      scope: "seller",
      transcript: "pottery bowl",
      conversationToken: craftToken,
    }),
    timeoutCtx,
  );
  if (craftRes.kind !== "confirmation" || craftRes.slots?.craft !== "pottery bowl") {
    throw Error(`Expected createShop craft confirmation, got ${JSON.stringify(craftRes)}`);
  }

  const orderToken = crypto.randomUUID();
  timeoutRows.set(orderToken, {
    id: orderToken,
    intent: "transitionOrder",
    payload: { orderRef: "bcae6712", nextStatus: "confirmed" },
    hmac: "valid-hmac",
    expires_at: new Date(Date.now() + 60000).toISOString(),
  });
  const orderEdited = await interpret(
    request({
      scope: "seller",
      transcript: "nextStatus: packed",
      conversationToken: orderToken,
    }),
    timeoutCtx,
  );
  if (
    orderEdited.kind !== "confirmation" ||
    orderEdited.slots?.orderRef !== "bcae6712" ||
    orderEdited.slots?.nextStatus !== "packed"
  ) {
    throw Error(`Expected orderRef preserved on nextStatus edit, got ${JSON.stringify(orderEdited)}`);
  }

  const { ctx: editCtx, rows: editRows } = makeContext([
    {
      intent: "createProduct",
      name: null,
      category: null,
      price: null,
      quantity: null,
      description: "hand glazed clay",
      artisan: null,
      product: null,
      customer: null,
      amount: null,
      destination: null,
      orderRef: null,
      nextStatus: null,
      period: null,
    },
  ]);
  const prodConfirmToken = crypto.randomUUID();
  editRows.set(prodConfirmToken, {
    id: prodConfirmToken,
    intent: "createProduct",
    payload: {
      name: "Clay Cup",
      category: "pottery",
      price: 250,
      quantity: 5,
      description: "plain clay",
    },
    hmac: "valid-hmac",
    expires_at: new Date(Date.now() + 60000).toISOString(),
  });
  const prodEdited = await interpret(
    request({
      scope: "seller",
      transcript: "make description hand glazed clay",
      conversationToken: prodConfirmToken,
    }),
    editCtx,
  );
  if (
    prodEdited.kind !== "confirmation" ||
    prodEdited.slots?.price !== 250 ||
    prodEdited.slots?.description !== "hand glazed clay"
  ) {
    throw Error(`Expected price preserved on description edit, got ${JSON.stringify(prodEdited)}`);
  }
});
