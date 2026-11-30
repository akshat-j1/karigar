import 'order.dart';

/// Fixed allowlist of seller-side destinations reachable via Saathi voice or
/// touch shortcuts. Never accepts arbitrary route strings.
enum SellerDestination {
  home,
  orders,
  orderDetail,
  products,
  productEditor,
  stock,
  earnings,
  khata,
  verification,
  shopSettings,
  photoCoach,
  help,
  language,
  back,
  close,
}

/// Logical subsections within Seller Tools.
enum SellerToolsSection { inventory, earnings, khata }

/// Current seller screen context used for Saathi chips and contextual help.
enum SellerScreenContext { home, orders, products, shop, tools, admin }

/// Resolved allowlisted navigation target with optional deep-link context.
class SellerNavigationTarget {
  const SellerNavigationTarget({
    required this.destination,
    this.productQuery,
    this.orderRef,
    this.customerQuery,
    this.todayOnly = false,
    this.focusPrice = false,
  });

  final SellerDestination destination;
  final String? productQuery;
  final String? orderRef;
  final String? customerQuery;
  final bool todayOnly;
  final bool focusPrice;
}

/// One tappable context-aware Saathi chip shown on seller screens.
class SellerPromptChip {
  const SellerPromptChip({
    required this.labelEn,
    required this.labelHi,
    required this.labelMr,
    required this.commandEn,
    required this.commandHi,
    this.destination,
  });

  final String labelEn;
  final String labelHi;
  final String labelMr;
  final String commandEn;
  final String commandHi;
  final SellerDestination? destination;

  String label(String languageCode) => switch (languageCode) {
    'hi' => labelHi,
    'mr' => labelMr,
    _ => labelEn,
  };

  String command(String languageCode) =>
      languageCode == 'hi' ? commandHi : commandEn;
}

/// Registry mapping server/local intents strictly to [SellerDestination].
abstract final class SellerDestinationRegistry {
  static final Map<String, SellerDestination> _byName = SellerDestination.values
      .asNameMap();

  /// Returns the allowlisted enum value or `null` if unknown / disallowed.
  static SellerDestination? fromName(String? raw) {
    if (raw == null) return null;
    return _byName[raw.trim()];
  }

