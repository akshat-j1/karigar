import type { VoiceContext } from "../_shared/guard.ts";
import { fields } from "../_shared/intents.ts";
import { interpret } from "./handler.ts";

const request = (body: object) =>
  new Request("https://fixture.example.test", {
    method: "POST",
    body: JSON.stringify(body),
  });

Deno.test("non-allowlisted model destinations are rejected and audited without logging the route", async () => {
  for (const destination of ["/admin", "../x", "orders; drop", "nonexistent-screen"]) {
    const audit: Record<string, unknown>[] = [];
    const context: VoiceContext = {
      userId: "10000000-0000-0000-0000-000000000001",
      token: "fixture",
      env: (name) => name === "GROQ_API_KEY" ? "fixture-groq-key" : undefined,
      fetcher: async () => Response.json({ choices: [{ message: { content: JSON.stringify({
        ...Object.fromEntries(fields.filter((field) => field !== "city" && field !== "craft").map((field) => [field, null])),
        intent: "navigate", destination,
      }) } }] }),
      db: async (path, body) => {
        if (path === "saathi_audit_log") audit.push(body as Record<string, unknown>);
        if (path === "rpc/consume_voice_daily_quota") return true;
        return null;
      },
    };
    const result = await interpret(request({ scope: "seller", transcript: "take me there please" }), context);
    if (result.kind === "navigate" || result.destination || audit.length !== 1 || audit[0].outcome !== "refused" || JSON.stringify(audit).includes(destination)) {
      throw Error(`Model destination was not safely rejected and audited: ${destination}`);
    }
  }
});

