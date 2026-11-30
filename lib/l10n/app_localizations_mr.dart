// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Marathi (`mr`).
class AppLocalizationsMr extends AppLocalizations {
  AppLocalizationsMr([String locale = 'mr']) : super(locale);

  @override
  String voiceMonthlyOrders(int count) {
    return 'या महिन्यात तुम्हाला $count डेमो ऑर्डर मिळाल्या.';
  }

  @override
  String get voicePeriodUnavailable =>
      'मी सध्याची विक्री आणि ऑर्डर दाखवू शकतो. आज किंवा या महिन्याबद्दल विचारा.';

  @override
  String get voiceActionRefused =>
      'साथी दुकान हटवू शकत नाही, पैसे पाठवू शकत नाही, विक्रेत्याला मंजुरी देऊ शकत नाही किंवा प्रतिबंधित वस्तू प्रकाशित करू शकत नाही.';

  @override
  String get voiceVerifyInStudio =>
      'माहिती तपासून पाठवण्यासाठी स्टुडिओ प्रोफाइलमध्ये विक्रेता पडताळणी उघडा.';

  @override
  String get voiceTopicSwitch =>
      'एक मसुदा उघडा आहे. नवीन विनंतीपूर्वी तो रद्द करण्यासाठी “cancel” टाइप करा.';

  @override
  String get voiceDailyQuota =>
      'आजची आवाज मर्यादा संपली आहे. स्टुडिओची बटणे वापरा किंवा उद्या पुन्हा प्रयत्न करा.';

  @override
  String voiceMoneySummary(String received, String outstanding) {
    return 'या महिन्यात मिळाले: $received. थकबाकी: $outstanding.';
  }

  @override
  String get voiceNoLowStock => 'कोणत्याही उत्पादनाचा साठा कमी नाही.';

  @override
  String get voiceNoTopProducts =>
      'या महिन्यात कोणतेही उत्पादन विकले गेले नाही.';

  @override
  String get sellerVerification => 'विक्रेता पडताळणी';

  @override
  String get sellerCity => 'शहर';

  @override
  String get simulatedVerification =>
      'नमुना पडताळणी. फक्त दुकानाची माहिती भरा.';

  @override
  String get sampleIdPlaceholder =>
      'ऐच्छिक नमुना ओळखपत्र छायाचित्र नोंद. कृपया येथे प्रत्यक्ष कागदपत्रे अपलोड करू नका.';

  @override
  String get submitVerification => 'पडताळणीसाठी पाठवा';

  @override
  String get productPhoto => 'उत्पादनाचा फोटो';

  @override
  String get takePhoto => 'फोटो काढा';

  @override
  String get choosePhoto => 'गॅलरीतून निवडा';

  @override
  String get uploadPhoto => 'उत्पादनाचा फोटो अपलोड करा';

  @override
  String get photoUnavailable =>
      'फोटो तयार करता आला नाही. गॅलरीतून दुसरा फोटो वापरून पहा.';

  @override
  String get photoTooDark => 'थोडा अधिक प्रकाश वापरून पहा.';

  @override
  String get photoTooBright => 'थेट प्रखर प्रकाशापासून दूर जा.';

  @override
  String get photoBlurry => 'फोन स्थिर धरा आणि उत्पादनावर लक्ष केंद्रित करा.';

  @override
  String get photoTooSmall => 'मोठा फोटो निवडा.';

  @override
  String get photoFlat => 'अधिक कॉन्ट्रास्ट असलेली पार्श्वभूमी वापरून पहा.';

  @override
  String get photoReady => 'फोटो अपलोडसाठी तयार आहे.';

  @override
  String get adminReviews => 'प्रशासक समीक्षा';

  @override
  String get reviewSellers => 'विक्रेता रांग';

  @override
  String get reviewProducts => 'उत्पादन रांग';

  @override
  String get reviewApprove => 'मंजूर करा';

  @override
  String get reviewReject => 'नाकार करा';

  @override
  String get reviewReason => 'समीक्षेचे कारण';

  @override
  String get reviewEmpty => 'कोणतीही प्रलंबित समीक्षा नाही.';

  @override
  String get reviewError =>
      'समीक्षा लोड किंवा जतन करता आल्या नाहीत. रिफ्रेश करून पुन्हा प्रयत्न करा.';

