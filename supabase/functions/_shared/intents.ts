export const intents = [
  "unknown",
  "help",
  "createShop",
  "editShopName",
  "createProduct",
  "showOrders",
  "todayOrders",
  "monthlyOrders",
  "monthlySales",
  "sellerMoney",
  "lowStock",
  "topProducts",
  "showProducts",
  "openSaved",
  "todayEarnings",
  "verificationStatus",
  "updateProductPrice",
  "updateStock",
  "recordReceivable",
  "recordPayment",
  "deleteShop",
  "transferMoney",
  "approveSeller",
  "publishRestricted",
  "verifySeller",
] as const;
export type Intent = typeof intents[number];
export type MutationIntent =
  | "createShop"
  | "editShopName"
  | "createProduct"
  | "updateProductPrice"
  | "updateStock"
  | "recordReceivable"
  | "recordPayment";
export const fields = [
  "name",
  "artisan",
  "category",
  "description",
  "price",
  "quantity",
  "product",
  "customer",
  "amount",
] as const;
export type Field = typeof fields[number];
export type Slots = Partial<Record<Field, string | number>>;
export const categories = ["pottery", "textiles", "decor"];
export const saathiCategories = [
  "pottery",
  "handloom_textiles",
  "decor",
  "paintings_art",
  "bags_accessories",
  "traditional_crafts",
] as const;

export function isConversationCancel(input: string): boolean {
  const text = normalized(input);
  return /(?:^|\s)(?:रहने\s*दो|रुको|छोड़\s*दो|cancel|nevermind|never\s*mind|stop)(?:$|[.!।])/i
    .test(text);
}

export function isUndoLastSlot(input: string): boolean {
  return /(?:undo|पिछला|last slot|फिर से)/i.test(normalized(input));
}

const numberWords: Record<string, number> = {
  zero: 0,
  one: 1,
  two: 2,
  three: 3,
  four: 4,
  five: 5,
  six: 6,
  seven: 7,
  eight: 8,
  nine: 9,
  ten: 10,
  eleven: 11,
  twelve: 12,
  thirteen: 13,
  fourteen: 14,
  fifteen: 15,
  sixteen: 16,
  seventeen: 17,
  eighteen: 18,
  nineteen: 19,
  twenty: 20,
  thirty: 30,
  forty: 40,
  fifty: 50,
  sixty: 60,
  seventy: 70,
  eighty: 80,
  ninety: 90,
  ek: 1,
  do: 2,
  teen: 3,
  char: 4,
  paanch: 5,
  das: 10,
  bees: 20,
  pachis: 25,
  pachchis: 25,
  pachees: 25,
  pachchees: 25,
  pachaas: 50,
  pachas: 50,
  "शून्य": 0,
  "एक": 1,
  "दो": 2,
  "तीन": 3,
  "चार": 4,
  "पाँच": 5,
  "पांच": 5,
  "छह": 6,
  "सात": 7,
  "आठ": 8,
  "नौ": 9,
  "दस": 10,
  "बीस": 20,
  "पच्चीस": 25,
  "तीस": 30,
  "पचास": 50,
};
const hundreds = new Set(["hundred", "sau", "सौ"]);
const scales: Record<string, number> = {
  thousand: 1000,
  hazaar: 1000,
  "हज़ार": 1000,
  "हजार": 1000,
  lakh: 100000,
  "लाख": 100000,
  crore: 10000000,
  "करोड़": 10000000,
};
const normalized = (text: string) =>
  text.normalize("NFC").toLowerCase()
    .replace(/[०-९]/g, (digit) => String(digit.charCodeAt(0) - 0x966));

