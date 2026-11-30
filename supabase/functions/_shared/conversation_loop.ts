import type { VoiceContext } from "./guard.ts";
import { type VoiceInputPath } from "./provider_usage.ts";
import {
  categories,
  categoryFrom,
  type Field,
  type MutationIntent,
  type Slots,
  spokenNumbers,
  validAmount,
} from "./intents.ts";

export type AppLanguage = "en" | "hi" | "mr";
export type StepStatus = "missing" | "filled" | "corrected";

export type VoiceTaskStep = {
  key: Field;
  status: StepStatus;
  value?: string | number;
};

export type ConversationTurn = {
  user: string;
  assistant: string;
};

export function resolveAppLanguage(value: unknown): AppLanguage {
  if (value === "hi" || value === "hi-IN") return "hi";
  if (value === "mr" || value === "mr-IN") return "mr";
  return "en";
}

export function isStopCommand(input: string): boolean {
  return /^(?:बस|bas|stop|that'?s\s+all|enough)[.!।!?]*$/iu.test(
    input.normalize("NFC").trim(),
  );
}

export function isRepeatCommand(input: string): boolean {
  return /^(?:दोहराओ|फिर\s*से\s*बोलो|repeat|say\s+that\s+again)[.!।!?]*$/iu.test(
    input.normalize("NFC").trim(),
  );
}

export function isSkipCommand(input: string): boolean {
  return /^(?:छोड़ो|आगे\s*बढ़ो|skip|skip\s+this)[.!।!?]*$/iu.test(
    input.normalize("NFC").trim(),
  );
}

export function isChangeRequest(input: string): boolean {
  return /^(?:बदलो|बदलना\s*है|चेंज\s*करो|change|edit|modify)[.!।!?]*$/iu.test(
    input.normalize("NFC").trim(),
  );
}

export function isAffirmativeConfirm(input: string): boolean {
  return /^(?:हाँ|हां|बना\s*दो|जोड़\s*दो|कर\s*दो|कन्फर्म|yes|confirm|save)(?:[\s,।!.]*(?:बना\s*दो|जोड़\s*दो|कर\s*दो|confirm|it))?[.!।!?]*$/iu
    .test(input.normalize("NFC").trim());
}

/**
 * Optional Sarvam translation step keeping the original transcript intact.
 * Falls back transparently when unconfigured or offline.
 */
export async function normalizeToEnglish(
  transcript: string,
  context: VoiceContext,
  _inputPath: VoiceInputPath,
): Promise<{ original: string; english: string }> {
  const original = transcript.trim();
  if (!/[^\x00-\x7F]/.test(original)) {
    return { original, english: original };
  }
  const key = context.env("SARVAM_API_KEY");
  const translateProvider = context.env("TRANSLATE_PROVIDER");
  if (!key || translateProvider !== "sarvam") {
    return { original, english: original };
  }
  try {
    const response = await context.fetcher("https://api.sarvam.ai/translate", {
      method: "POST",
      headers: {
        "api-subscription-key": key,
        "content-type": "application/json",
      },
      body: JSON.stringify({
        input: original,
        source_language_code: "auto",
        target_language_code: "en-IN",
      }),
      signal: AbortSignal.timeout(4000),
    });
    if (!response.ok) return { original, english: original };
    const body = await response.json().catch(() => null);
    const translated = typeof body?.translated_text === "string"
      ? body.translated_text.trim()
      : "";
    return { original, english: translated || original };
  } catch {
    return { original, english: original };
  }
}

/**
 * Extracts explicit natural-language slot updates (including multi-slot mid-flow
 * corrections in Hindi, Hinglish, or English) while enforcing numeric bounds.
 */