  @override
  String get sellerOrderDetails => 'ऑर्डर तपशील';

  @override
  String get orderConfirmed => 'निश्चित केले';

  @override
  String get orderPacked => 'पॅक केले';

  @override
  String get orderShipped => 'पाठवले';

  @override
  String get orderDelivered => 'वितरित केले';

  @override
  String get orderCancelled => 'रद्द केले';

  @override
  String get inventoryTitle => 'साठा';

  @override
  String get editStock => 'साठा बदला';

  @override
  String get earningsTitle => 'नमुना कमाई';

  @override
  String get todayLabel => 'आज';

  @override
  String get sevenDaysLabel => 'मागील ७ दिवस';

  @override
  String get thirtyDaysLabel => 'मागील ३० दिवस';

  @override
  String get khataTitle => 'डेमो खाते';

  @override
  String get khataCustomer => 'ग्राहकाचे नाव';

  @override
  String get khataAmount => 'रक्कम (₹)';

  @override
  String get khataNote => 'नोंद';

  @override
  String get khataOwed => 'येणे बाकी';

  @override
  String get khataPaid => 'मिळाले';

  @override
  String get khataAdd => 'नोंद जोडा';

  @override
  String get khataMarkPaid => 'मिळाले म्हणून नोंदवा';

  @override
  String get khataEmpty => 'अद्याप कोणत्याही खाते नोंदी नाहीत.';

  @override
  String get khataDisclaimer =>
      'नमुना नावे वापरा. कोणताही प्रत्यक्ष आर्थिक व्यवहार होत नाही.';

  @override
  String get toolsError => 'विनंती पूर्ण करता आली नाही. पुन्हा प्रयत्न करा.';

  @override
  String get openSellerTools => 'विक्रेता साधने';

  @override
  String get voiceCustomer => 'ग्राहकाचे नाव';

  @override
  String get voiceProduct => 'उत्पादनाचे नाव';

  @override
  String get voiceAmount => 'रक्कम';

  @override
  String get voiceBusinessSaved => 'जतन केले.';

  @override
  String get voiceToolNotFound =>
      'उत्पादन किंवा खाते नोंद तपासण्यासाठी विक्रेता साधने वापरा.';

  @override
  String get voiceProviderNotice =>
      'उपलब्ध असल्यास कॉन्फिगर केलेली स्पीच सेवा वापरली जाते. तुम्ही नेहमी टाइप करू शकता.';

  @override
  String get voiceName => 'नाव';

  @override
  String get voiceDescription => 'संक्षिप्त वर्णन';

  @override
  String get voiceTranscript => 'लिखित मजकूर';

  @override
  String get voiceReview => 'व्हॉइस कृती तपासा';

  @override
  String get voiceSpeakCorrection => 'दुरुस्ती बोला';

  @override
  String get voiceConfirm => 'पुष्टी करून जतन करा';

  @override
  String get voiceReviewChanges => 'बदल तपासा';

  @override
  String get voiceSimpleMode => 'सोपा मोड';

  @override
  String get voiceTryTyped =>
      'व्हॉइसद्वारे ही कृती जतन करता आली नाही. कृपया दुकान किंवा उत्पादन फॉर्म टाइप करून वापरा.';

  @override
  String get voiceSavedForReview => 'समीक्षेसाठी जतन केले.';

  @override
  String get voiceCreateShopFirst => 'उत्पादन जोडण्यापूर्वी दुकान तयार करा.';

  @override
  String get voiceSpokenReplies => 'उत्तरे मोठ्याने वाचा';

  @override
  String get voiceTapToHear => 'ऐकण्यासाठी टॅप करा';

  @override
  String get voicePlaybackUnavailable =>
      'ऑडिओ उपलब्ध नाही. उत्तर वर वाचता येईल.';

  @override
  String get voiceHandsFree => 'हँड्स-फ्री ऐकणे';

  @override
  String voiceClarify(String field) {
    return '$field काय आहे?';
  }

  @override
  String voiceEarnings(String amount) {
    return 'आजची नमुना विक्री $amount आहे.';
  }

  @override
  String voiceMonthlySales(String amount) {
    return 'या महिन्यातील डेमो विक्री $amount आहे.';
  }