  /// Resolves Hindi/Hinglish/English navigation phrases offline.
  static SellerNavigationTarget? resolvePhrase(String input) {
    final raw = input
        .trim()
        .replaceFirst(
          RegExp(
            r'^(?:अरे|भैया|यार|arre|bhai|bhaiya|yaar|please)[\s,]+',
            caseSensitive: false,
          ),
          '',
        )
        .trim();
    final text = raw.toLowerCase().replaceFirst(
      RegExp(r'\s+(?:जी|ji)[.!?।]?$'),
      '',
    );
    if (text.isEmpty) return null;
    if (RegExp(r'admin|एडमिन|moderation\s*queue').hasMatch(text)) {
      return null;
    }
    if (RegExp(
      r'^(?:वापस|पीछे|peeche|piche|wapas|vaapas)(?:\s*(?:जाओ|चलो|jao|chalo))?[.!।]?$|\bgo\s*back\b|^back$',
    ).hasMatch(text)) {
      return const SellerNavigationTarget(destination: SellerDestination.back);
    }
    if (RegExp(
      r'^(?:बंद\s*करो|साथी\s*बंद\s*करो|band\s*karo|close(?:\s+(?:saathi|(?:this|the)\s+(?:screen|page)))?)[.!।]?$',
    ).hasMatch(text)) {
      return const SellerNavigationTarget(destination: SellerDestination.close);
    }
    if (RegExp(
      r'^(?:home|होम|डैशबोर्ड)(?:\s+(?:screen|page))?[.!।]?$|(?:होम|डैशबोर्ड)\s*(?:जाओ|खोलो|दिखाओ)|(?:home|dashboard)\s*(?:jao|kholo|dikhao)|(?:go|open|back\s+to)\s*(?:home|dashboard)',
    ).hasMatch(text)) {
      return const SellerNavigationTarget(destination: SellerDestination.home);
    }
    if (RegExp(
      r'(?:स्टॉक|इन्वेंटरी|inventory|stock)\s*(?:खोलो|दिखाओ|पेज|kholo|dikhao)|(?:open|show|go\s*to)\s*(?:stock|inventory)',
    ).hasMatch(text)) {
      return const SellerNavigationTarget(destination: SellerDestination.stock);
    }
    final khataCustomer =
        RegExp(
          r'^(.+?)\s+(?:का|ka)\s+(?:खाता|khata)\s*(?:खोलो|दिखाओ|kholo|dikhao)',
          caseSensitive: false,
        ).firstMatch(raw)?.group(1) ??
        RegExp(
          r"^(?:open|show)\s+(.+?)(?:'s)?\s+khata\b",
          caseSensitive: false,
        ).firstMatch(raw)?.group(1);
    if (khataCustomer != null && khataCustomer.trim().isNotEmpty) {
      return SellerNavigationTarget(
        destination: SellerDestination.khata,
        customerQuery: khataCustomer.trim(),
      );
    }
    if (RegExp(
      r'(?:खाता|बही\s*खाता|khata)\s*(?:खोलो|दिखाओ|kholo|dikhao)|(?:open|show)\s*khata\b',
    ).hasMatch(text)) {
      return const SellerNavigationTarget(destination: SellerDestination.khata);
    }
    if (RegExp(
      r'(?:कमाई|बिक्री|kamai|kamaai|earnings|sales)\s*(?:खोलो|पेज|kholo|dikhao)|(?:open|show)\s*(?:earnings|sales)\s*(?:page|screen)?',
    ).hasMatch(text)) {
      return const SellerNavigationTarget(
        destination: SellerDestination.earnings,
      );
    }
    if (RegExp(
      r'(?:सत्यापन|वेरिफिकेशन|satyapan|verification)\s*(?:खोलो|पेज|kholo|dikhao)|(?:open|go\s*to)\s*verification',
    ).hasMatch(text)) {
      return const SellerNavigationTarget(
        destination: SellerDestination.verification,
      );
    }
    if (RegExp(
      r'दुकान\s*(?:सेटिंग्स|संपादित|बदलो|पेज)|(?:shop|duka+n)\s*(?:ki\s+)?(?:settings|edit(?:\s*karo)?)|edit\s*shop(?!\s*name)|open\s*shop\s*settings',
    ).hasMatch(text)) {
      return const SellerNavigationTarget(
        destination: SellerDestination.shopSettings,
      );
    }
    if (RegExp(
      r'फोटो\s*(?:कोच|लो|खींचो|खोलो)|photo\s*(?:coach|studio|kholo|dikhao)|photos?\s*kholo|open\s*camera|take\s*(?:a\s*)?product\s*photo',
    ).hasMatch(text)) {
      return const SellerNavigationTarget(
        destination: SellerDestination.photoCoach,
      );
    }
    if (RegExp(
      r'भाषा\s*(?:बदलो|चुनो|खोलो)|(?:bhasha|language)\s*(?:badlo|kholo)|(?:change|switch|open)\s*language(?:\s*settings)?',
    ).hasMatch(text)) {
      return const SellerNavigationTarget(
        destination: SellerDestination.language,
      );
    }
    if (RegExp(r'(?:मदद|help)\s*(?:खोलो|पेज|kholo)|open\s*help')
        .hasMatch(text)) {
      return const SellerNavigationTarget(destination: SellerDestination.help);
    }
    if (RegExp(
      r"आज\s*के\s*ऑर्डर\s*(?:दिखाओ|खोलो)|aaj\s+ke\s+orders?\s+(?:dikhao|kholo)|(?:open|show)\s*today(?:'s)?\s*orders",
    ).hasMatch(text)) {
      return const SellerNavigationTarget(
        destination: SellerDestination.orders,
        todayOnly: true,
      );
    }
    final orderDetail = RegExp(
      r'(?:ऑर्डर|आर्डर|\border\b)\s*(?:नंबर|number|no\.?)?\s*#?\s*([a-z0-9-]+)\s*(?:खोलो|दिखाओ|डिटेल|details?|kholo|dikhao)|(?:open|show)\s*\border\b\s*#?\s*([a-z0-9-]+)',
    ).firstMatch(text);
    if (orderDetail != null) {
      final ref = orderDetail.group(1) ?? orderDetail.group(2);
      if (ref != null && ref != 'today') {
        return SellerNavigationTarget(
          destination: SellerDestination.orderDetail,
          orderRef: ref,
        );
      }
    }
    if (RegExp(
      r'^(?:open|show)\s+(?:the\s+)?(?:products?\s+list|list\s+of\s+products)[.!?]?$',
    ).hasMatch(text)) {
      return const SellerNavigationTarget(
        destination: SellerDestination.products,
      );
    }
    final productReference =
        RegExp(
          r'^((?:pehla|first|पहला|doosra|dusra|second|दूसरा|teesra|third|तीसरा)\s+(?:product|item|उत्पाद|प्रोडक्ट))(?:\s+(?:kholo|dikhao|खोलो|दिखाओ))?[.!?।]?$',
        ).firstMatch(text)?.group(1) ??
        RegExp(
          r'^(?:(?:wo|woh|वो|वह)\s+)?(.+?)\s+(?:wala|wali|वाला|वाली)\s+(?:kholo|खोलो)[.!?।]?$',
        ).firstMatch(text)?.group(1);
    if (productReference != null) {
      return SellerNavigationTarget(
        destination: SellerDestination.productEditor,
        productQuery: productReference,
      );
    }
    if (RegExp(
      r'(?:प्रोडक्ट|उत्पाद|product)\s*(?:जोड़ने\s*वाला\s*)?(?:पेज|एडिटर|page|editor)\s*(?:खोलो|बनाओ|kholo)|(?:उत्पाद|प्रोडक्ट)\s*(?:संपादित|एडिट)\s*करो|(?:open|add)\s*product\s*(?:editor|page)|edit\s*product\b',
    ).hasMatch(text)) {
      final product = RegExp(
        r'(?:edit\s*product|उत्पाद\s*संपादित\s*करो)\s+(.+)',
        caseSensitive: false,
      ).firstMatch(raw)?.group(1)?.trim();
      return SellerNavigationTarget(
        destination: SellerDestination.productEditor,
        productQuery: product,
      );
    }
    if (!RegExp(r'\d').hasMatch(text)) {
      final priceTarget =
          RegExp(
            r'^(?:इस\s+)?(.+?)\s+(?:की|का|के|ki|ka)?\s*(?:कीमत|भाव|दाम|price|keemat)\s*(?:बदलो|बदलना\s*है|एडिट|edit|change|badlo|badalna)',
          ).firstMatch(raw)?.group(1) ??
          RegExp(
            r'^(?:edit|change)\s+(?:the\s+)?price\s+(?:of|for)\s+(.+)',
            caseSensitive: false,
          ).firstMatch(raw)?.group(1);
      if (priceTarget != null && priceTarget.trim().isNotEmpty) {
        final cleaned = priceTarget
            .trim()
            .replaceFirst(
              RegExp(r'^(?:मेरे|मेरी|this|the)\s+', caseSensitive: false),
              '',
            )
            .replaceAll('कटोरे', 'कटोरा')
            .trim();
        return SellerNavigationTarget(
          destination: SellerDestination.productEditor,
          productQuery: cleaned.isEmpty ? priceTarget.trim() : cleaned,
          focusPrice: true,
        );
      }
    }
    if (RegExp(
      r'show products|open products|my products|products?\s*(?:dikhao|kholo)|उत्पाद दिखा',
    ).hasMatch(text)) {
      return const SellerNavigationTarget(
        destination: SellerDestination.products,
      );
    }
    if (RegExp(
      r'(?:show|open)\s*(?:all\s*)?orders|orders?\s*(?:dikhao|dikha\s*do|kholo)|ऑर्डर\s*(?:दिखाओ|खोलो)',
    ).hasMatch(text)) {
      return const SellerNavigationTarget(
        destination: SellerDestination.orders,
      );
    }
    return null;
  }

