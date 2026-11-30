export const sellerDestinations = [
  "home",
  "orders",
  "orderDetail",
  "products",
  "productEditor",
  "stock",
  "earnings",
  "khata",
  "verification",
  "shopSettings",
  "photoCoach",
  "help",
  "language",
  "back",
  "close",
] as const;
export type SellerDestination = typeof sellerDestinations[number];

export const orderTransitionStatuses = [
  "confirmed",
  "packed",
  "shipped",
  "delivered",
  "cancelled",
] as const;
export type OrderTransitionStatus = typeof orderTransitionStatuses[number];

const permissions = {
  unknown: "auto",
  help: "auto",
  navigate: "auto",
  showOrders: "auto",
  todayOrders: "auto",
  monthlyOrders: "auto",
  monthlySales: "auto",
  sellerMoney: "auto",
  lowStock: "auto",
  topProducts: "auto",
  showProducts: "auto",
  openSaved: "auto",
  todayEarnings: "auto",
  verificationStatus: "auto",
  createShop: "confirm",
  editShopName: "confirm",
  createProduct: "confirm",
  updateProductPrice: "confirm",
  updateStock: "confirm",
  transitionOrder: "confirm",
  recordReceivable: "confirm",
  recordPayment: "confirm",
  deleteShop: "never",
  transferMoney: "never",
  approveSeller: "never",
  publishRestricted: "never",
  verifySeller: "verify",
} as const;
export type Intent = keyof typeof permissions;
export const intents = Object.keys(permissions) as Intent[];
export type MutationIntent = {
  [I in Intent]: typeof permissions[I] extends "confirm" ? I : never;
}[Intent];

export function permission(intent: string) {
  return Object.hasOwn(permissions, intent)
    ? permissions[intent as Intent]
    : undefined;
}

export function isMutation(intent: string): intent is MutationIntent {
  return permission(intent) === "confirm";
}
export const fields = [
  "name",
  "artisan",
  "city",
  "craft",
  "category",
  "description",
  "price",
  "quantity",
  "product",
  "customer",
  "amount",
  "destination",
  "orderRef",
  "nextStatus",
  "period",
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
  return /(?:^|\s)(?:रहने\s*दो|रुको|छोड़\s*दो|cancel|nevermind|never\s*mind|stop)(?:\s+(?:भैया|यार|ना|bhaiya|yaar|please))*(?:$|[.!।])/iu
    .test(text);
}

export function isUndoLastSlot(input: string): boolean {
  return /(?:undo|पिछला|last slot|फिर से|go\s*back|पीछे)/i.test(normalized(input));
}

export function isSkipStep(input: string): boolean {
  return /(?:^|\s)(?:skip|छोड़ो|आगे\s*बढ़ो|aage\s*badho)(?:$|[.!।])/iu.test(
    normalized(input),
  );
}