  @override
  String get voiceDraftCancelled => 'मसुदा रद्द केला.';

  @override
  String get refreshButton => 'रिफ्रेश करा';

  @override
  String get refreshError =>
      'सामायिक डेटा रिफ्रेश करता आला नाही. पुन्हा प्रयत्न करा.';

  @override
  String get buyerOrdersEmpty => 'तुमचे डेमो ऑर्डर येथे दिसतील.';

  @override
  String get sharedCheckoutError =>
      'तुमचा ऑर्डर निश्चित करता आला नाही. पुन्हा प्रयत्न करण्यापूर्वी प्रोफाइल रिफ्रेश करून ऑर्डर तपासा.';

  @override
  String get savedUpdateError =>
      'जतन केलेल्या वस्तू अद्यतनित करता आल्या नाहीत. पुन्हा प्रयत्न करा.';

  @override
  String get createShop => 'दुकान तयार करा';

  @override
  String get createProduct => 'उत्पादन तयार करा';

  @override
  String get shopNameField => 'दुकानाचे नाव';

  @override
  String get artisanNameField => 'कारागिराचे नाव';

  @override
  String get productTitleEnField => 'उत्पादनाचे इंग्रजी नाव';

  @override
  String get productTitleHiField => 'उत्पादनाचे हिंदी नाव';

  @override
  String get categoryField => 'श्रेणी';

  @override
  String get priceField => 'किंमत (₹)';

  @override
  String get stockField => 'साठा संख्या';

  @override
  String get saveButton => 'जतन करा';

  @override
  String get fieldRequired => 'मूल्य प्रविष्ट करा';

  @override
  String get invalidNumber => 'वैध पूर्णांक प्रविष्ट करा';

  @override
  String get sellerSaveError => 'जतन करता आले नाही. पुन्हा प्रयत्न करा.';

  @override
  String get statusDraft => 'मसुदा';

  @override
  String get statusPending => 'समीक्षा प्रलंबित';

  @override
  String get statusApproved => 'मंजूर';

  @override
  String get statusRejected => 'नाकारले';

  @override
  String get statusRemoved => 'काढलेले';

  @override
  String get statusSuspended => 'निलंबित';

  @override
  String get emailField => 'ईमेल';

  @override
  String get passwordField => 'पासवर्ड';

  @override
  String get invalidEmail => 'वैध ईमेल पत्ता प्रविष्ट करा';

  @override
  String get authError =>
      'ही विनंती पूर्ण करता आली नाही. तपशील तपासून पुन्हा प्रयत्न करा.';

  @override
  String get confirmEmail =>
      'खाते निश्चित करण्यासाठी तुमचा ईमेल तपासा, नंतर साइन इन करा.';

  @override
  String get signIn => 'साइन इन करा';

  @override
  String get signUp => 'साइन अप करा';

  @override
  String get signOut => 'साइन आउट करा';

  @override
  String get continueInDemo => 'डेमो मोडमध्ये सुरू ठेवा';

  @override
  String get demoResetTitle => 'रेकॉर्डिंग डेमो रीसेट करा';

  @override
  String get demoResetDescription =>
      'मीरा म्हणून पुन्हा सुरुवात करा. या रेकॉर्डिंगमध्ये तयार केलेली दुकाने, उत्पादने, कार्ट आणि ऑर्डर हटतील.';

  @override
  String get demoJaipur => 'जयपूर';

  @override
  String get useAccount => 'Karigar खाते वापरा';

  @override
  String get appTitle => 'Karigar';

  @override
  String get welcomeHeadline => 'हाताने घडवलेले.\nमनापासून जपलेले.';

  @override
  String get welcomeSubtitle =>
      'स्वतंत्र कारागिरांच्या कलाकृती शोधा किंवा तुमच्या कलेला घर द्या.';

  @override
  String get exploreButton => 'मला कलाकृती पहायच्या आहेत';

  @override
  String get sellButton => 'मला विक्री करायची आहे';

  @override
  String get localDemoLabel => 'डेमो डेटा';

  @override
  String get languageLabel => 'भाषा';

  @override
  String get englishLabel => 'English';

  @override
  String get hindiLabel => 'हिन्दी';

