// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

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
  String get useAccount => 'कारीगर खाते का उपयोग करें';

  @override
  String get appTitle => 'कारीगर';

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
  String get useMicrophoneButton => 'माइक्रोफ़ोन चालू करें';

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
}
