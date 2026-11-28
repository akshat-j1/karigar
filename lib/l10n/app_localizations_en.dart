// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get voiceProviderNotice =>
      'Speech uses the configured transcription service when available. You can always type.';

  @override
  String get voiceName => 'Name';

  @override
  String get voiceDescription => 'Short description';

  @override
  String get voiceTranscript => 'Transcript';

  @override
  String get voiceReview => 'Review voice action';

  @override
  String get voiceSpeakCorrection => 'Speak a correction';

  @override
  String get voiceConfirm => 'Confirm and save';

  @override
  String get voiceReviewChanges => 'Review changes';

  @override
  String get voiceSimpleMode => 'Simple mode';

  @override
  String get voiceTryTyped =>
      'Voice could not save this action. Use the typed shop or product form.';

  @override
  String get voiceSavedForReview => 'Saved for review.';

  @override
  String get voiceCreateShopFirst => 'Create a shop before adding a product.';

  @override
  String get voiceSpokenReplies => 'Read replies aloud';

  @override
  String get voiceHandsFree => 'Hands-free listening';

  @override
  String voiceClarify(String field) {
    return 'What is the $field?';
  }

  @override
  String voiceEarnings(String amount) {
    return 'Today’s simulated sales are $amount.';
  }

  @override
  String get refreshButton => 'Refresh';

  @override
  String get refreshError => 'Could not refresh shared data. Try again.';

  @override
  String get buyerOrdersEmpty => 'Your demo orders will appear here.';

  @override
  String get sharedCheckoutError =>
      'Could not confirm your order. Refresh Profile to check your orders before trying again.';

  @override
  String get savedUpdateError => 'Could not update saved items. Try again.';

  @override
  String get createShop => 'Create shop';

  @override
  String get createProduct => 'Create product';

  @override
  String get shopNameField => 'Shop name';

  @override
  String get artisanNameField => 'Artisan name';

  @override
  String get productTitleEnField => 'Product name in English';

  @override
  String get productTitleHiField => 'Product name in Hindi';

  @override
  String get categoryField => 'Category';

  @override
  String get priceField => 'Price (₹)';

  @override
  String get stockField => 'Stock quantity';

  @override
  String get saveButton => 'Save';

  @override
  String get fieldRequired => 'Enter a value';

  @override
  String get invalidNumber => 'Enter a valid whole number';

  @override
  String get sellerSaveError => 'Could not save. Try again.';

  @override
  String get statusDraft => 'Draft';

  @override
  String get statusPending => 'Pending review';

  @override
  String get statusApproved => 'Approved';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusRemoved => 'Removed';

  @override
  String get statusSuspended => 'Suspended';

  @override
  String get emailField => 'Email';

  @override
  String get passwordField => 'Password';

  @override
  String get invalidEmail => 'Enter a valid email address';

  @override
  String get authError =>
      'Could not complete this request. Check your details and try again.';

  @override
  String get confirmEmail =>
      'Check your email to confirm your account, then sign in.';

  @override
  String get signIn => 'Sign in';

  @override
  String get signUp => 'Sign up';

  @override
  String get signOut => 'Sign out';

  @override
  String get continueInDemo => 'Continue in demo mode';

  @override
  String get useAccount => 'Use a Karigar account';

  @override
  String get appTitle => 'Karigar';

  @override
  String get welcomeHeadline => 'Made by hand.\nFound by heart.';

  @override
  String get welcomeSubtitle =>
      'Discover independent makers or give your craft a home.';

  @override
  String get exploreButton => 'I want to explore';

  @override
  String get sellButton => 'I want to sell';

  @override
  String get localDemoLabel => 'Demo data';

  @override
  String get languageLabel => 'Language';

  @override
  String get englishLabel => 'English';

  @override
  String get hindiLabel => 'हिन्दी';

  @override
  String get buyerTagline => 'The handmade market';

  @override
  String get navDiscover => 'Discover';

  @override
  String get navSaved => 'Saved';

  @override
  String get navProfile => 'Profile';

  @override
  String get demoShopperTitle => 'Demo shopper';

  @override
  String get demoShopperSubtitle =>
      'Explore the marketplace or open the sample shop’s studio.';

  @override
  String get openSellerStudio => 'Open Seller Studio';

  @override
  String get savedEmptyState => 'Save a product to find it here.';

  @override
  String get searchEmptyState => 'No matches. Try another search.';

  @override
  String get searchHint => 'Find something handmade';

  @override
  String get clearSearchTooltip => 'Clear search';

  @override
  String get voiceSearchTooltip => 'Search by voice';

  @override
  String get voiceSearchPromptHint => 'Try “show me diyas”';

  @override
  String get allCraftsFilter => 'All crafts';

  @override
  String get categoryPottery => 'Pottery';

  @override
  String get categoryTextiles => 'Textiles';

  @override
  String get categoryDecor => 'Home decor';

  @override
  String get heroBannerTitle => 'From the maker’s\nhands to yours.';

  @override
  String get exploreMarketHeading => 'Explore the market';

  @override
  String get removeFromSavedTooltip => 'Remove from saved';

  @override
  String get saveTooltip => 'Save';

  @override
  String get sampleListingNote => 'Sample listing for the marketplace demo.';

  @override
  String get demoCheckoutButton => 'Demo checkout';

  @override
  String get confirmDemoOrderTitle => 'Confirm demo order';

  @override
  String confirmDemoOrderBody(String title, String price) {
    return '$title · $price\nNo payment will be collected.';
  }

  @override
  String get cancelButton => 'Cancel';

  @override
  String get placeOrderButton => 'Place order';

  @override
  String get demoOrderPlaced => 'Demo order placed';

  @override
  String get orderSaveError => 'Could not save the order. Try again.';

  @override
  String get sellerStudioSubtitle => 'Seller Studio';

  @override
  String get askStudioTooltip => 'Ask the studio';

  @override
  String get sellerVoicePromptHint => 'Try “How many orders today?”';

  @override
  String get navHome => 'Home';

  @override
  String get navOrders => 'Orders';

  @override
  String get navShop => 'Shop';

  @override
  String get sellerGreeting => 'Hello, Lakshmi.';

  @override
  String get sampleShopLabel => 'Sample shop';

  @override
  String get askYourStudioHeading => 'Ask your studio';

  @override
  String get ordersTodayLabel => 'Orders today';

  @override
  String get demoSalesTodayLabel => 'Demo sales today';

  @override
  String get myProductsHeading => 'My products';

  @override
  String get demoOrdersHeading => 'Demo orders';

  @override
  String get sellerOrdersEmpty =>
      'Place a demo order from this shop in Buyer Mode to see it here.';

  @override
  String get samplePotteryDescription =>
      'Sample pottery shop in the local demo.';

  @override
  String get openMarketplaceButton => 'Open the marketplace';

  @override
  String get studioAssistantTitle => 'Studio assistant';

  @override
  String get doneButton => 'Done';

  @override
  String get speakOrTypeTitle => 'Speak or type';

  @override
  String get deviceSpeechNotice =>
      'Your device speech service processes microphone input.';

  @override
  String get stopListeningButton => 'Stop listening';

  @override
  String get useMicrophoneButton => 'Use microphone';

  @override
  String get speechUnavailableError =>
      'Speech is unavailable. Check your microphone permission and speech language, or type below.';

  @override
  String get continueButton => 'Continue';

  @override
  String sellerTodayOrdersReply(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count demo orders',
      one: '1 demo order',
    );
    return 'You received $_temp0 today.';
  }

  @override
  String get sellerUnknownIntentReply =>
      'Try asking for today’s order count or say “show orders”.';
}