  @override
  String get buyerTagline => 'हस्तकला बाजार';

  @override
  String get navDiscover => 'शोधा';

  @override
  String get navSaved => 'जतन केलेले';

  @override
  String get navProfile => 'प्रोफाइल';

  @override
  String get demoShopperTitle => 'डेमो खरेदीदार';

  @override
  String get demoShopperSubtitle =>
      'बाजार पहा किंवा नमुना दुकानाचा स्टुडिओ उघडा.';

  @override
  String get openSellerStudio => 'विक्रेता स्टुडिओ उघडा';

  @override
  String get savedEmptyState => 'एखादे उत्पादन येथे पाहण्यासाठी जतन करा.';

  @override
  String get searchEmptyState => 'जुळणारे परिणाम नाहीत. दुसरा शोध घेऊन पहा.';

  @override
  String get searchHint => 'हाताने बनवलेली कलाकृती शोधा';

  @override
  String get clearSearchTooltip => 'शोध साफ करा';

  @override
  String get voiceSearchTooltip => 'आवाजाने शोधा';

  @override
  String get voiceSearchPromptHint => '“clay diya” किंवा “मातीचे दिवे” पहा';

  @override
  String get allCraftsFilter => 'सर्व कलाकृती';

  @override
  String get categoryPottery => 'मातीकाम';

  @override
  String get categoryTextiles => 'वस्त्रोद्योग';

  @override
  String get categoryDecor => 'गृहसजावट';

  @override
  String get heroBannerTitle => 'कारागिराच्या हातातून\nथेट तुमच्या घरी.';

  @override
  String get exploreMarketHeading => 'बाजार पहा';

  @override
  String get removeFromSavedTooltip => 'जतन केलेल्यातून काढा';

  @override
  String get saveTooltip => 'जतन करा';

  @override
  String get sampleListingNote => 'बाजार डेमोसाठी नमुना सूची.';

  @override
  String get demoCheckoutButton => 'डेमो चेकआउट';

  @override
  String get confirmDemoOrderTitle => 'डेमो ऑर्डर निश्चित करा';

  @override
  String confirmDemoOrderBody(String title, String price) {
    return '$title · $price\nकोणतेही पेमेंट घेतले जाणार नाही.';
  }

  @override
  String get cancelButton => 'रद्द करा';

  @override
  String get placeOrderButton => 'ऑर्डर द्या';

  @override
  String get demoOrderPlaced => 'डेमो ऑर्डर दिला गेला';

  @override
  String get orderSaveError => 'ऑर्डर जतन करता आला नाही. पुन्हा प्रयत्न करा.';

  @override
  String get sellerStudioSubtitle => 'विक्रेता स्टुडिओ';

  @override
  String get askStudioTooltip => 'स्टुडिओला विचारा';

  @override
  String get sellerVoicePromptHint => 'उदा. “आज किती ऑर्डर आले?”';

  @override
  String get navHome => 'होम';

  @override
  String get navOrders => 'ऑर्डर';

  @override
  String get navShop => 'दुकान';

  @override
  String get sellerGreeting => 'नमस्कार, लक्ष्मी.';

  @override
  String get sampleShopLabel => 'नमुना दुकान';

  @override
  String get askYourStudioHeading => 'तुमच्या स्टुडिओला विचारा';

  @override
  String get ordersTodayLabel => 'आजचे ऑर्डर';

  @override
  String get demoSalesTodayLabel => 'आजची डेमो विक्री';

  @override
  String get myProductsHeading => 'माझी उत्पादने';

  @override
  String get demoOrdersHeading => 'डेमो ऑर्डर';

  @override
  String get sellerOrdersEmpty =>
      'येथे पाहण्यासाठी खरेदीदार मोडमधून या दुकानाचा डेमो ऑर्डर द्या.';

  @override
  String get samplePotteryDescription =>
      'स्थानिक डेमोमधील नमुना मातीकाम दुकान.';

  @override
  String get openMarketplaceButton => 'बाजार उघडा';

  @override
  String get studioAssistantTitle => 'स्टुडिओ सहाय्यक';

  @override
  String get doneButton => 'पूर्ण झाले';

  @override
  String get speakOrTypeTitle => 'बोला किंवा टाइप करा';

