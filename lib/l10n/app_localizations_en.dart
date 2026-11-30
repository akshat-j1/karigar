// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String voiceMonthlyOrders(int count) {
    return 'You received $count demo orders this month.';
  }

  @override
  String get voicePeriodUnavailable =>
      'I can show current sales and order totals. Ask for today or this month.';

  @override
  String get voiceActionRefused =>
      'Saathi can’t delete shops, send money, approve sellers, or publish restricted listings.';

  @override
  String get voiceVerifyInStudio =>
      'Open Seller verification in your Studio profile to review and submit details.';

  @override
  String get voiceTopicSwitch =>
      'You have an open draft. Say “cancel” to discard it before starting another request.';

  @override
  String get voiceDailyQuota =>
      'You’ve reached today’s voice limit. Use the Studio controls or try again tomorrow.';

  @override
  String voiceMoneySummary(String received, String outstanding) {
    return 'Received this month: $received. Outstanding: $outstanding.';
  }

  @override
  String get voiceNoLowStock => 'No listings have low stock.';

  @override
  String get voiceNoTopProducts => 'No products sold this month.';

  @override
  String get sellerVerification => 'Seller verification';

  @override
  String get sellerCity => 'City';

  @override
  String get simulatedVerification =>
      'Simulated verification. Enter shop details only.';

  @override
  String get sampleIdPlaceholder =>
      'Optional sample ID photo placeholder. Leave identity documents out of this form.';

  @override
  String get submitVerification => 'Submit for review';

  @override
  String get productPhoto => 'Product photo';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get choosePhoto => 'Choose from gallery';

  @override
  String get uploadPhoto => 'Upload product photo';

  @override
  String get photoUnavailable =>
      'Could not prepare the photo. Try another image from the gallery.';

  @override
  String get photoTooDark => 'Try a little more light.';

  @override
  String get photoTooBright => 'Move away from direct light.';

  @override
  String get photoBlurry => 'Hold the phone steady and focus on the product.';

  @override
  String get photoTooSmall => 'Choose a larger photo.';

  @override
  String get photoFlat => 'Try a background with more contrast.';

  @override
  String get photoReady => 'Photo is ready to upload.';

  @override
  String get adminReviews => 'Admin review';

  @override
  String get reviewSellers => 'Seller queue';

  @override
  String get reviewProducts => 'Product queue';

  @override
  String get reviewApprove => 'Approve';

  @override
  String get reviewReject => 'Reject';

  @override
  String get reviewReason => 'Review reason';

  @override
  String get reviewEmpty => 'No pending reviews.';

  @override
  String get reviewError =>
      'Could not load or save reviews. Refresh and try again.';

  @override
  String get sellerOrderDetails => 'Order details';

  @override
  String get orderConfirmed => 'Confirmed';

  @override
  String get orderPacked => 'Packed';

  @override
  String get orderShipped => 'Shipped';

  @override
  String get orderDelivered => 'Delivered';

  @override
  String get orderCancelled => 'Cancelled';

  @override
  String get inventoryTitle => 'Inventory';

  @override
  String get editStock => 'Edit stock';

  @override
  String get earningsTitle => 'Simulated earnings';

  @override
  String get todayLabel => 'Today';

  @override
  String get sevenDaysLabel => 'Last 7 days';

  @override
  String get thirtyDaysLabel => 'Last 30 days';

  @override
  String get khataTitle => 'Demo khata';

  @override
  String get khataCustomer => 'Customer name';

  @override
  String get khataAmount => 'Amount (₹)';

  @override
  String get khataNote => 'Note';

  @override
  String get khataOwed => 'They owe';

  @override
  String get khataPaid => 'Paid';

  @override
  String get khataAdd => 'Add entry';

  @override
  String get khataMarkPaid => 'Mark paid';

  @override
  String get khataEmpty => 'No khata entries yet.';

  @override
  String get khataDisclaimer => 'Use sample names. No money moves.';

  @override
  String get toolsError => 'Could not complete the request. Try again.';

  @override
  String get openSellerTools => 'Seller tools';

  @override
  String get voiceCustomer => 'Customer name';

  @override
  String get voiceProduct => 'Product name';

  @override
  String get voiceAmount => 'Amount';

  @override
  String get voiceBusinessSaved => 'Saved.';

  @override
  String get voiceToolNotFound =>
      'Use the seller tools to check the product or ledger entry.';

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
  String get voiceTapToHear => 'Tap to hear';

  @override
  String get voicePlaybackUnavailable =>
      'Audio is unavailable. You can read the reply above.';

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
  String voiceMonthlySales(String amount) {
    return 'This month’s simulated sales are $amount.';
  }

  @override
  String get voiceDraftCancelled => 'Draft cancelled.';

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
  String get demoResetTitle => 'Reset recording demo';

  @override
  String get demoResetDescription =>
      'Start again as Meera. This clears the shops, listings, cart and orders created during this recording session.';

  @override
  String get demoJaipur => 'Jaipur';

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
  String get useMicrophoneButton => 'Mic';

  @override
  String get dictateKeyboardButton => 'Dictate with Wispr Flow';

  @override
  String get dictateInputHint =>
      'Speak with Wispr Flow or type in Hindi, Hinglish, or English';

  @override
  String get autoSendOnPauseLabel => 'Auto-send after dictation pause';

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

  @override
  String get cartTooltip => 'Cart';

  @override
  String get cartTitle => 'Your cart';

  @override
  String cartItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get addToCartButton => 'Add to cart';

  @override
  String get addedToCart => 'Added to cart.';

  @override
  String get viewCartButton => 'View cart';

  @override
  String inCartCount(int count) {
    return '$count in cart';
  }

  @override
  String get outOfStockLabel => 'Out of stock';

  @override
  String get cartStockLimitReached =>
      'Maximum available stock is already in your cart.';

  @override
  String get emptyCartMessage =>
      'Your cart is empty. Explore handmade crafts to add items.';

  @override
  String get browseMarketButton => 'Browse market';

  @override
  String get clearCartButton => 'Clear cart';

  @override
  String get decreaseQuantityTooltip => 'Decrease quantity';

  @override
  String get increaseQuantityTooltip => 'Increase quantity';

  @override
  String get removeFromCartTooltip => 'Remove item';

  @override
  String get shopSubtotalLabel => 'Shop subtotal';

  @override
  String get subtotalLabel => 'Subtotal';

  @override
  String separateShopOrdersNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count separate orders',
      one: '1 order',
    );
    return 'Orders by shop ($_temp0)';
  }

  @override
  String get demoCheckoutNotice => 'Demo checkout — no real payment collected';

  @override
  String get checkoutAllShopsButton => 'Place demo orders';

  @override
  String get retryRemainingShopsButton => 'Retry remaining shops';

  @override
  String get checkoutCompleteTitle => 'Orders placed';

  @override
  String get checkoutPartialTitle => 'Some shop orders need attention';

  @override
  String get checkoutPartialHint =>
      'Completed shop orders were removed from your cart and will not be ordered again on retry.';

  @override
  String checkoutShopFailed(String shop) {
    return 'Could not complete order for $shop. Check stock or try again.';
  }

  @override
  String get orderReceiptTitle => 'Order receipt';

  @override
  String get orderReferenceLabel => 'Order reference';

  @override
  String get orderStatusLabel => 'Status';

  @override
  String get orderPaymentLabel => 'Payment';

  @override
  String get demoPaymentSimulated => 'Demo payment — no real money collected';

  @override
  String get buyerOrdersHeading => 'Order history';

  @override
  String get continueShoppingButton => 'Continue shopping';

  @override
  String get previousPhotoTooltip => 'Previous photo';

  @override
  String get nextPhotoTooltip => 'Next photo';

  @override
  String inStockCount(int count) {
    return 'In stock ($count available)';
  }

  @override
  String lowStockCount(int count) {
    return 'Only $count left';
  }

  @override
  String get craftStoryHeading => 'Craft story';

  @override
  String artisanByLabel(String name) {
    return 'Artisan: $name';
  }

  @override
  String get visitShopButton => 'Visit shop';

  @override
  String get shopNotAvailable =>
      'This shop storefront is not publicly available.';

  @override
  String get loadingShopLabel => 'Loading storefront...';

  @override
  String get shopProductsHeading => 'Available crafts';

  @override
  String get shopProductsEmpty =>
      'No approved crafts in stock from this studio right now.';

  @override
  String get artisanStudiosHeading => 'Artisan studios';

  @override
  String get clearFiltersButton => 'Clear filters';

  @override
  String get retryButton => 'Retry';

  @override
  String get followShopButton => 'Follow';

  @override
  String get followingShopButton => 'Following';

  @override
  String followersCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count followers',
      one: '1 follower',
    );
    return '$_temp0';
  }

  @override
  String get artisanStoriesHeading => 'Artisan stories';

  @override
  String get followingFilterLabel => 'Following';

  @override
  String get shopStoriesHeading => 'Studio stories';

  @override
  String get shopStoriesEmpty => 'No studio stories shared yet.';

  @override
  String get followingEmptyState =>
      'Follow artisan shops to see their stories and crafts here.';

  @override
  String get viewLinkedCraftButton => 'View craft';

  @override
  String get signInToFollowMessage => 'Please sign in to follow artisans.';

  @override
  String followedShopFeedback(String shop) {
    return 'Following $shop.';
  }

  @override
  String unfollowedShopFeedback(String shop) {
    return 'Unfollowed $shop.';
  }

  @override
  String cartButtonSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Open cart, $count items',
      one: 'Open cart, 1 item',
      zero: 'Open cart',
    );
    return '$_temp0';
  }

  @override
  String productPhotoSemantics(String title, int current, int total) {
    return '$title, photo $current of $total';
  }

  @override
  String visitShopSemantics(String shop) {
    return 'Open artisan shop $shop';
  }

  @override
  String get itemUnavailableError =>
      'This craft is currently unavailable or out of stock.';

  @override
  String get signInRequiredError => 'Please sign in to continue.';

  @override
  String get voiceUnsupportedLanguageNotice =>
      'Microphone speech input is not available for this language yet. You can type your command below.';

  @override
  String get editProductTitle => 'Edit product';

  @override
  String get deleteDraftButton => 'Delete draft';

  @override
  String get deleteDraftConfirmTitle => 'Delete unpublished product?';

  @override
  String get deleteDraftConfirmBody =>
      'This removes the draft listing. Published or ordered products cannot be deleted.';

  @override
  String get editShopTitle => 'Shop settings';

  @override
  String get shopDescriptionEnField => 'Shop description (English)';

  @override
  String get shopDescriptionHiField => 'Shop description (Hindi)';

  @override
  String get shopStateField => 'State';

  @override
  String get verificationLockedNote =>
      'Shop name, artisan name, and city stay locked while verification is pending review or approved.';

  @override
  String get verificationNotSubmittedDetail =>
      'Submit your shop city and craft category so an admin can review your studio.';

  @override
  String get verificationPendingDetail =>
      'Your verification is waiting for admin review. Approved listings become public once both shop and product pass review.';

  @override
  String get verificationApprovedDetail =>
      'Your studio is verified. Any approved product with stock is visible to buyers.';

  @override
  String get verificationRejectedDetail =>
      'Verification needs changes. Review the reason below and resubmit your shop details.';

  @override
  String get verificationSuspendedDetail =>
      'Your studio is currently paused from public listings. Contact support or review admin notes.';

  @override
  String khataReceivedTotal(String amount) {
    return 'Received: $amount';
  }

  @override
  String khataOutstandingTotal(String amount) {
    return 'Outstanding: $amount';
  }

  @override
  String khataCustomerFilter(String name) {
    return 'Showing entries for $name';
  }

  @override
  String get todayOrdersFilterActive => 'Showing today’s orders';

  @override
  String get showAllOrdersButton => 'Show all orders';

  @override
  String get productsEmptySaathi =>
      'No products yet. Add your first craft or ask Saathi to create one.';

  @override
  String get ordersEmptySaathi =>
      'No orders yet. Ask Saathi for today’s summary or check back after a buyer orders.';

  @override
  String get inventoryEmptySaathi =>
      'Add a product first to manage stock here, or ask Saathi to add one.';

  @override
  String get saathiLabel => 'Saathi';

  @override
  String get saathiStateIdle => 'Ready';

  @override
  String get saathiStateListening => 'Listening';

  @override
  String get saathiStateThinking => 'Thinking';

  @override
  String get saathiStateSpeaking => 'Speaking';

  @override
  String get saathiTourTitle => 'Welcome to Saathi';

  @override
  String get saathiTourStep1 =>
      '1. Tap Saathi on any seller screen to speak or type with Wispr Flow / keyboard.';

  @override
  String get saathiTourStep2 =>
      '2. Every price, stock, khata, or order update asks you to review and confirm first.';

  @override
  String get saathiTourStep3 =>
      '3. Say “help” or “go back” anytime if you feel lost.';

  @override
  String get skipTourButton => 'Skip';

  @override
  String get nextStepButton => 'Next';

  @override
  String get saathiHelpTitle => 'What Saathi can do here';

  @override
  String get saathiUnknownWithOptions =>
      'I can’t do that yet, but here’s what I can help with on this screen:';

  @override
  String get saathiGoBackLabel => 'Go back';

  @override
  String get orderTransitionSaved => 'Order status updated.';

  @override
  String get voiceOrderRef => 'Order';

  @override
  String get voiceNextStatus => 'New status';

  @override
  String get tipGotItButton => 'Got it';

  @override
  String get tipExplainButton => 'Explain';

  @override
  String get hideTipsLabel => 'Hide tips';

  @override
  String get tipHelpTooltip => 'Help for this step';

  @override
  String get tipCreateShopTitle => 'Step: Create your shop';

  @override
  String get tipCreateShopBody =>
      'Tell Saathi your shop name and city to get started.';

  @override
  String get tipCreateShopExplain =>
      'Say your shop name, city, and what you craft. Saathi will fill the details and ask you to confirm before creating your shop.';

  @override
  String get tipCreateShopExample =>
      'Say: \'Meri nayi dukaan banani hai, Meera Pottery, Jaipur\'';

  @override
  String get tipAddProductTitle => 'Step: Add your first product';

  @override
  String get tipAddProductBody =>
      'Tap the mic once and describe what you want to sell.';

  @override
  String get tipAddProductExplain =>
      'Speak the product name, price, category, and stock count. You can change any detail before you confirm.';

  @override
  String get tipAddProductExample =>
      'Say: \'Naya product add karo, kaali mitti ka kulhad\'';

  @override
  String get tipOrdersTitle => 'Step: Manage orders';

  @override
  String get tipOrdersBody =>
      'Filter today’s orders or update order status by voice.';

  @override
  String get tipOrdersExplain =>
      'Tap an order card or tell Saathi the order reference and status. Stock restores automatically if you cancel.';

  @override
  String get tipOrdersExample => 'Say: \'Aaj ke order dikhao\'';

  @override
  String get tipShopTitle => 'Step: Shop settings & tools';

  @override
  String get tipShopBody =>
      'Check verification status, edit shop details, or open Business Tools.';

  @override
  String get tipShopExplain =>
      'Here you can check shop approval, edit descriptions, manage stock and khata, or toggle spoken replies and tips.';

  @override
  String get tipShopExample => 'Say: \'Meri dukaan approve hui kya?\'';

  @override
  String get tipVoiceTitle => 'Step: Run daily updates by voice';

  @override
  String get tipVoiceBody =>
      'Ask Saathi about sales, low stock, prices, or khata anytime.';

  @override
  String get tipVoiceExplain =>
      'Every price, stock, khata, or order update asks you to confirm first. Say \'help\' or \'go back\' anytime.';

  @override
  String get tipVoiceExample =>
      'Say: \'Is kulhad ki keemat 250 rupaye kar do\'';

  @override
  String get voiceChangeButton => 'Change';

  @override
  String get saathiSummaryHeading => 'Summary';

  @override
  String get saathiTapStepHint => 'Tap any step to correct';

  @override
  String get saathiListeningLoopHint =>
      'Listening continuously — say \'bas\' to stop';
}