export function extractNaturalSlotUpdates(
  transcript: string,
  intent: MutationIntent,
  options: { isContinuation: boolean; activeField?: Field },
): Slots {
  const out: Slots = {};
  const raw = transcript.normalize("NFC").trim();

  if (intent === "createProduct" || intent === "updateProductPrice") {
    const priceClause = raw.match(
      /(?:कीमत|दाम|भाव|price|daam|keemat|rate)\s*(?:को|तो|है|कर\s*दो|करो|is|to|at)?\s*([^,।\n]+?)(?=(?:\s+(?:और|and)\s+(?:कैटेगरी|श्रेणी|category|स्टॉक|stock|पीस|pieces)|$|[,।\n]))/iu,
    )?.[1];
    if (priceClause) {
      const nums = spokenNumbers(priceClause);
      if (nums.length === 1 && validAmount("price", nums[0])) {
        out.price = nums[0];
      }
    }

    const stockClause = raw.match(
      /(?:स्टॉक|मात्रा|stock|quantity|qty)\s*(?:को|तो|है|कर\s*दो|करो|is|to)?\s*([^,।\n]+?)(?=(?:\s+(?:और|and)|$|[,।\n]))/iu,
    )?.[1] ??
      raw.match(/([0-9०-९\p{L}\s]+?)\s*(?:पीस|pieces|pcs|units?|इकाई)\b/iu)
        ?.[1];
    if (stockClause && intent === "createProduct") {
      const nums = spokenNumbers(stockClause);
      if (nums.length === 1 && validAmount("quantity", nums[0])) {
        out.quantity = nums[0];
      }
    }

    const categoryClause = raw.match(
      /(?:कैटेगरी|श्रेणी|category)\s*(?:को|तो|है|कर\s*दो|करो|is|to)?\s*([^,।\n]+?)(?=(?:\s+(?:और|and)\s+(?:कीमत|price|स्टॉक|stock|नाम|name)|$|[,।\n]))/iu,
    )?.[1];
    const resolvedCategory = categoryFrom(categoryClause ?? raw);
    if (
      resolvedCategory &&
      (categoryClause !== undefined ||
        options.activeField === "category" ||
        /\b(?:textiles?|pottery|decor)\b|वस्त्र|मिट्टी के बर्तन|सजावट/iu.test(
          raw,
        ))
    ) {
      out.category = resolvedCategory;
    }

    if (!options.isContinuation && intent === "createProduct") {
      const afterIntro = raw.match(
        /(?:(?:एक\s*)?(?:नया\s*)?(?:प्रोडक्ट|उत्पाद|product)\s*(?:जोड़ो|ऐड\s*करो|बनाओ|add(?:\s+karo)?|jodo)|add\s+(?:a\s+)?new\s+product)\s*[,:-]?\s*(.+)/iu,
      )?.[1]?.trim();
      if (
        afterIntro &&
        !/^(?:name|नाम|category|श्रेणी|price|कीमत|quantity|मात्रा)\s*[:：]/iu
          .test(afterIntro) &&
        spokenNumbers(afterIntro).length === 0
      ) {
        const cleaned = afterIntro.replace(/^(?:हाथ\s*से\s*बना\s*|handmade\s+)/iu, "")
          .trim();
        if (cleaned.length >= 2 && cleaned.length <= 120) {
          out.name = cleaned;
        }
      }
    }
  }

  if (intent === "createShop") {
    const shopCategory = categoryFrom(raw);
    if (shopCategory) out.category = shopCategory;
    const cityMatch = raw.match(
      /(?:शहर|city)\s*(?:है|is|:)?\s*([a-zA-Z\p{L}]+)/iu,
    )?.[1] ??
      raw.match(/^([a-zA-Z\p{L}]{2,30})\s+(?:में\s+है|mein\s+hai)/iu)?.[1] ??
      raw.match(/\bin\s+([a-zA-Z]{2,30})\b/iu)?.[1];
    if (cityMatch) out.artisan = cityMatch.trim();
  }

  return out;
}

const fieldLabels: Record<string, Record<AppLanguage, string>> = {
  name: { en: "Name", hi: "नाम", mr: "नाव" },
  artisan: { en: "Artisan / City", hi: "कारीगर / शहर", mr: "कारागीर / शहर" },
  category: { en: "Category", hi: "श्रेणी", mr: "वर्ग" },
  price: { en: "Price", hi: "कीमत", mr: "किंमत" },
  quantity: { en: "Stock", hi: "स्टॉक", mr: "साठा" },
  description: { en: "Description", hi: "विवरण", mr: "वर्णन" },
  product: { en: "Product", hi: "उत्पाद", mr: "उत्पादन" },
  customer: { en: "Customer", hi: "ग्राहक", mr: "ग्राहक" },
  amount: { en: "Amount", hi: "राशि", mr: "रक्कम" },
  orderRef: { en: "Order", hi: "ऑर्डर", mr: "ऑर्डर" },
  nextStatus: { en: "New status", hi: "नई स्थिति", mr: "नवीन स्थिती" },
};

const categoryLabels: Record<string, Record<AppLanguage, string>> = {
  pottery: { en: "Pottery", hi: "मिट्टी के बर्तन", mr: "मातीची भांडी" },
  textiles: { en: "Textiles", hi: "वस्त्र", mr: "वस्त्रे" },
  decor: { en: "Home Decor", hi: "सजावट", mr: "सजावट" },
};