  /// Parses an order status transition phrase for local fallback & matching.
  static ({String orderRef, OrderStatus nextStatus})? resolveOrderTransition(
    String input,
  ) {
    final text = input.trim().toLowerCase();
    if (!RegExp(r'(?:ऑर्डर|आर्डर|\border\b)').hasMatch(text)) return null;
    OrderStatus? next;
    if (RegExp(r'भेज\s*दिया|भेज\s*दो|shipped|\bship\b|dispatch')
        .hasMatch(text)) {
      next = OrderStatus.shipped;
    } else if (RegExp(r'पैक\s*(?:करो|हो\s*गया|किया)|packed|\bpack\b')
        .hasMatch(text)) {
      next = OrderStatus.packed;
    } else if (RegExp(r'डिलीवर|पहुंच|delivered|\bdeliver\b').hasMatch(text)) {
      next = OrderStatus.delivered;
    } else if (RegExp(r'कन्फर्म|पक्का|confirm').hasMatch(text)) {
      next = OrderStatus.confirmed;
    } else if (RegExp(r'रद्द\s*कर|कैंसल|cancel').hasMatch(text)) {
      next = OrderStatus.cancelled;
    }
    if (next == null) return null;
    final ref = RegExp(
      r'(?:ऑर्डर|आर्डर|order)\s*(?:नंबर|number|no\.?)?\s*#?\s*([a-z0-9-]+)',
    ).firstMatch(text)?.group(1);
    if (ref == null || ref.isEmpty) return null;
    return (orderRef: ref, nextStatus: next);
  }