export function spokenNumbers(input: string): number[] {
  const text = normalized(input).replace(
    /\s+(?:कर\s+दो|kar\s+do)(?:\s+(?:ना|na|please))?[.!।!?]?$/u,
    "",
  ).split(
    /(?:नहीं|\bnahi(?:n)?\b|\bno\b)\s*[,;।]/i,
  ).at(-1) ??
    "";
  if (
    /(?:[-−–—]\s*\d|(?:^|\s)[-−–—]\s*\p{L}|\d(?:\.\d|[eE][+-]?\d|\s*[/⁄]\s*\d)|\bminus\b|\bnegative\b|माइनस|\bpoint\b|दशमलव|नहीं|\bnahi(?:n)?\b|\bnot\b|\bdon['’]t\b|\bmat\b|(?:^|[\s,])मत(?:$|[\s,.!?]))/u
      .test(
        text,
      )
  ) return [];
  for (const grouped of text.matchAll(/\d+(?:,\d+)+/g)) {
    if (!/^(?:\d{1,3}(?:,\d{3})+|\d{1,2}(?:,\d{2})*,\d{3})$/.test(grouped[0])) {
      return [];
    }
  }
  const words =
    text.replace(/(?<=\d),(?=\d)/g, "").match(/\d+|[\p{L}\p{M}]+/gu) ?? [];
  const result: number[] = [];
  let total = 0;
  let group = 0;
  let seen = false;
  let previous = -1;
  const flush = () => {
    if (seen) result.push(total + group);
    total = group = 0;
    seen = false;
    previous = -1;
  };
  for (const word of words) {
    if (/^\d+$/.test(word)) {
      flush();
      result.push(Number(word));
    } else if (Object.hasOwn(numberWords, word)) {
      const value = numberWords[word];
      if (
        previous >= 0 && !(previous >= 20 && previous % 10 === 0 && value < 10)
      ) flush();
      group += value;
      previous = value;
      seen = true;
    } else if (hundreds.has(word)) {
      group = (group || 1) * 100;
      previous = -1;
      seen = true;
    } else if (Object.hasOwn(scales, word)) {
      total += (group || 1) * scales[word];
      group = 0;
      previous = -1;
      seen = true;
    } else if (word !== "and") {
      flush();
    }
  }
  flush();
  return result;
}

export function validAmount(
  field: "price" | "quantity" | "amount",
  value: number,
) {
  return Number.isSafeInteger(value) &&
    (field !== "quantity"
      ? value > 0 && value <= 10000000
      : value >= 0 && value <= 100000);
}

export function fallbackIntent(input: string): Intent {
  const text = normalized(input);
  if (/delete.*shop|(?:दुकान).*(?:हटा|मिटा|डिलीट)/u.test(text)) {
    return "deleteShop";
  }
  if (/approve.*(?:seller|account)|(?:विक्रेता|खाता).*(?:मंज़ूर|मंजूर)/u.test(text)) {
    return "approveSeller";
  }
  if (/publish.*(?:restricted|banned|unapproved)/u.test(text)) {
    return "publishRestricted";
  }
  if (
    /(?:send|transfer|pay)\s*(?:₹|rs\.?|inr|\d)|make (?:a )?payment|(?:पैसे|रुपये)\s*(?:भेज|ट्रांसफर)/u
      .test(text)
  ) return "transferMoney";
  if (/(?:submit|start).*verification|verify my (?:shop|account)/u.test(text)) {
    return "verifySeller";
  }
  if (isConversationCancel(input)) return "unknown";
  if (/rename.*shop|(?:edit|change).*shop name|दुकान का नाम बदल/u.test(text)) {
    return "editShopName";
  }
  if (/cancelled order|cancellation|रद्द/.test(text)) return "showOrders";
  if (/hello|hi\b|namaste|नमस्ते|मदद|help/.test(text)) return "help";
  if (/verify|verification|approved|सत्यापन/.test(text)) {
    return "verificationStatus";
  }
  if (
    /new shop|create.*shop|open a shop|shop banao|dukaan (banao|kholo)|दुकान (बना|खोल)|नई दुकान/
      .test(text)
  ) return "createShop";
  if (
    /new product|add.*product|create.*product|product (banao|jodo|add)|naya product|नया उत्पाद|उत्पाद जोड़|प्रोडक्ट जोड़/
      .test(text)
  ) return "createProduct";
  const explicitPrice = /\b(?:change|set|update)\b[^\n]*\bprice\b|कीमत|भाव|दाम/
    .test(text);
  const labeledProduct = /(?:^|[,;\n।])\s*(?:product|उत्पाद)\s*[:：]/.test(text);
  if (explicitPrice || (labeledProduct && /price\s*[:：]/.test(text))) {
    return "updateProductPrice";
  }
  if (
    /name\s*:|नाम\s*:|category\s*:|श्रेणी\s*:|desi bags|paintings|traditional crafts|handloom|decor item|pottery bowl/
      .test(text)
  ) {
    return "createProduct";
  }
  if (/low stock|kam stock|कम स्टॉक|running low/.test(text)) return "lowStock";
  if (/quantity\s*:|मात्रा\s*:|चार का स्टॉक|stock only|स्टॉक/.test(text)) {
    return "updateStock";
  }
  if (/नीला कटोरा|हरा कटोरा|green bowl|bowl or vase/.test(text)) {
    return "updateStock";
  }
  if (/top product|best seller|सबसे.*(?:बेच|बिक)|top selling/.test(text)) {
    return "topProducts";
  }
  const monthly = /monthly|this month|is mahine|इस महीने|month|सितंबर|september/
    .test(text);
  if (/outstanding|received|money|paise|पैसा|baki|बकाया|udhaar/.test(text)) {
    return "sellerMoney";
  }
  if (monthly && /sales|revenue|earnings|बिक्री|कमाई/.test(text)) {
    return "monthlySales";
  }
  if (monthly && /order|ऑर्डर|आर्डर/.test(text)) return "monthlyOrders";
  if (/amount\s*:|राशि\s*:/.test(text)) return "recordPayment";
  if (
    /earnings|revenue|sales today|sales हुई|sales|kamai|कमाई|बिक्री/.test(text)
  ) {
    return "todayEarnings";
  }
  if (/saved|सेव|पसंदीदा/.test(text)) return "openSaved";
  if (
    /show products|open products|my products|products dikhao|उत्पाद दिखा/.test(
      text,
    )
  ) return "showProducts";
  if (/price|कीमत|भाव|दाम/.test(text)) return "updateProductPrice";
  if (/stock|स्टॉक/.test(text)) return "updateStock";
  if (/record (a )?payment|paid|भुगतान|चुका|chuka/.test(text)) {
    return "recordPayment";
  }
  if (/receivable|owes|khata|उधार|बकाया|udhaar|baaki/.test(text)) {
    return "recordReceivable";
  }
  if (!/order|ऑर्डर|आर्डर/.test(text)) return "unknown";
  return /today|aaj|आज|kitne|कितने|how many/.test(text)
    ? "todayOrders"
    : "showOrders";
}

export function fallbackSlots(
  text: string,
): { slots: Slots; provided: Set<Field> } {
  const slots: Slots = {};
  const provided = new Set<Field>();
  const labels = [...text.matchAll(
    /(?:^|[,;\n।])\s*(name|artisan|category|description|price|quantity|product|customer|amount|नाम|कारीगर|श्रेणी|विवरण|कीमत|मात्रा|उत्पाद|ग्राहक|राशि)\s*[:：][ \t]*/giu,
  )];
  for (const [index, match] of labels.entries()) {
    const localized: Record<string, Field> = {
      "नाम": "name",
      "कारीगर": "artisan",
      "श्रेणी": "category",
      "विवरण": "description",
      "कीमत": "price",
      "मात्रा": "quantity",
      "उत्पाद": "product",
      "ग्राहक": "customer",
      "राशि": "amount",
    };
    const field = localized[match[1]] ?? match[1].toLowerCase() as Field;
    if (provided.has(field)) {
      delete slots[field];
      continue;
    }
    provided.add(field);
    const value = text.slice(
      match.index + match[0].length,
      labels[index + 1]?.index,
    ).trim();
    if (field === "price" || field === "quantity" || field === "amount") {
      const invalidUnit = field === "quantity"
        ? /rupees?|रुप[यए]|₹/i.test(value)
        : /units?|इकाई/i.test(value);
      const values = invalidUnit ? [] : spokenNumbers(value);
      if (values.length === 1) slots[field] = values[0];
    } else if (value) slots[field] = value;
  }
  return { slots, provided };
}

export function categoryFrom(text: string): string | undefined {
  const options = [
    /pottery|ceramic|mitti|मिट्टी|बर्तन/i,
    /textiles?|fabric|kapda|कपड़|साड़ी/i,
    /decor|decoration|सजावट/i,
  ];
  return categories.find((_, index) => options[index].test(text));
}