export function localizedFieldLabel(field: string, lang: AppLanguage): string {
  return fieldLabels[field]?.[lang] ?? field;
}

export function localizedSlotValue(
  field: Field,
  value: string | number,
  lang: AppLanguage,
): string {
  if (field === "category" && categories.includes(String(value))) {
    return categoryLabels[String(value)]?.[lang] ?? String(value);
  }
  if ((field === "price" || field === "amount") && typeof value === "number") {
    return `₹${value}`;
  }
  return String(value);
}

export function buildTaskSteps(
  requiredFields: readonly Field[],
  slots: Slots,
  changedSlots: ReadonlySet<Field>,
): VoiceTaskStep[] {
  return requiredFields.map((key) => {
    const value = slots[key];
    if (value === undefined || value === "") {
      return { key, status: "missing" };
    }
    return {
      key,
      status: changedSlots.has(key) ? "corrected" : "filled",
      value,
    };
  });
}

export function buildClarifyReply(
  nextField: Field,
  slots: Slots,
  changedSlots: ReadonlySet<Field>,
  lang: AppLanguage,
): string {
  const question = {
    en: {
      name: "What name should I save?",
      artisan: "Which artisan or city should I add?",
      category: "Which category? Pottery, textiles, or decor?",
      price: "What price in rupees?",
      quantity: "How many pieces are in stock?",
      description: "Add a short description, or say skip.",
      product: "Which product do you want to update?",
      customer: "Which customer is this for?",
      amount: "What is the amount in rupees?",
      orderRef: "Which order number?",
      nextStatus: "Which status should I set?",
    },
    hi: {
      name: "नाम क्या रखना है?",
      artisan: "कारीगर या शहर का नाम बताएँ।",
      category: "श्रेणी क्या रखें — मिट्टी के बर्तन, वस्त्र या सजावट?",
      price: "कीमत कितने रुपये रखनी है?",
      quantity: "स्टॉक में कितने पीस हैं?",
      description: "छोटा विवरण बताएँ, या 'छोड़ो' बोलें।",
      product: "किस उत्पाद में बदलाव करना है?",
      customer: "यह किस ग्राहक के लिए है?",
      amount: "राशि कितने रुपये है?",
      orderRef: "कौन-सा ऑर्डर नंबर है?",
      nextStatus: "ऑर्डर की नई स्थिति क्या रखनी है?",
    },
    mr: {
      name: "नाव काय ठेवायचे?",
      artisan: "कारागीर किंवा शहराचे नाव सांगा.",
      category: "कोणता वर्ग ठेवायचा — मातीची भांडी, वस्त्रे की सजावट?",
      price: "किंमत किती रुपये ठेवायची?",
      quantity: "साठ्यात किती नग आहेत?",
      description: "थोडक्यात वर्णन सांगा किंवा 'सोडा' बोला.",
      product: "कोणत्या उत्पादनात बदल करायचा आहे?",
      customer: "हे कोणत्या ग्राहकासाठी आहे?",
      amount: "रक्कम किती रुपये आहे?",
      orderRef: "कोणता ऑर्डर क्रमांक आहे?",
      nextStatus: "ऑर्डरची नवीन स्थिती कोणती ठेवायची?",
    },
  }[lang][nextField as keyof typeof fieldLabels] ??
    localizedFieldLabel(nextField, lang);

  if (changedSlots.size > 0) {
    const updates = [...changedSlots]
      .filter((f) => slots[f] !== undefined)
      .map((f) =>
        `${localizedFieldLabel(f, lang)}: ${localizedSlotValue(f, slots[f]!, lang)}`
      )
      .join(", ");
    const ack = lang === "hi"
      ? `ठीक किया (${updates})।`
      : lang === "mr"
      ? `बदलले (${updates}).`
      : `Updated (${updates}).`;
    return `${ack} ${question}`;
  }
  return question;
}

export function buildSummaryText(
  requiredFields: readonly Field[],
  slots: Slots,
  lang: AppLanguage,
): { summaryText: string; replyText: string } {
  const parts = requiredFields
    .filter((f) => slots[f] !== undefined && slots[f] !== "")
    .map((f) =>
      `${localizedFieldLabel(f, lang)}: ${localizedSlotValue(f, slots[f]!, lang)}`
    );
  const summaryText = parts.join(" · ");
  const prompt = lang === "hi"
    ? "सारांश तैयार है। क्या मैं इसे सहेज दूँ?"
    : lang === "mr"
    ? "सारांश तयार आहे. जतन करू का?"
    : "Here is the summary. Shall I save this?";
  return { summaryText, replyText: prompt };
}
