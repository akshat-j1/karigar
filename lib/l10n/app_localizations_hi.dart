// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String voiceMonthlyOrders(int count) {
    return 'इस महीने आपको $count डेमो ऑर्डर मिले।';
  }

  @override
  String get voicePeriodUnavailable =>
      'मैं मौजूदा बिक्री और ऑर्डर दिखा सकता हूँ। आज या इस महीने के बारे में पूछें।';

  @override
  String get voiceActionRefused =>
      'साथी दुकान नहीं हटा सकता, पैसे नहीं भेज सकता, विक्रेता को मंज़ूरी नहीं दे सकता या प्रतिबंधित सामान प्रकाशित नहीं कर सकता।';

  @override
  String get voiceVerifyInStudio =>
      'जानकारी जाँचकर भेजने के लिए स्टूडियो प्रोफ़ाइल में विक्रेता सत्यापन खोलें।';

  @override
  String get voiceTopicSwitch =>
      'एक ड्राफ़्ट खुला है। नया अनुरोध शुरू करने से पहले उसे हटाने के लिए “रहने दो” कहें।';

  @override
  String get voiceDailyQuota =>
      'आज की आवाज़ सीमा पूरी हो गई है। स्टूडियो के बटन इस्तेमाल करें या कल फिर कोशिश करें।';

  @override
  String voiceMoneySummary(String received, String outstanding) {
    return 'इस महीने मिले: $received। बकाया: $outstanding।';
  }

  @override
  String get voiceNoLowStock => 'किसी उत्पाद का स्टॉक कम नहीं है।';

  @override
  String get voiceNoTopProducts => 'इस महीने कोई उत्पाद नहीं बिका।';

  @override
  String get sellerVerification => 'विक्रेता सत्यापन';

  @override
  String get sellerCity => 'शहर';

  @override
  String get simulatedVerification =>
      'डेमो सत्यापन। केवल दुकान की जानकारी भरें।';

  @override
  String get sampleIdPlaceholder =>
      'नमूना पहचान फ़ोटो का वैकल्पिक स्थान। इस फ़ॉर्म में पहचान पत्र न दें।';

  @override
  String get submitVerification => 'समीक्षा के लिए भेजें';

  @override
  String get productPhoto => 'उत्पाद की फ़ोटो';

  @override
  String get takePhoto => 'फ़ोटो लें';

  @override
  String get choosePhoto => 'गैलरी से चुनें';

  @override
  String get uploadPhoto => 'उत्पाद की फ़ोटो अपलोड करें';

  @override
  String get photoUnavailable =>
      'फ़ोटो तैयार नहीं हो सकी। गैलरी से दूसरी फ़ोटो चुनें।';

  @override
  String get photoTooDark => 'थोड़ी और रोशनी चाहिए।';

  @override
  String get photoTooBright => 'सीधी रोशनी से थोड़ा हटें।';

  @override
  String get photoBlurry => 'फ़ोन स्थिर रखें और उत्पाद पर फ़ोकस करें।';

  @override
  String get photoTooSmall => 'बड़ी फ़ोटो चुनें।';

  @override
  String get photoFlat => 'ज़्यादा कंट्रास्ट वाली पृष्ठभूमि चुनें।';

  @override
  String get photoReady => 'फ़ोटो अपलोड के लिए तैयार है।';

  @override
  String get adminReviews => 'एडमिन समीक्षा';

  @override
  String get reviewSellers => 'विक्रेता सूची';

  @override
  String get reviewProducts => 'उत्पाद सूची';

  @override
  String get reviewApprove => 'स्वीकृत करें';

  @override
  String get reviewReject => 'अस्वीकार करें';

  @override
  String get reviewReason => 'समीक्षा का कारण';

  @override
  String get reviewEmpty => 'कोई समीक्षा बाकी नहीं है।';

  @override
  String get reviewError =>
      'समीक्षा लोड या सहेजी नहीं जा सकी। रीफ़्रेश करके फिर कोशिश करें।';

  @override
  String get sellerOrderDetails => 'ऑर्डर का विवरण';

  @override
  String get orderConfirmed => 'पुष्टि हुई';

  @override
  String get orderPacked => 'पैक हुआ';

  @override
  String get orderShipped => 'भेजा गया';

  @override
  String get orderDelivered => 'पहुंचाया गया';

  @override
  String get orderCancelled => 'रद्द';

  @override
  String get inventoryTitle => 'स्टॉक';

  @override
  String get editStock => 'स्टॉक बदलें';

  @override
  String get earningsTitle => 'डेमो कमाई';

  @override
  String get todayLabel => 'आज';

  @override
  String get sevenDaysLabel => 'पिछले 7 दिन';

  @override
  String get thirtyDaysLabel => 'पिछले 30 दिन';

  @override
  String get khataTitle => 'डेमो खाता';

  @override
  String get khataCustomer => 'ग्राहक का नाम';

  @override
  String get khataAmount => 'राशि (₹)';

  @override
  String get khataNote => 'नोट';

  @override
  String get khataOwed => 'बकाया';

  @override
  String get khataPaid => 'भुगतान दर्ज';

  @override
  String get khataAdd => 'एंट्री जोड़ें';

  @override
  String get khataMarkPaid => 'भुगतान दर्ज करें';

  @override
  String get khataEmpty => 'अभी तक खाते में कोई एंट्री नहीं है।';

  @override
  String get khataDisclaimer =>
      'नमूना नाम इस्तेमाल करें। पैसे का लेन-देन नहीं होगा।';

  @override
  String get toolsError => 'अनुरोध पूरा नहीं हुआ। फिर कोशिश करें।';

  @override
  String get openSellerTools => 'विक्रेता टूल';

  @override
  String get voiceCustomer => 'ग्राहक का नाम';

  @override
  String get voiceProduct => 'उत्पाद का नाम';

  @override
  String get voiceAmount => 'राशि';

  @override
  String get voiceBusinessSaved => 'सहेजा गया।';

  @override
  String get voiceToolNotFound =>
      'उत्पाद या खाते की एंट्री देखने के लिए विक्रेता टूल खोलें।';

  @override
  String get voiceProviderNotice =>
      'उपलब्ध होने पर बोली को लिखने वाली सेवा का उपयोग होगा। आप हमेशा लिख सकते हैं।';

  @override
  String get voiceName => 'नाम';

  @override
  String get voiceDescription => 'संक्षिप्त विवरण';

  @override
  String get voiceTranscript => 'लिखी हुई बात';

  @override
  String get voiceReview => 'बोली गई कार्रवाई की समीक्षा';

  @override
  String get voiceSpeakCorrection => 'सुधार बोलें';

  @override
  String get voiceConfirm => 'पुष्टि करके सहेजें';

  @override
  String get voiceReviewChanges => 'बदलावों की समीक्षा करें';

  @override
  String get voiceSimpleMode => 'सरल मोड';

  @override
  String get voiceTryTyped =>
      'बोलकर कार्रवाई सहेजी नहीं जा सकी। दुकान या उत्पाद का फ़ॉर्म भरें।';

  @override
  String get voiceSavedForReview => 'समीक्षा के लिए सहेजा गया।';

  @override
  String get voiceCreateShopFirst => 'उत्पाद जोड़ने से पहले दुकान बनाएँ।';

  @override
  String get voiceSpokenReplies => 'जवाब बोलकर सुनाएँ';

  @override
  String get voiceTapToHear => 'सुनने के लिए टैप करें';

  @override
  String get voicePlaybackUnavailable =>
      'ऑडियो उपलब्ध नहीं है। जवाब ऊपर पढ़ सकते हैं।';

  @override
  String get voiceHandsFree => 'बिना बटन दबाए सुनें';

  @override
  String voiceClarify(String field) {
    return 'कृपया यह बताएँ: $field';
  }

  @override
  String voiceEarnings(String amount) {
    return 'आज की डेमो बिक्री $amount है।';
  }

  @override
  String voiceMonthlySales(String amount) {
    return 'इस महीने की डेमो बिक्री $amount है।';
  }

  @override
  String get voiceDraftCancelled => 'ड्राफ़्ट रद्द कर दिया गया।';

  @override
  String get refreshButton => 'रीफ़्रेश करें';

  @override
  String get refreshError => 'साझा डेटा रीफ़्रेश नहीं हो सका। फिर कोशिश करें।';

  @override
  String get buyerOrdersEmpty => 'आपके डेमो ऑर्डर यहाँ दिखेंगे।';

  @override
  String get sharedCheckoutError =>
      'ऑर्डर की पुष्टि नहीं हो सकी। फिर कोशिश करने से पहले प्रोफ़ाइल रीफ़्रेश करके अपने ऑर्डर देखें।';

  @override
  String get savedUpdateError =>
      'पसंदीदा सूची अपडेट नहीं हो सकी। फिर कोशिश करें।';

  @override
  String get createShop => 'दुकान बनाएँ';

  @override
  String get createProduct => 'उत्पाद जोड़ें';

  @override
  String get shopNameField => 'दुकान का नाम';

  @override
  String get artisanNameField => 'कारीगर का नाम';

  @override
  String get productTitleEnField => 'उत्पाद का अंग्रेज़ी नाम';

  @override
  String get productTitleHiField => 'उत्पाद का हिंदी नाम';

  @override
  String get categoryField => 'श्रेणी';

  @override
  String get priceField => 'कीमत (₹)';

  @override
  String get stockField => 'स्टॉक की संख्या';

  @override
  String get saveButton => 'सहेजें';

  @override
  String get fieldRequired => 'जानकारी भरें';

  @override
  String get invalidNumber => 'मान्य पूर्ण संख्या भरें';

  @override
  String get sellerSaveError => 'सहेजा नहीं जा सका। फिर कोशिश करें।';

  @override
  String get statusDraft => 'मसौदा';

  @override
  String get statusPending => 'समीक्षा बाकी';

  @override
  String get statusApproved => 'स्वीकृत';

  @override
  String get statusRejected => 'अस्वीकृत';

  @override
  String get statusRemoved => 'हटाया गया';

  @override
  String get statusSuspended => 'निलंबित';

  @override
  String get emailField => 'ईमेल';

  @override
  String get passwordField => 'पासवर्ड';

  @override
  String get invalidEmail => 'मान्य ईमेल पता भरें';

  @override
  String get authError =>
      'अनुरोध पूरा नहीं हुआ। जानकारी जाँचकर फिर कोशिश करें।';

  @override
  String get confirmEmail =>
      'ईमेल में अपना खाता सत्यापित करें, फिर साइन इन करें।';

  @override
  String get signIn => 'साइन इन करें';

  @override
  String get signUp => 'खाता बनाएँ';

  @override
  String get signOut => 'साइन आउट करें';

  @override
  String get continueInDemo => 'डेमो मोड में जारी रखें';

  @override
  String get demoResetTitle => 'रिकॉर्डिंग डेमो रीसेट करें';

  @override
  String get demoResetDescription =>
      'मीरा के रूप में फिर से शुरू करें। इस रिकॉर्डिंग के दौरान बनाई गई दुकानें, लिस्टिंग, कार्ट और ऑर्डर हट जाएँगे।';

  @override
  String get demoJaipur => 'जयपुर';

  @override
  String get useAccount => 'Karigar खाते का उपयोग करें';

  @override
  String get appTitle => 'Karigar';

  @override
  String get welcomeHeadline => 'हाथों से बना।\nदिल से चुना।';

  @override
  String get welcomeSubtitle =>
      'कारीगरों से जुड़ें या अपनी कला की दुकान शुरू करें।';

  @override
  String get exploreButton => 'मैं खरीदारी करना चाहता हूँ';

  @override
  String get sellButton => 'मैं बेचना चाहता हूँ';

  @override
  String get localDemoLabel => 'डेमो डेटा';

  @override
  String get languageLabel => 'भाषा';

  @override
  String get englishLabel => 'English';

  @override
  String get hindiLabel => 'हिन्दी';

  @override
  String get buyerTagline => 'हस्तकला का बाज़ार';

  @override
  String get navDiscover => 'खोजें';

  @override
  String get navSaved => 'पसंद';

  @override
  String get navProfile => 'प्रोफ़ाइल';

  @override
  String get demoShopperTitle => 'डेमो खरीदार';

  @override
  String get demoShopperSubtitle =>
      'बाज़ार देखें या नमूना दुकान का स्टूडियो खोलें।';

  @override
  String get openSellerStudio => 'विक्रेता स्टूडियो खोलें';

  @override
  String get savedEmptyState => 'पसंद की चीज़ें यहाँ सहेजें।';

  @override
  String get searchEmptyState => 'कोई उत्पाद नहीं मिला। कुछ और खोजें।';

  @override
  String get searchHint => 'हाथ से बनी चीज़ें खोजें';

  @override
  String get clearSearchTooltip => 'खोज हटाएँ';

  @override
  String get voiceSearchTooltip => 'बोलकर खोजें';

  @override
  String get voiceSearchPromptHint => 'जैसे “दीये दिखाओ”';

  @override
  String get allCraftsFilter => 'सभी';

  @override
  String get categoryPottery => 'मिट्टी के बर्तन';

  @override
  String get categoryTextiles => 'कपड़े';

  @override
  String get categoryDecor => 'घर की सजावट';

  @override
  String get heroBannerTitle => 'कारीगर के हाथों से\nआपके घर तक।';

  @override
  String get exploreMarketHeading => 'बाज़ार देखें';

  @override
  String get removeFromSavedTooltip => 'पसंद से हटाएँ';

  @override
  String get saveTooltip => 'पसंद करें';

  @override
  String get sampleListingNote => 'बाज़ार डेमो के लिए नमूना उत्पाद।';

  @override
  String get demoCheckoutButton => 'डेमो चेकआउट';

  @override
  String get confirmDemoOrderTitle => 'डेमो ऑर्डर की पुष्टि करें';

  @override
  String confirmDemoOrderBody(String title, String price) {
    return '$title · $price\nकोई भुगतान नहीं लिया जाएगा।';
  }

  @override
  String get cancelButton => 'रद्द करें';

  @override
  String get placeOrderButton => 'ऑर्डर दें';

  @override
  String get demoOrderPlaced => 'डेमो ऑर्डर मिल गया';

  @override
  String get orderSaveError => 'ऑर्डर सहेजा नहीं गया। फिर कोशिश करें।';

  @override
  String get sellerStudioSubtitle => 'विक्रेता स्टूडियो';

  @override
  String get askStudioTooltip => 'स्टूडियो से पूछें';

  @override
  String get sellerVoicePromptHint => 'जैसे “आज कितने ऑर्डर आए?”';

  @override
  String get navHome => 'होम';

  @override
  String get navOrders => 'ऑर्डर';

  @override
  String get navShop => 'दुकान';

  @override
  String get sellerGreeting => 'नमस्ते, लक्ष्मी जी।';

  @override
  String get sampleShopLabel => 'नमूना दुकान';

  @override
  String get askYourStudioHeading => 'अपने स्टूडियो से पूछें';

  @override
  String get ordersTodayLabel => 'आज के ऑर्डर';

  @override
  String get demoSalesTodayLabel => 'आज की डेमो बिक्री';

  @override
  String get myProductsHeading => 'मेरे उत्पाद';

  @override
  String get demoOrdersHeading => 'डेमो ऑर्डर';

  @override
  String get sellerOrdersEmpty => 'इस दुकान का डेमो ऑर्डर खरीदारी मोड से दें।';

  @override
  String get samplePotteryDescription =>
      'स्थानीय डेमो में मिट्टी के बर्तनों की नमूना दुकान।';

  @override
  String get openMarketplaceButton => 'बाज़ार खोलें';

  @override
  String get studioAssistantTitle => 'स्टूडियो सहायक';

  @override
  String get doneButton => 'ठीक है';

  @override
  String get speakOrTypeTitle => 'बोलें या लिखें';

  @override
  String get deviceSpeechNotice =>
      'आपके फ़ोन की वॉइस सेवा माइक्रोफ़ोन की आवाज़ को पहचानती है।';

  @override
  String get stopListeningButton => 'सुनना बंद करें';

  @override
  String get useMicrophoneButton => 'माइक';

  @override
  String get dictateKeyboardButton => 'Wispr Flow से बोलकर लिखें';

  @override
  String get dictateInputHint =>
      'Wispr Flow से बोलें या हिंदी, हिंग्लिश या अंग्रेज़ी लिखें';

  @override
  String get autoSendOnPauseLabel => 'रुकने पर अपने-आप भेजें';

  @override
  String get speechUnavailableError =>
      'आवाज़ उपलब्ध नहीं है। माइक्रोफ़ोन की अनुमति और भाषा जाँचें या नीचे लिखें।';

  @override
  String get continueButton => 'आगे बढ़ें';

  @override
  String sellerTodayOrdersReply(int count) {
    return 'आज आपको $count डेमो ऑर्डर मिले।';
  }

  @override
  String get sellerUnknownIntentReply =>
      'आज के ऑर्डर की संख्या पूछें या “ऑर्डर दिखाओ” कहें।';

  @override
  String get cartTooltip => 'कार्ट';

  @override
  String get cartTitle => 'आपका कार्ट';

  @override
  String cartItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम',
      one: '1 आइटम',
    );
    return '$_temp0';
  }

  @override
  String get addToCartButton => 'कार्ट में जोड़ें';

  @override
  String get addedToCart => 'कार्ट में जोड़ा गया।';

  @override
  String get viewCartButton => 'कार्ट देखें';

  @override
  String inCartCount(int count) {
    return 'कार्ट में $count';
  }

  @override
  String get outOfStockLabel => 'स्टॉक समाप्त';

  @override
  String get cartStockLimitReached =>
      'उपलब्ध स्टॉक के अनुसार अधिकतम मात्रा पहले से कार्ट में है।';

  @override
  String get emptyCartMessage =>
      'आपका कार्ट खाली है। वस्तुएँ जोड़ने के लिए हस्तशिल्प देखें।';

  @override
  String get browseMarketButton => 'बाज़ार देखें';

  @override
  String get clearCartButton => 'कार्ट खाली करें';

  @override
  String get decreaseQuantityTooltip => 'मात्रा घटाएँ';

  @override
  String get increaseQuantityTooltip => 'मात्रा बढ़ाएँ';

  @override
  String get removeFromCartTooltip => 'हटाएँ';

  @override
  String get shopSubtotalLabel => 'दुकान उप-योग';

  @override
  String get subtotalLabel => 'कुल राशि';

  @override
  String separateShopOrdersNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count अलग ऑर्डर',
      one: '1 ऑर्डर',
    );
    return 'दुकान के अनुसार ऑर्डर ($_temp0)';
  }

  @override
  String get demoCheckoutNotice =>
      'डेमो चेकआउट — कोई वास्तविक भुगतान नहीं लिया जाएगा';

  @override
  String get checkoutAllShopsButton => 'डेमो ऑर्डर दें';

  @override
  String get retryRemainingShopsButton => 'शेष दुकानों के लिए पुनः प्रयास करें';

  @override
  String get checkoutCompleteTitle => 'ऑर्डर हो गए';

  @override
  String get checkoutPartialTitle => 'कुछ दुकानों के ऑर्डर पूरे नहीं हो सके';

  @override
  String get checkoutPartialHint =>
      'पूर्ण हो चुके दुकान ऑर्डर आपके कार्ट से हटा दिए गए हैं और पुनः प्रयास करने पर दोबारा नहीं लिए जाएंगे।';

  @override
  String checkoutShopFailed(String shop) {
    return '$shop का ऑर्डर पूरा नहीं हो सका। स्टॉक जाँचें या पुनः प्रयास करें।';
  }

  @override
  String get orderReceiptTitle => 'ऑर्डर रसीद';

  @override
  String get orderReferenceLabel => 'ऑर्डर संदर्भ';

  @override
  String get orderStatusLabel => 'स्थिति';

  @override
  String get orderPaymentLabel => 'भुगतान';

  @override
  String get demoPaymentSimulated => 'डेमो भुगतान — कोई पैसे नहीं लिए गए';

  @override
  String get buyerOrdersHeading => 'ऑर्डर इतिहास';

  @override
  String get continueShoppingButton => 'खरीदारी जारी रखें';

  @override
  String get previousPhotoTooltip => 'पिछली तस्वीर';

  @override
  String get nextPhotoTooltip => 'अगली तस्वीर';

  @override
  String inStockCount(int count) {
    return 'स्टॉक में उपलब्ध ($count)';
  }

  @override
  String lowStockCount(int count) {
    return 'केवल $count शेष';
  }

  @override
  String get craftStoryHeading => 'शिल्प की कहानी';

  @override
  String artisanByLabel(String name) {
    return 'कारीगर: $name';
  }

  @override
  String get visitShopButton => 'दुकान देखें';

  @override
  String get shopNotAvailable =>
      'यह दुकान अभी सार्वजनिक रूप से उपलब्ध नहीं है।';

  @override
  String get loadingShopLabel => 'दुकान लोड हो रही है...';

  @override
  String get shopProductsHeading => 'उपलब्ध शिल्प';

  @override
  String get shopProductsEmpty =>
      'इस स्टूडियो में अभी स्टॉक में कोई स्वीकृत उत्पाद नहीं है।';

  @override
  String get artisanStudiosHeading => 'कारीगर स्टूडियो';

  @override
  String get clearFiltersButton => 'फ़िल्टर हटाएँ';

  @override
  String get retryButton => 'पुनः प्रयास करें';

  @override
  String get followShopButton => 'फ़ॉलो करें';

  @override
  String get followingShopButton => 'फ़ॉलो कर रहे हैं';

  @override
  String followersCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ॉलोअर्स',
      one: '1 फ़ॉलोअर',
    );
    return '$_temp0';
  }

  @override
  String get artisanStoriesHeading => 'कारीगरों की कहानियाँ';

  @override
  String get followingFilterLabel => 'फ़ॉलो किए गए';

  @override
  String get shopStoriesHeading => 'स्टूडियो कहानियाँ';

  @override
  String get shopStoriesEmpty => 'अभी कोई स्टूडियो कहानी साझा नहीं की गई है।';

  @override
  String get followingEmptyState =>
      'उनकी कहानियाँ और शिल्प देखने के लिए कारीगर दुकानों को फ़ॉलो करें।';

  @override
  String get viewLinkedCraftButton => 'शिल्प देखें';

  @override
  String get signInToFollowMessage =>
      'कारीगरों को फ़ॉलो करने के लिए कृपया साइन इन करें।';

  @override
  String followedShopFeedback(String shop) {
    return '$shop को फ़ॉलो किया गया।';
  }

  @override
  String unfollowedShopFeedback(String shop) {
    return '$shop को अनफ़ॉलो किया गया।';
  }

  @override
  String cartButtonSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'कार्ट खोलें, $count आइटम',
      one: 'कार्ट खोलें, 1 आइटम',
      zero: 'कार्ट खोलें',
    );
    return '$_temp0';
  }

  @override
  String productPhotoSemantics(String title, int current, int total) {
    return '$title, तस्वीर $current / $total';
  }

  @override
  String visitShopSemantics(String shop) {
    return '$shop की दुकान खोलें';
  }

  @override
  String get itemUnavailableError =>
      'यह शिल्प अभी उपलब्ध नहीं है या स्टॉक समाप्त हो गया है।';

  @override
  String get signInRequiredError => 'आगे बढ़ने के लिए कृपया साइन इन करें।';

  @override
  String get voiceUnsupportedLanguageNotice =>
      'इस भाषा के लिए माइक्रोफ़ोन वॉइस इनपुट अभी उपलब्ध नहीं है। आप नीचे टाइप कर सकते हैं।';

  @override
  String get editProductTitle => 'उत्पाद संपादित करें';

  @override
  String get deleteDraftButton => 'ड्राफ़्ट हटाएँ';

  @override
  String get deleteDraftConfirmTitle => 'अप्रकाशित उत्पाद हटाएँ?';

  @override
  String get deleteDraftConfirmBody =>
      'यह ड्राफ़्ट सूची से हट जाएगा। स्वीकृत या ऑर्डर किए गए उत्पाद हटाए नहीं जा सकते।';

  @override
  String get editShopTitle => 'दुकान सेटिंग्स';

  @override
  String get shopDescriptionEnField => 'दुकान विवरण (अंग्रेज़ी)';

  @override
  String get shopDescriptionHiField => 'दुकान विवरण (हिंदी)';

  @override
  String get shopStateField => 'राज्य';

  @override
  String get verificationLockedNote =>
      'सत्यापन लंबित या स्वीकृत होने पर दुकान का नाम, कारीगर का नाम और शहर बदले नहीं जा सकते।';

  @override
  String get verificationNotSubmittedDetail =>
      'समीक्षा के लिए अपनी दुकान का शहर और शिल्प श्रेणी भेजें।';

  @override
  String get verificationPendingDetail =>
      'आपका सत्यापन एडमिन समीक्षा की प्रतीक्षा में है। दुकान और उत्पाद दोनों की स्वीकृति के बाद ही सामान दिखता है।';

  @override
  String get verificationApprovedDetail =>
      'आपकी दुकान सत्यापित है। स्टॉक वाले स्वीकृत उत्पाद खरीदारों को दिखते हैं।';

  @override
  String get verificationRejectedDetail =>
      'सत्यापन में सुधार आवश्यक है। नीचे दिया कारण देखकर विवरण फिर भेजें।';

  @override
  String get verificationSuspendedDetail =>
      'आपकी दुकान अभी सार्वजनिक सूची से रोकी गई है।';

  @override
  String khataReceivedTotal(String amount) {
    return 'मिला: $amount';
  }

  @override
  String khataOutstandingTotal(String amount) {
    return 'बकाया: $amount';
  }

  @override
  String khataCustomerFilter(String name) {
    return '$name के लिए प्रविष्टियाँ';
  }

  @override
  String get todayOrdersFilterActive => 'आज के ऑर्डर दिख रहे हैं';

  @override
  String get showAllOrdersButton => 'सभी ऑर्डर दिखाएँ';

  @override
  String get productsEmptySaathi =>
      'अभी कोई उत्पाद नहीं है। अपना पहला उत्पाद जोड़ें या Saathi से कहें।';

  @override
  String get ordersEmptySaathi =>
      'अभी कोई ऑर्डर नहीं है। आज की जानकारी के लिए Saathi से पूछें।';

  @override
  String get inventoryEmptySaathi =>
      'स्टॉक बदलने से पहले एक उत्पाद जोड़ें या Saathi से कहें।';

  @override
  String get saathiLabel => 'साथी';

  @override
  String get saathiStateIdle => 'तैयार';

  @override
  String get saathiStateListening => 'सुन रहा है';

  @override
  String get saathiStateThinking => 'समझ रहा है';

  @override
  String get saathiStateSpeaking => 'बोल रहा है';

  @override
  String get saathiTourTitle => 'साथी में आपका स्वागत है';

  @override
  String get saathiTourStep1 =>
      '1. हर विक्रेता स्क्रीन पर साथी दबाकर बोलें या Wispr Flow / कीबोर्ड से लिखें।';

  @override
  String get saathiTourStep2 =>
      '2. कीमत, स्टॉक, खाता या ऑर्डर बदलने से पहले हमेशा समीक्षा व पुष्टि दिखाई जाएगी।';

  @override
  String get saathiTourStep3 =>
      '3. कहीं भी अटकें तो “मदद” या “वापस जाओ” बोलें।';

  @override
  String get skipTourButton => 'छोड़ें';

  @override
  String get nextStepButton => 'अगला';

  @override
  String get saathiHelpTitle => 'यहाँ साथी क्या कर सकता है';

  @override
  String get saathiUnknownWithOptions =>
      'यह मैं अभी नहीं कर सकता, लेकिन इस स्क्रीन पर ये कर सकता हूँ:';

  @override
  String get saathiGoBackLabel => 'वापस जाओ';

  @override
  String get orderTransitionSaved => 'ऑर्डर स्थिति अपडेट हो गई।';

  @override
  String get voiceOrderRef => 'ऑर्डर';

  @override
  String get voiceNextStatus => 'नई स्थिति';

  @override
  String get tipGotItButton => 'समझ गया';

  @override
  String get tipExplainButton => 'समझाएँ';

  @override
  String get hideTipsLabel => 'सुझाव छिपाएँ';

  @override
  String get tipHelpTooltip => 'इस चरण की मदद';

  @override
  String get tipCreateShopTitle => 'चरण: अपनी दुकान बनाएँ';

  @override
  String get tipCreateShopBody =>
      'शुरू करने के लिए साथी को अपनी दुकान का नाम और शहर बताएँ।';

  @override
  String get tipCreateShopExplain =>
      'अपनी दुकान का नाम, शहर और काम बोलें। साथी विवरण भरेगा और दुकान बनाने से पहले आपकी पुष्टि लेगा।';

  @override
  String get tipCreateShopExample =>
      'बोलें: \'मेरी नई दुकान बनानी है, मीरा पॉटरी, जयपुर\'';

  @override
  String get tipAddProductTitle => 'चरण: अपना पहला उत्पाद जोड़ें';

  @override
  String get tipAddProductBody =>
      'माइक दबाएँ और बताएँ कि आप क्या बेचना चाहते हैं।';

  @override
  String get tipAddProductExplain =>
      'उत्पाद का नाम, कीमत, श्रेणी और स्टॉक बोलें। पुष्टि करने से पहले आप कोई भी जानकारी बदल सकते हैं।';

  @override
  String get tipAddProductExample =>
      'बोलें: \'नया प्रोडक्ट ऐड करो, काली मिट्टी का कुल्हड़\'';

  @override
  String get tipOrdersTitle => 'चरण: ऑर्डर संभालें';

  @override
  String get tipOrdersBody =>
      'आज के ऑर्डर देखें या बोलकर ऑर्डर की स्थिति बदलें।';

  @override
  String get tipOrdersExplain =>
      'किसी भी ऑर्डर कार्ड पर टैप करें या साथी को ऑर्डर नंबर और नई स्थिति बताएँ। रद्द करने पर स्टॉक वापस जुड़ जाता है।';

  @override
  String get tipOrdersExample => 'बोलें: \'आज के ऑर्डर दिखाओ\'';

  @override
  String get tipShopTitle => 'चरण: दुकान सेटिंग्स और टूल्स';

  @override
  String get tipShopBody =>
      'सत्यापन स्थिति देखें, दुकान संपादित करें या बिजनेस टूल्स खोलें।';

  @override
  String get tipShopExplain =>
      'यहाँ आप दुकान की मंज़ूरी देख सकते हैं, विवरण बदल सकते हैं, स्टॉक और खाता संभाल सकते हैं या सुझाव बंद कर सकते हैं।';

  @override
  String get tipShopExample => 'बोलें: \'मेरी दुकान अप्रूव हुई क्या?\'';

  @override
  String get tipVoiceTitle => 'चरण: रोज़ के काम बोलकर करें';

  @override
  String get tipVoiceBody =>
      'बिक्री, कम स्टॉक, कीमत या खाते के लिए कभी भी साथी से पूछें।';

  @override
  String get tipVoiceExplain =>
      'कीमत, स्टॉक, खाता या ऑर्डर बदलने से पहले हमेशा पुष्टि माँगी जाती है। कहीं अटकें तो \'मदद\' या \'वापस जाओ\' बोलें।';

  @override
  String get tipVoiceExample => 'बोलें: \'इस कुल्हड़ की कीमत 250 रुपये कर दो\'';

  @override
  String get voiceChangeButton => 'बदलो';

  @override
  String get saathiSummaryHeading => 'सारांश';

  @override
  String get saathiTapStepHint => 'बदलने के लिए किसी भी चरण पर टैप करें';

  @override
  String get saathiListeningLoopHint =>
      'लगातार सुन रहा हूँ — रोकने के लिए \'बस\' बोलें';
}