  /// Context-aware suggestion chips shown per seller screen.
  static List<SellerPromptChip> suggestionsFor(
    SellerScreenContext screen, {
    bool hasShop = true,
    bool hasProducts = true,
  }) => switch (screen) {
    SellerScreenContext.home => [
      const SellerPromptChip(
        labelEn: 'Today’s orders',
        labelHi: 'आज के ऑर्डर',
        labelMr: 'आजचे ऑर्डर',
        commandEn: 'How many orders today?',
        commandHi: 'आज कितने ऑर्डर आए?',
      ),
      const SellerPromptChip(
        labelEn: 'Low stock?',
        labelHi: 'स्टॉक कम है?',
        labelMr: 'साठा कमी आहे का?',
        commandEn: 'low stock items',
        commandHi: 'कम स्टॉक वाले उत्पाद दिखाओ',
      ),
      if (!hasShop)
        const SellerPromptChip(
          labelEn: 'Create shop by voice',
          labelHi: 'बोलकर दुकान बनाएँ',
          labelMr: 'बोलून दुकान तयार करा',
          commandEn: 'create a new shop',
          commandHi: 'नई दुकान खोलनी है',
        )
      else
        const SellerPromptChip(
          labelEn: 'Add product',
          labelHi: 'नया उत्पाद जोड़ें',
          labelMr: 'नवीन उत्पादन जोडा',
          commandEn: 'add a new product',
          commandHi: 'नया उत्पाद जोड़ो',
        ),
      const SellerPromptChip(
        labelEn: 'Open khata',
        labelHi: 'खाता खोलो',
        labelMr: 'खाते उघडा',
        commandEn: 'open khata',
        commandHi: 'खाता खोलो',
        destination: SellerDestination.khata,
      ),
      const SellerPromptChip(
        labelEn: 'Help',
        labelHi: 'मदद',
        labelMr: 'मदत',
        commandEn: 'help',
        commandHi: 'मदद',
        destination: SellerDestination.help,
      ),
    ],
    SellerScreenContext.orders => [
      const SellerPromptChip(
        labelEn: 'Today’s orders',
        labelHi: 'आज के ऑर्डर दिखाओ',
        labelMr: 'आजचे ऑर्डर दाखवा',
        commandEn: "show today's orders",
        commandHi: 'आज के ऑर्डर दिखाओ',
        destination: SellerDestination.orders,
      ),
      const SellerPromptChip(
        labelEn: 'All orders',
        labelHi: 'सभी ऑर्डर दिखाओ',
        labelMr: 'सर्व ऑर्डर दाखवा',
        commandEn: 'show all orders',
        commandHi: 'ऑर्डर दिखाओ',
        destination: SellerDestination.orders,
      ),
      const SellerPromptChip(
        labelEn: 'Open earnings',
        labelHi: 'कमाई खोलो',
        labelMr: 'कमाई उघडा',
        commandEn: 'open earnings page',
        commandHi: 'कमाई खोलो',
        destination: SellerDestination.earnings,
      ),
      const SellerPromptChip(
        labelEn: 'Go back',
        labelHi: 'वापस जाओ',
        labelMr: 'मागे जा',
        commandEn: 'go back',
        commandHi: 'वापस जाओ',
        destination: SellerDestination.back,
      ),
    ],
    SellerScreenContext.products => [
      const SellerPromptChip(
        labelEn: 'Open product editor',
        labelHi: 'उत्पाद जोड़ें',
        labelMr: 'उत्पादन जोडा',
        commandEn: 'open product editor',
        commandHi: 'प्रोडक्ट जोड़ने वाला पेज खोलो',
        destination: SellerDestination.productEditor,
      ),
      if (hasProducts)
        const SellerPromptChip(
          labelEn: 'Photo coach',
          labelHi: 'फोटो कोच',
          labelMr: 'फोटो मार्गदर्शक',
          commandEn: 'open photo coach',
          commandHi: 'फोटो कोच खोलो',
          destination: SellerDestination.photoCoach,
        ),
      const SellerPromptChip(
        labelEn: 'Open stock',
        labelHi: 'स्टॉक खोलो',
        labelMr: 'साठा उघडा',
        commandEn: 'open stock',
        commandHi: 'स्टॉक खोलो',
        destination: SellerDestination.stock,
      ),
      const SellerPromptChip(
        labelEn: 'Go back',
        labelHi: 'वापस जाओ',
        labelMr: 'मागे जा',
        commandEn: 'go back',
        commandHi: 'वापस जाओ',
        destination: SellerDestination.back,
      ),
    ],
    SellerScreenContext.shop => [
      const SellerPromptChip(
        labelEn: 'Shop settings',
        labelHi: 'दुकान सेटिंग्स',
        labelMr: 'दुकान सेटिंग्ज',
        commandEn: 'open shop settings',
        commandHi: 'दुकान सेटिंग्स खोलो',
        destination: SellerDestination.shopSettings,
      ),
      const SellerPromptChip(
        labelEn: 'Verification',
        labelHi: 'सत्यापन स्थिति',
        labelMr: 'पडताळणी स्थिती',
        commandEn: 'is my shop approved',
        commandHi: 'सत्यापन स्थिति',
      ),
      const SellerPromptChip(
        labelEn: 'Change language',
        labelHi: 'भाषा बदलो',
        labelMr: 'भाषा बदला',
        commandEn: 'change language',
        commandHi: 'भाषा बदलो',
        destination: SellerDestination.language,
      ),
      const SellerPromptChip(
        labelEn: 'Go home',
        labelHi: 'होम जाओ',
        labelMr: 'होमवर जा',
        commandEn: 'go home',
        commandHi: 'होम जाओ',
        destination: SellerDestination.home,
      ),
    ],
    SellerScreenContext.tools => [
      const SellerPromptChip(
        labelEn: 'Low stock?',
        labelHi: 'स्टॉक कम है?',
        labelMr: 'साठा कमी आहे का?',
        commandEn: 'low stock items',
        commandHi: 'कम स्टॉक वाले उत्पाद दिखाओ',
      ),
      const SellerPromptChip(
        labelEn: 'Received & owed',
        labelHi: 'मिला व बकाया पैसा',
        labelMr: 'मिळालेले आणि थकबाकी',
        commandEn: 'Show my received and outstanding money',
        commandHi: 'कितना पैसा मिला और कितना बकाया है?',
      ),
      const SellerPromptChip(
        labelEn: 'This month sales',
        labelHi: 'इस महीने की बिक्री',
        labelMr: 'या महिन्याची विक्री',
        commandEn: 'What sales did I make this month?',
        commandHi: 'इस महीने कितनी बिक्री हुई?',
      ),
      const SellerPromptChip(
        labelEn: 'Go back',
        labelHi: 'वापस जाओ',
        labelMr: 'मागे जा',
        commandEn: 'go back',
        commandHi: 'वापस जाओ',
        destination: SellerDestination.back,
      ),
    ],
    SellerScreenContext.admin => [
      const SellerPromptChip(
        labelEn: 'Help',
        labelHi: 'मदद',
        labelMr: 'मदत',
        commandEn: 'help',
        commandHi: 'मदद',
        destination: SellerDestination.help,
      ),
      const SellerPromptChip(
        labelEn: 'Go back',
        labelHi: 'वापस जाओ',
        labelMr: 'मागे जा',
        commandEn: 'go back',
        commandHi: 'वापस जाओ',
        destination: SellerDestination.back,
      ),
    ],
  };
}