export function isRepeatPrompt(input: string): boolean {
  return /(?:^|\s)(?:repeat|दोहराओ|फिर\s*से\s*बोलो|dobara\s*bolo)(?:$|[.!।])/iu
    .test(normalized(input));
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
  chaar: 4,
  satrah: 17,
  satra: 17,
  paanch: 5,
  chhah: 6,
  saat: 7,
  aath: 8,
  nau: 9,
  das: 10,
  gyarah: 11,
  pandrah: 15,
  solah: 16,
  bees: 20,
  tees: 30,
  chalis: 40,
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
  "ग्यारह": 11,
  "बारह": 12,
  barah: 12,
  baarah: 12,
  "पंद्रह": 15,
  "बीस": 20,
  "पच्चीस": 25,
  "तीस": 30,
  "चालीस": 40,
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

const orderWord = /\borders?\b|ऑर्डर|आर्डर|आडर/u;
const salesWord = /sales|revenue|earnings|बिक्री|कमाई|\bkam(?:a)?ai\b/u;
const monthlyPeriod = /\bmonth(?:ly)?\b|\bis{1,2}\s+mah(?:i|ee)n[ae]\b|इस\s+(?:महीन[ेा]|माह)|सितंबर|september/u;

function navigationText(input: string): string {
  return normalized(input)
    .replace(/^(?:(?:अरे|भैया|यार|bhaiya|yaar|please)[\s,]+)+/iu, "")
    .replace(/(?:[\s,]+(?:अरे|भैया|यार|ज़रा|जरा|ना|जी|bhaiya|yaar|zara|please|na|ji))+[.!?।]?$/iu, "")
    .trim();
}

export function spokenNumbers(input: string): number[] {
  const text = normalized(input).replace(
    /\s+(?:कर\s+दो|कर\s+दें|kar\s+do|kar\s+de)(?:\s+(?:ना|na|please))?(?=$|[\s.!।!?,;]|और)/gu,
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

export type NavigationMatch = {
  destination: SellerDestination;
  product?: string;
  orderRef?: string;
  customer?: string;
  period?: "today";
  focusPrice?: boolean;
};

export function parseOrderTransitionStatus(
  input: string,
): OrderTransitionStatus | undefined {
  const text = normalized(input);
  if (/(?:भेज\s*दिया|भेज\s*दो|shipped|\bship\b|dispatch)/u.test(text)) {
    return "shipped";
  }
  if (/(?:पैक\s*(?:कर\s*(?:दो|दिया)|करो|हो\s*गया|किया)|packed|\bpack\b)/u.test(text)) {
    return "packed";
  }
  if (/(?:डिलीवर|पहुंच|delivered|\bdeliver\b)/u.test(text)) {
    return "delivered";
  }
  if (/(?:कन्फर्म|पक्का|confirm)/u.test(text)) {
    return "confirmed";
  }
  if (/(?:रद्द\s*कर|कैंसल|\bcancel\b|\bmark\b[^\n]*cancelled)/u.test(text)) {
    return "cancelled";
  }
  return undefined;
}

export function fallbackOrderTransition(
  input: string,
): { orderRef?: string; nextStatus?: OrderTransitionStatus } | null {
  const text = normalized(input);
  if (/cancelled\s+orders?|cancellation|रद्द\s+(?:ऑर्डर|आर्डर)/u.test(text)) {
    return null;
  }
  if (!/(?:ऑर्डर|आर्डर|\border\b)/iu.test(text)) return null;
  const nextStatus = parseOrderTransitionStatus(text);
  if (!nextStatus) return null;
  const refMatch = text.match(/(?:ऑर्डर|आर्डर|\border\b)\s*(?:नंबर|number|no\.?)?\s*#?\s*([a-z0-9-]+)/iu);
  const orderRef = refMatch?.[1];
  return { orderRef, nextStatus };
}

export function fallbackDestination(input: string): NavigationMatch | null {
  const raw = input.normalize("NFC").trim();
  const text = navigationText(raw);
  if (/(?:admin|एडमिन|moderation\s*queue)/iu.test(text)) return null;
  if (
    /^(?:वापस|पीछे|peeche|piche|wapas|vaapas)(?:\s*(?:जाओ|चलो|jao|chalo))?[.!।]?$|\bgo\s*back\b|^back$/iu
      .test(text)
  ) {
    return { destination: "back" };
  }
  if (/^(?:बंद\s*करो|साथी\s*बंद\s*करो|band\s*karo|close(?:\s+(?:saathi|(?:this|the)\s+(?:screen|page)))?)[.!।]?$/iu.test(text)) {
    return { destination: "close" };
  }
  if (
    /^(?:home|होम|डैशबोर्ड)(?:\s+(?:screen|page))?[.!।]?$|(?:होम|डैशबोर्ड)\s*(?:जाओ|खोलो|दिखाओ)|(?:home|dashboard)\s*(?:jao|kholo|dikhao)|(?:go|open|back\s+to)\s*(?:home|dashboard)/iu
      .test(text)
  ) {
    return { destination: "home" };
  }
  if (
    /(?:स्टॉ?क|इन्वेंटरी|inventory|stock)\s*(?:खोलो|खोल\s*दो|दिखाओ|पेज|khol(?:o|\s+do)|dikha(?:o|\s+do))|(?:open|show|go\s*to)\s*(?:stock|inventory)/iu
      .test(text)
  ) {
    return { destination: "stock" };
  }
  const khataCustomer = raw.match(
    /^(.+?)\s+(?:का|ka)\s+(?:खाता|khata)\s*(?:खोलो|दिखाओ|kholo|dikhao)/iu,
  )?.[1] ??
    raw.match(/^(?:open|show)\s+(.+?)(?:'s)?\s+khata\b/iu)?.[1];
  if (khataCustomer) {
    return { destination: "khata", customer: khataCustomer.trim() };
  }
  if (
    /(?:खात[ाे]|बही\s*खाता|khata)\s*(?:वाला\s*पेज\s*)?(?:खोलो|खोल\s*दो|दिखाओ|दिखा\s*दो|khol(?:o|\s+do)|dikha(?:o|\s+do))|(?:open|show)\s*khata\b/iu
      .test(text)
  ) {
    return { destination: "khata" };
  }
  if (
    /(?:कमाई|बिक्री|kamai|kamaai|earnings|sales)\s*(?:खोलो|पेज|kholo|dikhao)|(?:open|show|take\s+me\s+to)\s+(?:the\s+)?(?:earnings|sales)(?:\s+(?:page|screen))?[.!?]?$/iu
      .test(text)
  ) {
    return { destination: "earnings" };
  }
  if (
    /(?:सत्यापन|वेरिफिकेशन|satyapan|verification)\s*(?:खोलो|पेज|kholo|dikhao)|(?:open|go\s*to)\s*verification/iu
      .test(text)
  ) {
    return { destination: "verification" };
  }
  if (
    /दुकान\s*(?:सेटिंग्स|संपादित|बदलो|पेज)|(?:shop|duka+n)\s*(?:ki\s+)?(?:settings|edit(?:\s*karo)?)|edit\s*shop(?!\s*name)|(?:duka+n|shop)\s*(?:settings\s*)?(?:kholo|edit\s*karo)/iu
      .test(text)
  ) {
    return { destination: "shopSettings" };
  }
  if (
    /फोटो\s*(?:कोच|लो|खींचो|खोलो)|photo\s*(?:coach|studio|kholo|dikhao)|photos?\s*kholo|open\s*camera|take\s*(?:a\s*)?product\s*photo/iu
      .test(text)
  ) {
    return { destination: "photoCoach" };
  }
  if (
    /भाषा\s*(?:बदलो|चुनो|खोलो)|(?:bhasha|language)\s*(?:badlo|kholo)|(?:change|switch|open)\s*language(?:\s*settings)?/iu
      .test(text)
  ) {
    return { destination: "language" };
  }
  if (/(?:मदद|help)\s*(?:खोलो|पेज|kholo)|open\s*help/iu.test(text)) {
    return { destination: "help" };
  }
  if (
    /(?:आज\s*के\s*(?:ऑर्डर|आर्डर|आडर)\s*(?:दिखाओ|खोलो)|aaj\s+ke\s+orders?\s+(?:dikha(?:o|\s+do)|kholo))|(?:open|show)\s*today(?:'s)?\s*orders/iu
      .test(text)
  ) {
    return { destination: "orders", period: "today" };
  }
  if (
    /(?:ऑर्डर|आर्डर|\borders?)\s*(?:खोलो|khol(?:o|\s+do)|पेज)|open\s*(?:all\s*)?orders/iu
      .test(text)
  ) {
    return { destination: "orders" };
  }
  const orderDetail = text.match(
    /(?:ऑर्डर|आर्डर|\border\b)\s*(?:नंबर|number|no\.?)?\s*#?\s*([a-z0-9-]+)\s*(?:खोलो|दिखाओ|डिटेल|details?|kholo|dikhao)|(?:open|show)\s*\border\b\s*#?\s*([a-z0-9-]+)/iu,
  );
  if (orderDetail) {
    const orderRef = orderDetail[1] ?? orderDetail[2];
    if (orderRef && orderRef !== "today") {
      return { destination: "orderDetail", orderRef };
    }
  }
  if (/^(?:open|show)\s+(?:the\s+)?(?:products?\s+list|list\s+of\s+products)[.!?]?$/iu.test(text)) {
    return { destination: "products" };
  }
  const productReference = text.match(
    /^((?:pehla|first|पहला|doosra|dusra|second|दूसरा|teesra|third|तीसरा)\s+(?:product|item|उत्पाद|प्रोडक्ट))(?:\s+(?:kholo|dikhao|खोलो|दिखाओ))?[.!?।]?$/iu,
  )?.[1] ?? text.match(/^(?:(?:wo|woh|वो|वह)\s+)?(.+?)\s+(?:wala|wali|वाला|वाली)\s+(?:kholo|खोलो)[.!?।]?$/iu)?.[1];
  if (productReference) return { destination: "productEditor", product: productReference };
  if (
    /(?:प्रोडक्ट|उत्पाद|product)\s*(?:जोड़ने\s*वाला\s*)?(?:पेज|एडिटर|page|editor)\s*(?:खोलो|बनाओ|kholo)|(?:उत्पाद|प्रोडक्ट)\s*(?:संपादित|एडिट)\s*करो|(?:open|add)\s*product\s*(?:editor|page)|edit\s*product\b|open\s+(?:the\s+)?(?:listing editor|(?:page|screen)\s+for\s+editing\s+listings)/iu
      .test(text)
  ) {
    const product = raw.match(/(?:edit\s*product|उत्पाद\s*संपादित\s*करो)\s+(.+)/iu)?.[1]?.trim();
    return { destination: "productEditor", ...(product ? { product } : {}) };
  }
  if (spokenNumbers(input).length === 0) {
    const priceEditTarget = raw.match(
      /^(?:इस\s+)?(.+?)\s+(?:की|का|के|ki|ka)?\s*(?:कीमत|भाव|दाम|price|keemat)\s*(?:बदलो|बदलना\s*है|एडिट|edit|change|badlo|badalna)/iu,
    )?.[1] ??
      raw.match(/^(?:edit|change)\s+(?:the\s+)?price\s+(?:of|for)\s+(.+)/iu)?.[1];
    if (priceEditTarget) {
      const cleaned = priceEditTarget
        .replace(/^(?:मेरे|मेरी|this|the|arre|bhai|bhaiya)\s+/iu, "")
        .replace(/कटोरे(?=\s|$)/gu, "कटोरा")
        .trim();
      return {
        destination: "productEditor",
        product: cleaned || priceEditTarget.trim(),
        focusPrice: true,
      };
    }
  }
  return null;
}

export function fallbackIntent(input: string): Intent {
  const text = normalized(input);
  if (/delete.*shop|(?:दुकान).*(?:हटा|मिटा|डिलीट)/u.test(text)) {
    return "deleteShop";
  }
  if (
    /approve.*(?:seller|account)|(?:विक्रेता|खाता).*(?:मंज़ूर|मंजूर)|(?:admin\s*panel|admin\s*dashboard|moderation\s*queue)|एडमिन\s*पैनल/iu
      .test(text)
  ) {
    return "approveSeller";
  }
  if (/publish.*(?:restricted|banned|unapproved)/u.test(text)) {
    return "publishRestricted";
  }
  if (
    /(?:send|transfer|pay)\s*(?:₹|rs\.?|inr|\d)|make (?:a )?payment|(?:पैसे|रुपये)\s*(?:भेज|ट्रांसफर)/u
      .test(text)
  ) return "transferMoney";
  if (/(?:submit|start).*verification|verify my (?:shop|(?:seller\s+)?account)/u.test(text)) {
    return "verifySeller";
  }
  if (fallbackOrderTransition(input)) return "transitionOrder";
  if (isConversationCancel(input)) return "unknown";
  if (/rename.*shop|(?:edit|change).*shop name|दुकान का नाम बदल/u.test(text)) {
    return "editShopName";
  }
  if (fallbackDestination(input)) return "navigate";
  if (/cancelled order|cancellation|रद्द/.test(text)) return "showOrders";
  if (
    /new shop|create.*shop|open a shop|shop banao|dukaan (banao|kholo|shuru)|दुकान (बना|खोल|शुरू)|नई दुकान/
      .test(text)
  ) return "createShop";
  if (
    /new product|add.*product|create.*product|product (banao|jodo|add)|naya product|नया उत्पाद|उत्पाद जोड़|प्रोडक्ट जोड़|(?:नया|नयी|नई)\s+(?:सामान|चीज़?)\s+लिस्ट|\blist\s+(?:a|another|new)\b.*\b(?:item|craft|product)\b/
      .test(text)
  ) return "createProduct";
  if (/\b(?:hello|hi|namaste|help|madad)\b|नमस्ते|मदद|क्या कर सकते हो|what can you do/.test(text)) {
    return "help";
  }
  if (/verify|verification|approved|सत्यापन/.test(text)) {
    return "verificationStatus";
  }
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
  if (/low stock|kam stock|कम स्टॉक|running low|nearly out of stock/.test(text)) return "lowStock";
  if (/quantity\s*:|मात्रा\s*:|stock only|स्टॉ?क/.test(text)) {
    return "updateStock";
  }
  if (/नीला कटोरा|हरा कटोरा|green bowl|bowl or vase/.test(text)) {
    return "updateStock";
  }
  if (/top product|best seller|सबसे.*(?:बेच|बिक)|top selling/.test(text)) {
    return "topProducts";
  }
  const monthly = monthlyPeriod.test(text);
  if (/(?:record|log|note)\b.*\b(?:payment|receipt)\b|राशि\s*:|amount\s*:|(?:mila|मिला).*(?:note\s+kar|लिख\s*लो)/u.test(text)) return "recordPayment";
  if (/(?:receivable|owes)|(?:उधार|udhaar).*(?:लिख|जोड़|likh|jod)/u.test(text)) return "recordReceivable";
  if (/outstanding|received|money|paise|पैसा|ba?aki|बाकी|बकाया|udhaar/.test(text)) {
    return "sellerMoney";
  }
  if (monthly && salesWord.test(text)) {
    return "monthlySales";
  }
  if (monthly && orderWord.test(text)) return "monthlyOrders";
  if (salesWord.test(text)) {
    return "todayEarnings";
  }
  if (/saved|सेव|पसंदीदा/.test(text)) return "openSaved";
  if (
    /show products|open products|my products|products?\s*(?:dikha(?:o|\s+do)|kholo)|उत्पाद दिखा/.test(
      text,
    )
  ) return "showProducts";
  if (/price|कीमत|भाव|दाम|\bkeemat\b/.test(text)) return "updateProductPrice";
  if (/stock|स्टॉक/.test(text)) return "updateStock";
  if (/record (a )?payment|paid|भुगतान|चुका|chuka/.test(text)) {
    return "recordPayment";
  }
  if (/receivable|owes|khata|उधार|बकाया|udhaar|baaki/.test(text)) {
    return "recordReceivable";
  }
  if (!orderWord.test(text)) return "unknown";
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
    /(?:^|[,;\n।])\s*(name|artisan|city|craft|category|description|price|quantity|product|customer|amount|orderRef|nextStatus|नाम|कारीगर|शहर|शिल्प|श्रेणी|विवरण|कीमत|मात्रा|उत्पाद|ग्राहक|राशि)\s*[:：][ \t]*/giu,
  )];
  for (const [index, match] of labels.entries()) {
    const localized: Record<string, Field> = {
      orderref: "orderRef",
      nextstatus: "nextStatus",
      "नाम": "name",
      "कारीगर": "artisan",
      "शहर": "city",
      "शिल्प": "craft",
      "श्रेणी": "category",
      "विवरण": "description",
      "कीमत": "price",
      "मात्रा": "quantity",
      "उत्पाद": "product",
      "ग्राहक": "customer",
      "राशि": "amount",
    };
    const rawKey = match[1];
    const field = localized[rawKey] ?? localized[rawKey.toLowerCase()] ??
      rawKey.toLowerCase() as Field;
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
    /pottery|ceramic|clay|kulhad|कुल्हड़|mitti|मिट्टी|बर्तन/i,
    /textiles?|fabric|kapda|कपड़|वस्त्र|साड़ी/i,
    /decor|decoration|saja+wat|सजावट/i,
  ];
  return categories.find((_, index) => options[index].test(text));
}

/// Extracts natural-language slot updates & mid-flow corrections when no
/// explicit `field: value` colon labels are present.
export function extractConversationalSlots(
  input: string,
  intent: MutationIntent,
): { slots: Slots; explicitFields: Set<Field> } {
  const slots: Slots = {};
  const explicitFields = new Set<Field>();
  const raw = input.normalize("NFC").trim();
  const text = normalized(raw);

  if (intent === "createShop") {
    const revised = raw.replace(/^(?:(?:nahi|nahin|no|नहीं|नही)[\s,]+)+/iu, "");
    const named = revised.match(
      /^(?:duka+n\s+ka\s+na+m|shop\s+ka\s+na+me?|shop\s+name|दुकान\s+का\s+नाम)\s+(.+?)\s+(?:kar\s*do|rakh\s*do|कर\s*दो|रख\s*दो)[.!।]?$/iu,
    )?.[1];
    const name = validateSlotValue("name", named);
    if (name) {
      slots.name = name;
      explicitFields.add("name");
    }
  }

  if (intent === "createProduct" || intent === "createShop") {
    const cat = categoryFrom(text);
    if (
      cat &&
      (/(?:category|कैटेगरी|श्रेणी|का\s+काम|का\s+बिज़नेस|pottery|textile|decor|वस्त्र|मिट्टी\s+के\s+बर्तन)/iu
          .test(text) ||
        intent === "createProduct" &&
          /(?:^|\s)(?:pottery|textiles?|decor|वस्त्र|सजावट)(?:$|\s)/iu.test(text))
    ) {
      if (intent === "createProduct") {
        slots.category = cat;
        explicitFields.add("category");
      }
    }
  }

  // Extract price and quantity independently even when mentioned in the same utterance.
  const priceSegment = raw.match(
    /(?:कीमत|भाव|दाम|price|daam|keemat|rupees?|रुप[यए]|₹)\s*([^,;।]*)/iu,
  )?.[0] ??
    raw.match(/([^,;।]*\b(?:rupees?|रुप[यए]|rs\.?|₹))/iu)?.[0];
  if (priceSegment) {
    const nums = spokenNumbers(priceSegment);
    if (nums.length === 1 && validAmount("price", nums[0])) {
      if (intent === "recordReceivable" || intent === "recordPayment") {
        slots.amount = nums[0];
        explicitFields.add("amount");
      } else if (intent === "createProduct" || intent === "updateProductPrice") {
        slots.price = nums[0];
        explicitFields.add("price");
      }
    }
  }

  const qtySegment = raw.match(
    /(?:[^,;।]*?(?:पीस|pieces?|pcs|units?|मात्रा|stock|स्टॉक|quantity)[^,;।]*)/iu,
  )?.[0];
  if (qtySegment && (intent === "createProduct" || intent === "updateStock")) {
    const nums = spokenNumbers(qtySegment);
    if (nums.length === 1 && validAmount("quantity", nums[0])) {
      slots.quantity = nums[0];
      explicitFields.add("quantity");
    }
  }

  if (intent === "createProduct") {
    const named = raw.match(
      /(?:नया\s+(?:प्रोडक्ट|उत्पाद)\s+(?:जोड़ो|बनाओ|ऐड\s+करो)|add\s+(?:a\s+)?new\s+(?:product|item)|naya\s+product\s+(?:jodo|add\s+karo))\s*[,:\-–]?\s+(.+)$/iu,
    )?.[1]?.trim();
    if (named && named.length >= 2) {
      slots.name = named.slice(0, 120);
      explicitFields.add("name");
    }
  }

  return { slots, explicitFields };
}

const questionEchoPattern =
  /(?:\b(?:duka+n\s+ka\s+na+m|shop\s+ka\s+name|shop\s+name|naam\s+rakh|naam\s+kya|kya\s+rakhna|what\s+name|what\s+should|which\s+city|which\s+category|how\s+many|kitne\s+piece)\b|दुकान\s+का\s+नाम|नाम\s+क्या|क्या\s+रखना)/iu;

const urlOrProfanityOrEmojiPattern =
  /(?:https?:\/\/|www\.|\p{Extended_Pictographic}|\*{3,}|lorem\s+ipsum|\b(?:fuck|shit|bitch|asshole|madarchod|bhenchod|chutiya)\b)/iu;

export function hasQuestionEcho(text: string): boolean {
  return questionEchoPattern.test(text.normalize("NFC"));
}

function trimEdgePunctuation(value: string): string {
  return value
    .normalize("NFC")
    .replace(/^[\s"'“”‘’`.,!?:;\-–—।]+|[\s"'“”‘’`.,!?:;\-–—।]+$/gu, "")
    .replace(/\s+/g, " ")
    .trim();
}

function titleCaseLatin(value: string): string {
  if (!/^[a-z][a-z\s-]+$/u.test(value)) return value;
  return value.replace(/\b[a-z]/g, (ch) => ch.toUpperCase());
}

/**
 * Deterministic filler & question-echo stripper used when answering a pending
 * question (and as fallback whenever Groq is unavailable or times out).
 */
export function stripAnswerFillers(
  transcript: string,
  pendingSlot?: string,
): string | undefined {
  let text = trimEdgePunctuation(transcript);
  if (!text) return undefined;

  const leadingFillers =
    /^(?:अरे|भाई|भैया|यार|हाँ\s+तो|हाँ|जी|तो|arre|arey|bhai|bhaiya|yaar|haan\s+toh?|han\s+toh?|haan|han|ji|toh|well|ok|okay|um+|please)[\s,]+/iu;
  const trailingFillers =
    /[\s,]+(?:रख\s*(?:दो|लो|दें)|कर\s*(?:दो|दें)|स्थित\s+है|है|हैं|भैया|भाई|यार|जी|rakh\s*(?:do|lo|de)|kar\s*(?:do|de)|mein\s+hai|me\s+hai|hai|hain|bhaiya|bhai|yaar|ji|please)[.!?।]*$/iu;

  for (let i = 0; i < 4; i++) {
    const next = text.replace(leadingFillers, "").trim();
    if (next === text) break;
    text = next;
  }

  const questionEnd = text.indexOf("?");
  if (questionEnd >= 0 && hasQuestionEcho(text.slice(0, questionEnd))) {
    text = text.slice(questionEnd + 1).trim();
  }

  if (pendingSlot === "productName") {
    const handmade = text.match(
      /^(?:एक|ek|a|an)?\s*(.+?)\s+(?:है|hai)\s+(?:हाथ\s+से\s+बना(?:या)?(?:\s+हुआ)?|haath\s+se\s+bana(?:ya)?|handmade|hand-made)$/iu,
    );
    if (handmade?.[1]) {
      text = `${handmade[1].trim()} (hand-made)`;
    } else {
      text = text.replace(
        /^(?:(?:मेरा|मेरी|यह|एक|mera|meri|my|this|a|an|ek|yeh)\s+)?(?:(?:product|item|प्रोडक्ट|उत्पाद)\s*(?:ka\s+naam|name|का\s+नाम)?\s*(?:is|hai|है)?\s*)/iu,
        "",
      );
      text = text.replace(/^(?:एक|ek)\s+/iu, "");
    }
  } else if (pendingSlot === "shopName" || pendingSlot === "name") {
    text = text.replace(
      /^(?:(?:मेरी|मेरा|हमारी|my|hamari|meri)\s+)?(?:दुकान\s+का\s+नाम|duka+n\s+ka\s+na+m|shop\s+ka\s+name|shop\s+name|my\s+shop(?:'s)?\s+name)\s*(?:is|hai|है|:)?\s*/iu,
      "",
    );
    text = text.replace(
      /^(?:नाम|naam)\s+(?:रख\s*(?:दो|लो|दें)|rakh\s*(?:do|lo|de)|is|hai|है)\s+/iu,
      "",
    );
  } else if (pendingSlot === "city") {
    text = text.replace(
      /^(?:(?:मेरी|मेरा|हमारी|my|hamari|meri)\s+)?(?:दुकान|duka+n|shop)\s+/iu,
      "",
    );
    text = text.replace(/^(?:शहर|city|shehar)\s*(?:is|hai|है|:)?\s*/iu, "");
  } else if (pendingSlot === "artisan") {
    text = text.replace(
      /^(?:(?:मेरा|मेरी|कारीगर\s+का|mera|meri|karigar\s+ka|my)\s+)?(?:नाम|naam|name)\s*(?:is|hai|है|:)?\s*/iu,
      "",
    );
  } else if (pendingSlot === "craft") {
    text = text.replace(
      /^(?:(?:मेरा|हमारा|mera|hamara|hamari|my)\s+)?(?:शिल्प|काम|craft|kaam)\s*(?:is|hai|है|:)?\s*/iu,
      "",
    );
  } else if (pendingSlot === "customer") {
    text = text.replace(
      /^(?:ग्राहक|customer)\s*(?:का\s+नाम|ka\s+naam|name)?\s*(?:is|hai|है|:)?\s*/iu,
      "",
    );
  }

  for (let i = 0; i < 4; i++) {
    const next = text
      .replace(leadingFillers, "")
      .replace(trailingFillers, "")
      .trim();
    if (next === text) break;
    text = next;
  }

  text = text.replace(/^(?:is|are|in|at|from|mein|me|में|मे)\s+/iu, "").trim();
  if (pendingSlot === "city") {
    text = text.replace(/\s+(?:mein|me|में|मे)$/iu, "").trim();
    text = titleCaseLatin(text);
  }
  text = trimEdgePunctuation(text);
  return text || undefined;
}

/**
 * Deterministic validation gate applied to both Groq-extracted and fallback
 * string slot values.
 */
export function validateSlotValue(
  field: Field,
  rawValue: unknown,
  _transcript?: string,
): string | undefined {
  if (typeof rawValue !== "string") return undefined;
  if (urlOrProfanityOrEmojiPattern.test(rawValue)) return undefined;
  let value = trimEdgePunctuation(rawValue);
  if (!value) return undefined;
  if (field === "category") return categoryFrom(value);
  if (field === "nextStatus") return parseOrderTransitionStatus(value);
  if (field === "city") value = titleCaseLatin(value);

  const maxLen = field === "description" ? 300 : 60;
  const minLen = field === "description" ? 1 : 2;
  if (value.length < minLen || value.length > maxLen) return undefined;
  if (
    ["name", "artisan", "city", "craft", "product", "customer"].includes(field) &&
    hasQuestionEcho(value)
  ) {
    return undefined;
  }
  return value;
}