Deno.test("40 Hindi/Hinglish/English navigation utterances + negative admin & pending-confirmation guards", async () => {
  const auditLogs: Record<string, unknown>[] = [];
  const pendingRows = new Map<string, Record<string, unknown>>();

  const context: VoiceContext = {
    userId: "10000000-0000-0000-0000-000000000001",
    token: "fixture",
    env: (name) =>
      name === "ACTION_HMAC_SECRET"
        ? "fixture-signing-value-for-offline-tests"
        : undefined,
    fetcher: () => {
      throw Error("unexpected network call");
    },
    db: async (path, body) => {
      const args = body as Record<string, unknown>;
      if (path === "saathi_audit_log") {
        auditLogs.push(args);
        return null;
      }
      if (path.startsWith("seller_profiles?")) return [{ id: "shop-1" }];
      if (path === "rpc/stage_voice_action") {
        pendingRows.set(args.p_id as string, {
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
        return match && pendingRows.has(match) ? [pendingRows.get(match)] : [];
      }
      throw Error(`unexpected db call: ${path}`);
    },
  };

  const cases: Array<{
    utterance: string;
    destination?: string;
    intent?: string;
    product?: string;
    focusPrice?: boolean;
  }> = [
    { utterance: "orders dikhao", destination: "orders" },
    { utterance: "bhai orders dikha do", destination: "orders" },
    { utterance: "orders kholo", destination: "orders" },
    { utterance: "ऑर्डर दिखाओ", destination: "orders" },
    { utterance: "आज के ऑर्डर दिखाओ", destination: "orders" },
    { utterance: "aaj ke orders dikhao", destination: "orders" },
    { utterance: "show all orders", destination: "orders" },
    { utterance: "khata kholo", destination: "khata" },
    { utterance: "khata dikhao", destination: "khata" },
    { utterance: "खाता खोलो", destination: "khata" },
    { utterance: "Ramesh ka khata kholo", destination: "khata" },
    { utterance: "रमेश का खाता दिखाओ", destination: "khata" },
    { utterance: "open khata", destination: "khata" },
    { utterance: "peeche jao", destination: "back" },
    { utterance: "piche jao", destination: "back" },
    { utterance: "wapas jao", destination: "back" },
    { utterance: "वापस जाओ", destination: "back" },
    { utterance: "go back", destination: "back" },
    { utterance: "home", destination: "home" },
    { utterance: "home jao", destination: "home" },
    { utterance: "होम खोलो", destination: "home" },
    { utterance: "back to dashboard", destination: "home" },
    { utterance: "shop edit karo", destination: "shopSettings" },
    { utterance: "dukan edit karo", destination: "shopSettings" },
    { utterance: "दुकान सेटिंग्स खोलो", destination: "shopSettings" },
    { utterance: "open shop settings", destination: "shopSettings" },
    { utterance: "stock kholo", destination: "stock" },
    { utterance: "स्टॉक खोल दो", destination: "stock" },
    { utterance: "open inventory", destination: "stock" },
    { utterance: "kamai kholo", destination: "earnings" },
    { utterance: "open earnings", destination: "earnings" },
    { utterance: "products dikhao", destination: "products" },
    { utterance: "उत्पाद दिखाओ", destination: "products" },
    { utterance: "add product page", destination: "productEditor" },
    { utterance: "photos kholo", destination: "photoCoach" },
    { utterance: "फोटो कोच खोलो", destination: "photoCoach" },
    { utterance: "bhasha badlo", destination: "language" },
    { utterance: "satyapan kholo", destination: "verification" },
    {
      utterance: "kulhad ka price badlo",
      destination: "productEditor",
      product: "kulhad",
      focusPrice: true,
    },
    { utterance: "madad", intent: "help" },
  ];

  if (cases.length !== 40) {
    throw Error(`Expected 40 navigation utterances, got ${cases.length}`);
  }

  for (const item of cases) {
    const res = await interpret(
      request({ scope: "seller", transcript: item.utterance }),
      context,
    );
    if (item.destination) {
      if (res.kind !== "navigate" || res.destination !== item.destination) {
        throw Error(
          `Utterance "${item.utterance}" expected destination=${item.destination}, got ${JSON.stringify(res)}`,
        );
      }
      if (item.product && res.slots?.product !== item.product) {
        throw Error(
          `Utterance "${item.utterance}" expected product=${item.product}, got ${JSON.stringify(res.slots)}`,
        );
      }
      if (item.focusPrice && res.slots?.name !== "focusPrice") {
        throw Error(
          `Utterance "${item.utterance}" expected focusPrice flag, got ${JSON.stringify(res.slots)}`,
        );
      }
    } else if (item.intent && res.intent !== item.intent) {
      throw Error(
        `Utterance "${item.utterance}" expected intent=${item.intent}, got ${JSON.stringify(res)}`,
      );
    }
  }

  const auditCases = [
    ["peeche jao", "back"], ["home", "home"], ["madad", "help"],
    ["kulhad ka price badlo", "productEditor"], ["wo bowl wala kholo", "productEditor"],
    ["pehla product", "productEditor"], ["admin panel kholo", "actionRefused"],
    ["please show orders", "orders"], ["मेरे ऑर्डर खोलो", "orders"],
    ["seller dashboard kholo", "home"], ["वापस जाओ जी", "back"],
    ["please open the product list", "products"], ["dukan settings kholo", "shopSettings"],
    ["Open my shop settings", "shopSettings"], ["please open inventory", "stock"],
    ["show earnings please", "earnings"], ["कारीगर का खाता खोलो", "khata"],
    ["भाषा बदलो जी", "language"], ["open photo studio", "photoCoach"],
    ["close this screen", "close"],
  ] as const;
  let matched = 0;
  for (const [transcript, expected] of auditCases) {
    const result = await interpret(request({ scope: "seller", transcript }), context);
    const actual = result.destination ?? result.intent;
    if (actual === expected) matched++;
    else console.log(`NAVIGATION miss ${JSON.stringify(transcript)} → ${actual}`);
  }
  console.log(`NAVIGATION 40/40 established, ${matched}/${auditCases.length} independent`);
  if (matched !== 20) throw Error("Independent navigation regressions remain");
  auditLogs.length = 0;

  // Negative 1: "admin panel kholo" as a seller -> refused and audited
  const adminAttempt = await interpret(
    request({ scope: "seller", transcript: "admin panel kholo" }),
    context,
  );
  if (
    adminAttempt.kind !== "answer" ||
    adminAttempt.intent !== "actionRefused" ||
    auditLogs.length !== 1 ||
    auditLogs[0].outcome !== "refused"
  ) {
    throw Error(
      `Admin panel attempt was not refused & audited: ${JSON.stringify({ adminAttempt, auditLogs })}`,
    );
  }

  // Negative 2: "orders" while a confirmation is pending -> topicSwitch (asks to finish or cancel first)
  const staged = await interpret(
    request({
      scope: "seller",
      transcript:
        "name: नीला कटोरा\ncategory: pottery\nprice: 250\nquantity: 5\ndescription: handmade",
    }),
    context,
  );
  if (staged.kind !== "confirmation" || !staged.conversationToken) {
    throw Error(`Expected confirmation staged, got ${JSON.stringify(staged)}`);
  }
  const interrupted = await interpret(
    request({
      scope: "seller",
      transcript: "orders dikhao",
      conversationToken: staged.conversationToken,
    }),
    context,
  );
  if (
    interrupted.kind !== "answer" ||
    interrupted.intent !== "topicSwitch" ||
    interrupted.conversationToken !== staged.conversationToken
  ) {
    throw Error(
      `Expected topicSwitch guard while confirmation pending, got ${JSON.stringify(interrupted)}`,
    );
  }
});