  @override
  String get deviceSpeechNotice =>
      'तुमच्या डिव्हाइसची स्पीच सेवा मायक्रोफोन इनपुट प्रक्रिया करते.';

  @override
  String get stopListeningButton => 'ऐकणे थांबवा';

  @override
  String get useMicrophoneButton => 'माईक';

  @override
  String get dictateKeyboardButton => 'Wispr Flow ने बोलून लिहा';

  @override
  String get dictateInputHint =>
      'Wispr Flow ने बोला किंवा हिंदी, हिंग्लिश किंवा इंग्रजी टाइप करा';

  @override
  String get autoSendOnPauseLabel => 'बोलणे थांबल्यावर आपोआप पाठवा';

  @override
  String get speechUnavailableError =>
      'स्पीच उपलब्ध नाही. मायक्रोफोन परवानगी आणि भाषा तपासा किंवा खाली टाइप करा.';

  @override
  String get continueButton => 'सुरू ठेवा';

  @override
  String sellerTodayOrdersReply(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count डेमो ऑर्डर',
      one: '१ डेमो ऑर्डर',
    );
    return 'आज तुम्हाला $_temp0 मिळाले.';
  }

  @override
  String get sellerUnknownIntentReply =>
      'आजच्या ऑर्डरची संख्या विचारा किंवा “ऑर्डर दाखवा” टाइप करा.';

  @override
  String get cartTooltip => 'कार्ट';

  @override
  String get cartTitle => 'तुमचे कार्ट';

  @override
  String cartItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count वस्तू',
      one: '1 वस्तू',
    );
    return '$_temp0';
  }

  @override
  String get addToCartButton => 'कार्टमध्ये जोडा';

  @override
  String get addedToCart => 'कार्टमध्ये जोडले.';

  @override
  String get viewCartButton => 'कार्ट पहा';

  @override
  String inCartCount(int count) {
    return 'कार्टमध्ये $count';
  }

  @override
  String get outOfStockLabel => 'साठा समाप्त';

  @override
  String get cartStockLimitReached =>
      'उपलब्ध साठ्यानुसार कमाल प्रमाण आधीच कार्टमध्ये आहे.';

  @override
  String get emptyCartMessage =>
      'तुमचे कार्ट रिकामे आहे. वस्तू जोडण्यासाठी हस्तकला पहा.';

  @override
  String get browseMarketButton => 'बाजार पहा';

  @override
  String get clearCartButton => 'कार्ट रिकामे करा';

  @override
  String get decreaseQuantityTooltip => 'प्रमाण कमी करा';

  @override
  String get increaseQuantityTooltip => 'प्रमाण वाढवा';

  @override
  String get removeFromCartTooltip => 'वस्तू काढा';

  @override
  String get shopSubtotalLabel => 'दुकान उप-बेरीज';

  @override
  String get subtotalLabel => 'एकूण रक्कम';

  @override
  String separateShopOrdersNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count स्वतंत्र ऑर्डर',
      one: '1 ऑर्डर',
    );
    return 'दुकानुसार ऑर्डर ($_temp0)';
  }

  @override
  String get demoCheckoutNotice =>
      'डेमो चेकआउट — कोणतेही वास्तविक पेमेंट घेतले जाणार नाही';

  @override
  String get checkoutAllShopsButton => 'डेमो ऑर्डर द्या';

  @override
  String get retryRemainingShopsButton =>
      'उर्वरित दुकानांसाठी पुन्हा प्रयत्न करा';

  @override
  String get checkoutCompleteTitle => 'ऑर्डर दिले गेले';

  @override
  String get checkoutPartialTitle =>
      'काही दुकानांचे ऑर्डर पूर्ण होऊ शकले नाहीत';

  @override
  String get checkoutPartialHint =>
      'पूर्ण झालेले दुकान ऑर्डर तुमच्या कार्टमधून काढले आहेत आणि पुन्हा प्रयत्न केल्यास दुबार दिले जाणार नाहीत.';

  @override
  String checkoutShopFailed(String shop) {
    return '$shop चा ऑर्डर पूर्ण करता आला नाही. साठा तपासा किंवा पुन्हा प्रयत्न करा.';
  }

  @override
  String get orderReceiptTitle => 'ऑर्डर पावती';

  @override
  String get orderReferenceLabel => 'ऑर्डर संदर्भ';

  @override
  String get orderStatusLabel => 'स्थिती';

  @override
  String get orderPaymentLabel => 'पेमेंट';

  @override
  String get demoPaymentSimulated =>
      'डेमो पेमेंट — कोणतेही प्रत्यक्ष पैसे घेतले गेले नाहीत';

  @override
  String get buyerOrdersHeading => 'ऑर्डर इतिहास';

  @override
  String get continueShoppingButton => 'खरेदी सुरू ठेवा';

  @override
  String get previousPhotoTooltip => 'मागील फोटो';

  @override
  String get nextPhotoTooltip => 'पुढील फोटो';

  @override
  String inStockCount(int count) {
    return 'साठ्यात उपलब्ध ($count)';
  }

  @override
  String lowStockCount(int count) {
    return 'फक्त $count शिल्लक';
  }

  @override
  String get craftStoryHeading => 'कलेची गोष्ट';

  @override
  String artisanByLabel(String name) {
    return 'कारागीर: $name';
  }

  @override
  String get visitShopButton => 'दुकान पहा';

  @override
  String get shopNotAvailable => 'हे दुकान सध्या सार्वजनिकरीत्या उपलब्ध नाही.';

  @override
  String get loadingShopLabel => 'दुकान लोड होत आहे...';

  @override
  String get shopProductsHeading => 'उपलब्ध कलाकृती';

  @override
  String get shopProductsEmpty =>
      'या स्टुडिओमध्ये सध्या साठ्यात कोणतीही मंजूर कलाकृती नाही.';

  @override
  String get artisanStudiosHeading => 'कारागीर स्टुडिओ';

  @override
  String get clearFiltersButton => 'फिल्टर साफ करा';

  @override
  String get retryButton => 'पुन्हा प्रयत्न करा';

  @override
  String get followShopButton => 'फॉलो करा';

  @override
  String get followingShopButton => 'फॉलो करत आहे';

  @override
  String followersCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फॉलोअर्स',
      one: '1 फॉलोअर',
    );
    return '$_temp0';
  }

  @override
  String get artisanStoriesHeading => 'कारागिरांच्या गोष्टी';

  @override
  String get followingFilterLabel => 'फॉलो केलेले';

  @override
  String get shopStoriesHeading => 'स्टुडिओ गोष्टी';

  @override
  String get shopStoriesEmpty =>
      'अद्याप कोणत्याही स्टुडिओ गोष्टी शेअर केल्या नाहीत.';

  @override
  String get followingEmptyState =>
      'त्यांच्या गोष्टी आणि कलाकृती येथे पाहण्यासाठी कारागीर दुकाने फॉलो करा.';

  @override
  String get viewLinkedCraftButton => 'कलाकृती पहा';

  @override
  String get signInToFollowMessage =>
      'कारागिरांना फॉलो करण्यासाठी कृपया साइन इन करा.';

  @override
  String followedShopFeedback(String shop) {
    return '$shop ला फॉलो केले.';
  }

  @override
  String unfollowedShopFeedback(String shop) {
    return '$shop ला अनफॉलो केले.';
  }

  @override
  String cartButtonSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'कार्ट उघडा, $count वस्तू',
      one: 'कार्ट उघडा, 1 वस्तू',
      zero: 'कार्ट उघडा',
    );
    return '$_temp0';
  }

  @override
  String productPhotoSemantics(String title, int current, int total) {
    return '$title, फोटो $current / $total';
  }

  @override
  String visitShopSemantics(String shop) {
    return '$shop चे दुकान उघडा';
  }

  @override
  String get itemUnavailableError =>
      'ही कलाकृती सध्या उपलब्ध नाही किंवा साठा संपला आहे.';

  @override
  String get signInRequiredError => 'पुढे जाण्यासाठी कृपया साइन इन करा.';

  @override
  String get voiceUnsupportedLanguageNotice =>
      'या भाषेसाठी मायक्रोफोन आवाज इनपुट अद्याप उपलब्ध नाही. तुम्ही खाली आदेश टाइप करू शकता.';

  @override
  String get editProductTitle => 'उत्पादन संपादित करा';

  @override
  String get deleteDraftButton => 'मसुदा हटवा';

  @override
  String get deleteDraftConfirmTitle => 'अप्रकाशित उत्पादन हटवायचे?';

  @override
  String get deleteDraftConfirmBody =>
      'हा मसुदा सूचीतून काढला जाईल. मंजूर किंवा ऑर्डर केलेली उत्पादने हटवता येत नाहीत.';

  @override
  String get editShopTitle => 'दुकान सेटिंग्ज';

  @override
  String get shopDescriptionEnField => 'दुकानाचे वर्णन (इंग्रजी)';

  @override
  String get shopDescriptionHiField => 'दुकानाचे वर्णन (हिंदी)';

  @override
  String get shopStateField => 'राज्य';

  @override
  String get verificationLockedNote =>
      'पडताळणी प्रलंबित किंवा मंजूर असताना दुकानाचे नाव, कारागिराचे नाव आणि शहर बदलता येत नाही.';

  @override
  String get verificationNotSubmittedDetail =>
      'प्रशासक समीक्षेसाठी तुमच्या दुकानाचे शहर आणि कला श्रेणी पाठवा.';

  @override
  String get verificationPendingDetail =>
      'तुमची पडताळणी प्रशासक समीक्षेच्या प्रतीक्षेत आहे. दुकान आणि उत्पादन दोन्ही मंजूर झाल्यावर वस्तू दिसतात.';

  @override
  String get verificationApprovedDetail =>
      'तुमचे दुकान सत्यापित आहे. साठा असलेली मंजूर उत्पादने खरेदीदारांना दिसतात.';

  @override
  String get verificationRejectedDetail =>
      'पडताळणीमध्ये बदल आवश्यक आहेत. खालील कारण तपासून तपशील पुन्हा पाठवा.';

  @override
  String get verificationSuspendedDetail =>
      'तुमचे दुकान सध्या सार्वजनिक सूचीतून तात्पुरते थांबवले आहे.';

  @override
  String khataReceivedTotal(String amount) {
    return 'मिळाले: $amount';
  }

  @override
  String khataOutstandingTotal(String amount) {
    return 'थकबाकी: $amount';
  }

  @override
  String khataCustomerFilter(String name) {
    return '$name साठी नोंदी';
  }

  @override
  String get todayOrdersFilterActive => 'आजचे ऑर्डर दिसत आहेत';

  @override
  String get showAllOrdersButton => 'सर्व ऑर्डर दाखवा';

  @override
  String get productsEmptySaathi =>
      'अद्याप कोणतेही उत्पादन नाही. पहिली कलाकृती जोडा किंवा साथीला सांगा.';

  @override
  String get ordersEmptySaathi =>
      'अद्याप ऑर्डर नाहीत. आजच्या माहितीसाठी साथीला विचारा.';

  @override
  String get inventoryEmptySaathi =>
      'साठा व्यवस्थापित करण्यासाठी आधी उत्पादन जोडा किंवा साथीला सांगा.';

  @override
  String get saathiLabel => 'साथी';

  @override
  String get saathiStateIdle => 'तयार';

  @override
  String get saathiStateListening => 'ऐकत आहे';

  @override
  String get saathiStateThinking => 'समजत आहे';

  @override
  String get saathiStateSpeaking => 'बोलत आहे';

  @override
  String get saathiTourTitle => 'साथीमध्ये स्वागत आहे';

  @override
  String get saathiTourStep1 =>
      '1. कोणत्याही विक्रेता स्क्रीनवर साथी दाबून बोला किंवा Wispr Flow / कीबोर्डने टाइप करा.';

  @override
  String get saathiTourStep2 =>
      '2. किंमत, साठा, खाते किंवा ऑर्डर बदलण्यापूर्वी नेहमी पडताळणी आणि पुष्टी दिसेल.';

  @override
  String get saathiTourStep3 =>
      '3. अडकल्यास कधीही “मदत” किंवा “मागे जा” निवडा.';

  @override
  String get skipTourButton => 'वगळा';

  @override
  String get nextStepButton => 'पुढे';

  @override
  String get saathiHelpTitle => 'येथे साथी काय करू शकतो';

  @override
  String get saathiUnknownWithOptions =>
      'मी ते अद्याप करू शकत नाही, पण या स्क्रीनवर हे करू शकतो:';

  @override
  String get saathiGoBackLabel => 'मागे जा';

  @override
  String get orderTransitionSaved => 'ऑर्डर स्थिती अद्यतनित झाली.';

  @override
  String get voiceOrderRef => 'ऑर्डर';

  @override
  String get voiceNextStatus => 'नवीन स्थिती';

  @override
  String get tipGotItButton => 'समजले';

  @override
  String get tipExplainButton => 'स्पष्ट करा';

  @override
  String get hideTipsLabel => 'टिप्स लपवा';

  @override
  String get tipHelpTooltip => 'या पायरीसाठी मदत';

  @override
  String get tipCreateShopTitle => 'पायरी: तुमचे दुकान तयार करा';

  @override
  String get tipCreateShopBody =>
      'सुरू करण्यासाठी साथीला दुकानाचे नाव आणि शहर सांगा.';

  @override
  String get tipCreateShopExplain =>
      'दुकानाचे नाव, शहर आणि कला सांगा. साथी तपशील भरेल आणि दुकान तयार करण्यापूर्वी तुमची खात्री घेईल.';

  @override
  String get tipCreateShopExample =>
      'लिहा: \'I want to create a new shop, Meera Pottery, Jaipur\'';

  @override
  String get tipAddProductTitle => 'पायरी: पहिले उत्पादन जोडा';

  @override
  String get tipAddProductBody =>
      'माइक दाबा किंवा तुम्हाला काय विकायचे आहे ते टाइप करा.';

  @override
  String get tipAddProductExplain =>
      'उत्पादनाचे नाव, किंमत, वर्ग आणि साठा सांगा. जतन करण्यापूर्वी तुम्ही कोणतीही माहिती बदलू शकता.';

  @override
  String get tipAddProductExample =>
      'लिहा: \'Naya product add karo, kaali mitti ka kulhad\'';

  @override
  String get tipOrdersTitle => 'पायरी: ऑर्डर व्यवस्थापित करा';

  @override
  String get tipOrdersBody => 'आजचे ऑर्डर पहा किंवा ऑर्डरची स्थिती बदला.';

  @override
  String get tipOrdersExplain =>
      'ऑर्डर कार्डवर टॅप करा किंवा साथीला ऑर्डर क्रमांक आणि नवीन स्थिती सांगा. रद्द केल्यास साठा आपोआप परत येतो.';

  @override
  String get tipOrdersExample => 'लिहा: \'Show today orders\'';

  @override
  String get tipShopTitle => 'पायरी: दुकान सेटिंग्ज आणि साधने';

  @override
  String get tipShopBody =>
      'पडताळणी स्थिती तपासा, दुकान संपादित करा किंवा व्यवसाय साधने उघडा.';

  @override
  String get tipShopExplain =>
      'येथे तुम्ही दुकानाची मान्यता पाहू शकता, तपशील बदलू शकता, साठा आणि खाते व्यवस्थापित करू शकता किंवा टिप्स बंद करू शकता.';

  @override
  String get tipShopExample => 'लिहा: \'Is my shop approved\'';

  @override
  String get tipVoiceTitle => 'पायरी: रोजची कामे साथीसह करा';

  @override
  String get tipVoiceBody =>
      'विक्री, कमी साठा, किंमत किंवा खात्यासाठी कधीही साथीला विचारा.';

  @override
  String get tipVoiceExplain =>
      'किंमत, साठा, खाते किंवा ऑर्डर बदलण्यापूर्वी नेहमी खात्री घेतली जाते. अडकल्यास \'मदत\' किंवा \'मागे जा\' वापरा.';

  @override
  String get tipVoiceExample => 'लिहा: \'Update price to 250\'';

  @override
  String get voiceChangeButton => 'बदला';

  @override
  String get saathiSummaryHeading => 'सारांश';

  @override
  String get saathiTapStepHint => 'बदलण्यासाठी कोणत्याही पायरीवर टॅप करा';

  @override
  String get saathiListeningLoopHint => 'ऐकत आहे — थांबण्यासाठी \'बस\' म्हणा';
}
