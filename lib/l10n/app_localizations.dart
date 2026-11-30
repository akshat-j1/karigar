import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_mr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('mr'),
  ];

  /// No description provided for @voiceMonthlyOrders.
  ///
  /// In en, this message translates to:
  /// **'You received {count} demo orders this month.'**
  String voiceMonthlyOrders(int count);

  /// No description provided for @voicePeriodUnavailable.
  ///
  /// In en, this message translates to:
  /// **'I can show current sales and order totals. Ask for today or this month.'**
  String get voicePeriodUnavailable;

  /// No description provided for @voiceActionRefused.
  ///
  /// In en, this message translates to:
  /// **'Saathi can’t delete shops, send money, approve sellers, or publish restricted listings.'**
  String get voiceActionRefused;

  /// No description provided for @voiceVerifyInStudio.
  ///
  /// In en, this message translates to:
  /// **'Open Seller verification in your Studio profile to review and submit details.'**
  String get voiceVerifyInStudio;

  /// No description provided for @voiceTopicSwitch.
  ///
  /// In en, this message translates to:
  /// **'You have an open draft. Say “cancel” to discard it before starting another request.'**
  String get voiceTopicSwitch;

  /// No description provided for @voiceDailyQuota.
  ///
  /// In en, this message translates to:
  /// **'You’ve reached today’s voice limit. Use the Studio controls or try again tomorrow.'**
  String get voiceDailyQuota;

  /// No description provided for @voiceMoneySummary.
  ///
  /// In en, this message translates to:
  /// **'Received this month: {received}. Outstanding: {outstanding}.'**
  String voiceMoneySummary(String received, String outstanding);

  /// No description provided for @voiceNoLowStock.
  ///
  /// In en, this message translates to:
  /// **'No listings have low stock.'**
  String get voiceNoLowStock;

  /// No description provided for @voiceNoTopProducts.
  ///
  /// In en, this message translates to:
  /// **'No products sold this month.'**
  String get voiceNoTopProducts;

  /// No description provided for @sellerVerification.
  ///
  /// In en, this message translates to:
  /// **'Seller verification'**
  String get sellerVerification;

  /// No description provided for @sellerCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get sellerCity;

  /// No description provided for @simulatedVerification.
  ///
  /// In en, this message translates to:
  /// **'Simulated verification. Enter shop details only.'**
  String get simulatedVerification;

  /// No description provided for @sampleIdPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Optional sample ID photo placeholder. Leave identity documents out of this form.'**
  String get sampleIdPlaceholder;

  /// No description provided for @submitVerification.
  ///
  /// In en, this message translates to:
  /// **'Submit for review'**
  String get submitVerification;

  /// No description provided for @productPhoto.
  ///
  /// In en, this message translates to:
  /// **'Product photo'**
  String get productPhoto;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// No description provided for @choosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get choosePhoto;

  /// No description provided for @uploadPhoto.
  ///
  /// In en, this message translates to:
  /// **'Upload product photo'**
  String get uploadPhoto;

  /// No description provided for @photoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare the photo. Try another image from the gallery.'**
  String get photoUnavailable;

  /// No description provided for @photoTooDark.
  ///
  /// In en, this message translates to:
  /// **'Try a little more light.'**
  String get photoTooDark;

  /// No description provided for @photoTooBright.
  ///
  /// In en, this message translates to:
  /// **'Move away from direct light.'**
  String get photoTooBright;

  /// No description provided for @photoBlurry.
  ///
  /// In en, this message translates to:
  /// **'Hold the phone steady and focus on the product.'**
  String get photoBlurry;

  /// No description provided for @photoTooSmall.
  ///
  /// In en, this message translates to:
  /// **'Choose a larger photo.'**
  String get photoTooSmall;

  /// No description provided for @photoFlat.
  ///
  /// In en, this message translates to:
  /// **'Try a background with more contrast.'**
  String get photoFlat;

  /// No description provided for @photoReady.
  ///
  /// In en, this message translates to:
  /// **'Photo is ready to upload.'**
  String get photoReady;

  /// No description provided for @adminReviews.
  ///
  /// In en, this message translates to:
  /// **'Admin review'**
  String get adminReviews;

  /// No description provided for @reviewSellers.
  ///
  /// In en, this message translates to:
  /// **'Seller queue'**
  String get reviewSellers;

  /// No description provided for @reviewProducts.
  ///
  /// In en, this message translates to:
  /// **'Product queue'**
  String get reviewProducts;

  /// No description provided for @reviewApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get reviewApprove;

  /// No description provided for @reviewReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reviewReject;

  /// No description provided for @reviewReason.
  ///
  /// In en, this message translates to:
  /// **'Review reason'**
  String get reviewReason;

  /// No description provided for @reviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'No pending reviews.'**
  String get reviewEmpty;

  /// No description provided for @reviewError.
  ///
  /// In en, this message translates to:
  /// **'Could not load or save reviews. Refresh and try again.'**
  String get reviewError;

  /// No description provided for @sellerOrderDetails.
  ///
  /// In en, this message translates to:
  /// **'Order details'**
  String get sellerOrderDetails;

  /// No description provided for @orderConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get orderConfirmed;

  /// No description provided for @orderPacked.
  ///
  /// In en, this message translates to:
  /// **'Packed'**
  String get orderPacked;

  /// No description provided for @orderShipped.
  ///
  /// In en, this message translates to:
  /// **'Shipped'**
  String get orderShipped;

  /// No description provided for @orderDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get orderDelivered;

  /// No description provided for @orderCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get orderCancelled;

  /// No description provided for @inventoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get inventoryTitle;

  /// No description provided for @editStock.
  ///
  /// In en, this message translates to:
  /// **'Edit stock'**
  String get editStock;

  /// No description provided for @earningsTitle.
  ///
  /// In en, this message translates to:
  /// **'Simulated earnings'**
  String get earningsTitle;

  /// No description provided for @todayLabel.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayLabel;

  /// No description provided for @sevenDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get sevenDaysLabel;

  /// No description provided for @thirtyDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get thirtyDaysLabel;

  /// No description provided for @khataTitle.
  ///
  /// In en, this message translates to:
  /// **'Demo khata'**
  String get khataTitle;

  /// No description provided for @khataCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer name'**
  String get khataCustomer;

  /// No description provided for @khataAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount (₹)'**
  String get khataAmount;

  /// No description provided for @khataNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get khataNote;

  /// No description provided for @khataOwed.
  ///
  /// In en, this message translates to:
  /// **'They owe'**
  String get khataOwed;

  /// No description provided for @khataPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get khataPaid;

  /// No description provided for @khataAdd.
  ///
  /// In en, this message translates to:
  /// **'Add entry'**
  String get khataAdd;

  /// No description provided for @khataMarkPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark paid'**
  String get khataMarkPaid;

  /// No description provided for @khataEmpty.
  ///
  /// In en, this message translates to:
  /// **'No khata entries yet.'**
  String get khataEmpty;

  /// No description provided for @khataDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Use sample names. No money moves.'**
  String get khataDisclaimer;

  /// No description provided for @toolsError.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the request. Try again.'**
  String get toolsError;

  /// No description provided for @openSellerTools.
  ///
  /// In en, this message translates to:
  /// **'Seller tools'**
  String get openSellerTools;

  /// No description provided for @voiceCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer name'**
  String get voiceCustomer;

  /// No description provided for @voiceProduct.
  ///
  /// In en, this message translates to:
  /// **'Product name'**
  String get voiceProduct;

  /// No description provided for @voiceAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get voiceAmount;

  /// No description provided for @voiceBusinessSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get voiceBusinessSaved;

  /// No description provided for @voiceToolNotFound.
  ///
  /// In en, this message translates to:
  /// **'Use the seller tools to check the product or ledger entry.'**
  String get voiceToolNotFound;

  /// No description provided for @voiceProviderNotice.
  ///
  /// In en, this message translates to:
  /// **'Speech uses the configured transcription service when available. You can always type.'**
  String get voiceProviderNotice;

  /// No description provided for @voiceName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get voiceName;

  /// No description provided for @voiceDescription.
  ///
  /// In en, this message translates to:
  /// **'Short description'**
  String get voiceDescription;

  /// No description provided for @voiceTranscript.
  ///
  /// In en, this message translates to:
  /// **'Transcript'**
  String get voiceTranscript;

  /// No description provided for @voiceReview.
  ///
  /// In en, this message translates to:
  /// **'Review voice action'**
  String get voiceReview;

  /// No description provided for @voiceSpeakCorrection.
  ///
  /// In en, this message translates to:
  /// **'Speak a correction'**
  String get voiceSpeakCorrection;

  /// No description provided for @voiceConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm and save'**
  String get voiceConfirm;

  /// No description provided for @voiceReviewChanges.
  ///
  /// In en, this message translates to:
  /// **'Review changes'**
  String get voiceReviewChanges;

  /// No description provided for @voiceSimpleMode.
  ///
  /// In en, this message translates to:
  /// **'Simple mode'**
  String get voiceSimpleMode;

  /// No description provided for @voiceTryTyped.
  ///
  /// In en, this message translates to:
  /// **'Voice could not save this action. Use the typed shop or product form.'**
  String get voiceTryTyped;

  /// No description provided for @voiceSavedForReview.
  ///
  /// In en, this message translates to:
  /// **'Saved for review.'**
  String get voiceSavedForReview;

  /// No description provided for @voiceCreateShopFirst.
  ///
  /// In en, this message translates to:
  /// **'Create a shop before adding a product.'**
  String get voiceCreateShopFirst;

  /// No description provided for @voiceSpokenReplies.
  ///
  /// In en, this message translates to:
  /// **'Read replies aloud'**
  String get voiceSpokenReplies;

  /// No description provided for @voiceTapToHear.
  ///
  /// In en, this message translates to:
  /// **'Tap to hear'**
  String get voiceTapToHear;

  /// No description provided for @voicePlaybackUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Audio is unavailable. You can read the reply above.'**
  String get voicePlaybackUnavailable;

  /// No description provided for @voiceHandsFree.
  ///
  /// In en, this message translates to:
  /// **'Hands-free listening'**
  String get voiceHandsFree;

  /// No description provided for @voiceClarify.
  ///
  /// In en, this message translates to:
  /// **'What is the {field}?'**
  String voiceClarify(String field);

  /// No description provided for @voiceEarnings.
  ///
  /// In en, this message translates to:
  /// **'Today’s simulated sales are {amount}.'**
  String voiceEarnings(String amount);

  /// No description provided for @voiceMonthlySales.
  ///
  /// In en, this message translates to:
  /// **'This month’s simulated sales are {amount}.'**
  String voiceMonthlySales(String amount);

  /// No description provided for @voiceDraftCancelled.
  ///
  /// In en, this message translates to:
  /// **'Draft cancelled.'**
  String get voiceDraftCancelled;

  /// No description provided for @refreshButton.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refreshButton;

  /// No description provided for @refreshError.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh shared data. Try again.'**
  String get refreshError;

  /// No description provided for @buyerOrdersEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your demo orders will appear here.'**
  String get buyerOrdersEmpty;

  /// No description provided for @sharedCheckoutError.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm your order. Refresh Profile to check your orders before trying again.'**
  String get sharedCheckoutError;

  /// No description provided for @savedUpdateError.
  ///
  /// In en, this message translates to:
  /// **'Could not update saved items. Try again.'**
  String get savedUpdateError;

  /// No description provided for @createShop.
  ///
  /// In en, this message translates to:
  /// **'Create shop'**
  String get createShop;

  /// No description provided for @createProduct.
  ///
  /// In en, this message translates to:
  /// **'Create product'**
  String get createProduct;

  /// No description provided for @shopNameField.
  ///
  /// In en, this message translates to:
  /// **'Shop name'**
  String get shopNameField;

  /// No description provided for @artisanNameField.
  ///
  /// In en, this message translates to:
  /// **'Artisan name'**
  String get artisanNameField;

  /// No description provided for @productTitleEnField.
  ///
  /// In en, this message translates to:
  /// **'Product name in English'**
  String get productTitleEnField;

  /// No description provided for @productTitleHiField.
  ///
  /// In en, this message translates to:
  /// **'Product name in Hindi'**
  String get productTitleHiField;

  /// No description provided for @categoryField.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryField;

  /// No description provided for @priceField.
  ///
  /// In en, this message translates to:
  /// **'Price (₹)'**
  String get priceField;

  /// No description provided for @stockField.
  ///
  /// In en, this message translates to:
  /// **'Stock quantity'**
  String get stockField;

  /// No description provided for @saveButton.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveButton;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a value'**
  String get fieldRequired;

  /// No description provided for @invalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid whole number'**
  String get invalidNumber;

  /// No description provided for @sellerSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Try again.'**
  String get sellerSaveError;

  /// No description provided for @statusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get statusDraft;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending review'**
  String get statusPending;

  /// No description provided for @statusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get statusApproved;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// No description provided for @statusRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get statusRemoved;

  /// No description provided for @statusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get statusSuspended;

  /// No description provided for @emailField.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailField;

  /// No description provided for @passwordField.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordField;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get invalidEmail;

  /// No description provided for @authError.
  ///
  /// In en, this message translates to:
  /// **'Could not complete this request. Check your details and try again.'**
  String get authError;

  /// No description provided for @confirmEmail.
  ///
  /// In en, this message translates to:
  /// **'Check your email to confirm your account, then sign in.'**
  String get confirmEmail;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get signUp;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @continueInDemo.
  ///
  /// In en, this message translates to:
  /// **'Continue in demo mode'**
  String get continueInDemo;

  /// No description provided for @demoResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset recording demo'**
  String get demoResetTitle;

  /// No description provided for @demoResetDescription.
  ///
  /// In en, this message translates to:
  /// **'Start again as Meera. This clears the shops, listings, cart and orders created during this recording session.'**
  String get demoResetDescription;

  /// No description provided for @demoJaipur.
  ///
  /// In en, this message translates to:
  /// **'Jaipur'**
  String get demoJaipur;

  /// No description provided for @useAccount.
  ///
  /// In en, this message translates to:
  /// **'Use a Karigar account'**
  String get useAccount;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Karigar'**
  String get appTitle;

  /// No description provided for @welcomeHeadline.
  ///
  /// In en, this message translates to:
  /// **'Made by hand.\nFound by heart.'**
  String get welcomeHeadline;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Discover independent makers or give your craft a home.'**
  String get welcomeSubtitle;

  /// No description provided for @exploreButton.
  ///
  /// In en, this message translates to:
  /// **'I want to explore'**
  String get exploreButton;

  /// No description provided for @sellButton.
  ///
  /// In en, this message translates to:
  /// **'I want to sell'**
  String get sellButton;

  /// No description provided for @localDemoLabel.
  ///
  /// In en, this message translates to:
  /// **'Demo data'**
  String get localDemoLabel;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @englishLabel.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get englishLabel;

  /// No description provided for @hindiLabel.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी'**
  String get hindiLabel;

  /// No description provided for @buyerTagline.
  ///
  /// In en, this message translates to:
  /// **'The handmade market'**
  String get buyerTagline;

  /// No description provided for @navDiscover.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get navDiscover;

  /// No description provided for @navSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get navSaved;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @demoShopperTitle.
  ///
  /// In en, this message translates to:
  /// **'Demo shopper'**
  String get demoShopperTitle;

  /// No description provided for @demoShopperSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Explore the marketplace or open the sample shop’s studio.'**
  String get demoShopperSubtitle;

  /// No description provided for @openSellerStudio.
  ///
  /// In en, this message translates to:
  /// **'Open Seller Studio'**
  String get openSellerStudio;

  /// No description provided for @savedEmptyState.
  ///
  /// In en, this message translates to:
  /// **'Save a product to find it here.'**
  String get savedEmptyState;

  /// No description provided for @searchEmptyState.
  ///
  /// In en, this message translates to:
  /// **'No matches. Try another search.'**
  String get searchEmptyState;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Find something handmade'**
  String get searchHint;

  /// No description provided for @clearSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearchTooltip;

  /// No description provided for @voiceSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search by voice'**
  String get voiceSearchTooltip;

  /// No description provided for @voiceSearchPromptHint.
  ///
  /// In en, this message translates to:
  /// **'Try “show me diyas”'**
  String get voiceSearchPromptHint;

  /// No description provided for @allCraftsFilter.
  ///
  /// In en, this message translates to:
  /// **'All crafts'**
  String get allCraftsFilter;

  /// No description provided for @categoryPottery.
  ///
  /// In en, this message translates to:
  /// **'Pottery'**
  String get categoryPottery;

  /// No description provided for @categoryTextiles.
  ///
  /// In en, this message translates to:
  /// **'Textiles'**
  String get categoryTextiles;

  /// No description provided for @categoryDecor.
  ///
  /// In en, this message translates to:
  /// **'Home decor'**
  String get categoryDecor;

  /// No description provided for @heroBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'From the maker’s\nhands to yours.'**
  String get heroBannerTitle;

  /// No description provided for @exploreMarketHeading.
  ///
  /// In en, this message translates to:
  /// **'Explore the market'**
  String get exploreMarketHeading;

  /// No description provided for @removeFromSavedTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove from saved'**
  String get removeFromSavedTooltip;

  /// No description provided for @saveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveTooltip;

  /// No description provided for @sampleListingNote.
  ///
  /// In en, this message translates to:
  /// **'Sample listing for the marketplace demo.'**
  String get sampleListingNote;

  /// No description provided for @demoCheckoutButton.
  ///
  /// In en, this message translates to:
  /// **'Demo checkout'**
  String get demoCheckoutButton;

  /// No description provided for @confirmDemoOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm demo order'**
  String get confirmDemoOrderTitle;

  /// No description provided for @confirmDemoOrderBody.
  ///
  /// In en, this message translates to:
  /// **'{title} · {price}\nNo payment will be collected.'**
  String confirmDemoOrderBody(String title, String price);

  /// No description provided for @cancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelButton;

  /// No description provided for @placeOrderButton.
  ///
  /// In en, this message translates to:
  /// **'Place order'**
  String get placeOrderButton;

  /// No description provided for @demoOrderPlaced.
  ///
  /// In en, this message translates to:
  /// **'Demo order placed'**
  String get demoOrderPlaced;

  /// No description provided for @orderSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save the order. Try again.'**
  String get orderSaveError;

  /// No description provided for @sellerStudioSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Seller Studio'**
  String get sellerStudioSubtitle;

  /// No description provided for @askStudioTooltip.
  ///
  /// In en, this message translates to:
  /// **'Ask the studio'**
  String get askStudioTooltip;

  /// No description provided for @sellerVoicePromptHint.
  ///
  /// In en, this message translates to:
  /// **'Try “How many orders today?”'**
  String get sellerVoicePromptHint;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get navOrders;

  /// No description provided for @navShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get navShop;

  /// No description provided for @sellerGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello, Lakshmi.'**
  String get sellerGreeting;

  /// No description provided for @sampleShopLabel.
  ///
  /// In en, this message translates to:
  /// **'Sample shop'**
  String get sampleShopLabel;

  /// No description provided for @askYourStudioHeading.
  ///
  /// In en, this message translates to:
  /// **'Ask your studio'**
  String get askYourStudioHeading;

  /// No description provided for @ordersTodayLabel.
  ///
  /// In en, this message translates to:
  /// **'Orders today'**
  String get ordersTodayLabel;

  /// No description provided for @demoSalesTodayLabel.
  ///
  /// In en, this message translates to:
  /// **'Demo sales today'**
  String get demoSalesTodayLabel;

  /// No description provided for @myProductsHeading.
  ///
  /// In en, this message translates to:
  /// **'My products'**
  String get myProductsHeading;

  /// No description provided for @demoOrdersHeading.
  ///
  /// In en, this message translates to:
  /// **'Demo orders'**
  String get demoOrdersHeading;

  /// No description provided for @sellerOrdersEmpty.
  ///
  /// In en, this message translates to:
  /// **'Place a demo order from this shop in Buyer Mode to see it here.'**
  String get sellerOrdersEmpty;

  /// No description provided for @samplePotteryDescription.
  ///
  /// In en, this message translates to:
  /// **'Sample pottery shop in the local demo.'**
  String get samplePotteryDescription;

  /// No description provided for @openMarketplaceButton.
  ///
  /// In en, this message translates to:
  /// **'Open the marketplace'**
  String get openMarketplaceButton;

  /// No description provided for @studioAssistantTitle.
  ///
  /// In en, this message translates to:
  /// **'Studio assistant'**
  String get studioAssistantTitle;

  /// No description provided for @doneButton.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneButton;

  /// No description provided for @speakOrTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Speak or type'**
  String get speakOrTypeTitle;

  /// No description provided for @deviceSpeechNotice.
  ///
  /// In en, this message translates to:
  /// **'Your device speech service processes microphone input.'**
  String get deviceSpeechNotice;

  /// No description provided for @stopListeningButton.
  ///
  /// In en, this message translates to:
  /// **'Stop listening'**
  String get stopListeningButton;

  /// No description provided for @useMicrophoneButton.
  ///
  /// In en, this message translates to:
  /// **'Mic'**
  String get useMicrophoneButton;

  /// No description provided for @dictateKeyboardButton.
  ///
  /// In en, this message translates to:
  /// **'Dictate with Wispr Flow'**
  String get dictateKeyboardButton;

  /// No description provided for @dictateInputHint.
  ///
  /// In en, this message translates to:
  /// **'Speak with Wispr Flow or type in Hindi, Hinglish, or English'**
  String get dictateInputHint;

  /// No description provided for @autoSendOnPauseLabel.
  ///
  /// In en, this message translates to:
  /// **'Auto-send after dictation pause'**
  String get autoSendOnPauseLabel;

  /// No description provided for @speechUnavailableError.
  ///
  /// In en, this message translates to:
  /// **'Speech is unavailable. Check your microphone permission and speech language, or type below.'**
  String get speechUnavailableError;

  /// No description provided for @continueButton.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// No description provided for @sellerTodayOrdersReply.
  ///
  /// In en, this message translates to:
  /// **'You received {count, plural, =1{1 demo order} other{{count} demo orders}} today.'**
  String sellerTodayOrdersReply(int count);

  /// No description provided for @sellerUnknownIntentReply.
  ///
  /// In en, this message translates to:
  /// **'Try asking for today’s order count or say “show orders”.'**
  String get sellerUnknownIntentReply;

  /// No description provided for @cartTooltip.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cartTooltip;

  /// No description provided for @cartTitle.
  ///
  /// In en, this message translates to:
  /// **'Your cart'**
  String get cartTitle;

  /// No description provided for @cartItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String cartItemCount(int count);

  /// No description provided for @addToCartButton.
  ///
  /// In en, this message translates to:
  /// **'Add to cart'**
  String get addToCartButton;

  /// No description provided for @addedToCart.
  ///
  /// In en, this message translates to:
  /// **'Added to cart.'**
  String get addedToCart;

  /// No description provided for @viewCartButton.
  ///
  /// In en, this message translates to:
  /// **'View cart'**
  String get viewCartButton;

  /// No description provided for @inCartCount.
  ///
  /// In en, this message translates to:
  /// **'{count} in cart'**
  String inCartCount(int count);

  /// No description provided for @outOfStockLabel.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outOfStockLabel;

  /// No description provided for @cartStockLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Maximum available stock is already in your cart.'**
  String get cartStockLimitReached;

  /// No description provided for @emptyCartMessage.
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty. Explore handmade crafts to add items.'**
  String get emptyCartMessage;

  /// No description provided for @browseMarketButton.
  ///
  /// In en, this message translates to:
  /// **'Browse market'**
  String get browseMarketButton;

  /// No description provided for @clearCartButton.
  ///
  /// In en, this message translates to:
  /// **'Clear cart'**
  String get clearCartButton;

  /// No description provided for @decreaseQuantityTooltip.
  ///
  /// In en, this message translates to:
  /// **'Decrease quantity'**
  String get decreaseQuantityTooltip;

  /// No description provided for @increaseQuantityTooltip.
  ///
  /// In en, this message translates to:
  /// **'Increase quantity'**
  String get increaseQuantityTooltip;

  /// No description provided for @removeFromCartTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove item'**
  String get removeFromCartTooltip;

  /// No description provided for @shopSubtotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Shop subtotal'**
  String get shopSubtotalLabel;

  /// No description provided for @subtotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotalLabel;

  /// No description provided for @separateShopOrdersNote.
  ///
  /// In en, this message translates to:
  /// **'Orders by shop ({count, plural, =1{1 order} other{{count} separate orders}})'**
  String separateShopOrdersNote(int count);

  /// No description provided for @demoCheckoutNotice.
  ///
  /// In en, this message translates to:
  /// **'Demo checkout — no real payment collected'**
  String get demoCheckoutNotice;

  /// No description provided for @checkoutAllShopsButton.
  ///
  /// In en, this message translates to:
  /// **'Place demo orders'**
  String get checkoutAllShopsButton;

  /// No description provided for @retryRemainingShopsButton.
  ///
  /// In en, this message translates to:
  /// **'Retry remaining shops'**
  String get retryRemainingShopsButton;

  /// No description provided for @checkoutCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Orders placed'**
  String get checkoutCompleteTitle;

  /// No description provided for @checkoutPartialTitle.
  ///
  /// In en, this message translates to:
  /// **'Some shop orders need attention'**
  String get checkoutPartialTitle;

  /// No description provided for @checkoutPartialHint.
  ///
  /// In en, this message translates to:
  /// **'Completed shop orders were removed from your cart and will not be ordered again on retry.'**
  String get checkoutPartialHint;

  /// No description provided for @checkoutShopFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete order for {shop}. Check stock or try again.'**
  String checkoutShopFailed(String shop);

  /// No description provided for @orderReceiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Order receipt'**
  String get orderReceiptTitle;

  /// No description provided for @orderReferenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Order reference'**
  String get orderReferenceLabel;

  /// No description provided for @orderStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get orderStatusLabel;

  /// No description provided for @orderPaymentLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get orderPaymentLabel;

  /// No description provided for @demoPaymentSimulated.
  ///
  /// In en, this message translates to:
  /// **'Demo payment — no real money collected'**
  String get demoPaymentSimulated;

  /// No description provided for @buyerOrdersHeading.
  ///
  /// In en, this message translates to:
  /// **'Order history'**
  String get buyerOrdersHeading;

  /// No description provided for @continueShoppingButton.
  ///
  /// In en, this message translates to:
  /// **'Continue shopping'**
  String get continueShoppingButton;

  /// No description provided for @previousPhotoTooltip.
  ///
  /// In en, this message translates to:
  /// **'Previous photo'**
  String get previousPhotoTooltip;

  /// No description provided for @nextPhotoTooltip.
  ///
  /// In en, this message translates to:
  /// **'Next photo'**
  String get nextPhotoTooltip;

  /// No description provided for @inStockCount.
  ///
  /// In en, this message translates to:
  /// **'In stock ({count} available)'**
  String inStockCount(int count);

  /// No description provided for @lowStockCount.
  ///
  /// In en, this message translates to:
  /// **'Only {count} left'**
  String lowStockCount(int count);

  /// No description provided for @craftStoryHeading.
  ///
  /// In en, this message translates to:
  /// **'Craft story'**
  String get craftStoryHeading;

  /// No description provided for @artisanByLabel.
  ///
  /// In en, this message translates to:
  /// **'Artisan: {name}'**
  String artisanByLabel(String name);

  /// No description provided for @visitShopButton.
  ///
  /// In en, this message translates to:
  /// **'Visit shop'**
  String get visitShopButton;

  /// No description provided for @shopNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'This shop storefront is not publicly available.'**
  String get shopNotAvailable;

  /// No description provided for @loadingShopLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading storefront...'**
  String get loadingShopLabel;

  /// No description provided for @shopProductsHeading.
  ///
  /// In en, this message translates to:
  /// **'Available crafts'**
  String get shopProductsHeading;

  /// No description provided for @shopProductsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No approved crafts in stock from this studio right now.'**
  String get shopProductsEmpty;

  /// No description provided for @artisanStudiosHeading.
  ///
  /// In en, this message translates to:
  /// **'Artisan studios'**
  String get artisanStudiosHeading;

  /// No description provided for @clearFiltersButton.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFiltersButton;

  /// No description provided for @retryButton.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryButton;

  /// No description provided for @followShopButton.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get followShopButton;

  /// No description provided for @followingShopButton.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get followingShopButton;

  /// No description provided for @followersCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 follower} other{{count} followers}}'**
  String followersCountLabel(int count);

  /// No description provided for @artisanStoriesHeading.
  ///
  /// In en, this message translates to:
  /// **'Artisan stories'**
  String get artisanStoriesHeading;

  /// No description provided for @followingFilterLabel.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get followingFilterLabel;

  /// No description provided for @shopStoriesHeading.
  ///
  /// In en, this message translates to:
  /// **'Studio stories'**
  String get shopStoriesHeading;

  /// No description provided for @shopStoriesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No studio stories shared yet.'**
  String get shopStoriesEmpty;

  /// No description provided for @followingEmptyState.
  ///
  /// In en, this message translates to:
  /// **'Follow artisan shops to see their stories and crafts here.'**
  String get followingEmptyState;

  /// No description provided for @viewLinkedCraftButton.
  ///
  /// In en, this message translates to:
  /// **'View craft'**
  String get viewLinkedCraftButton;

  /// No description provided for @signInToFollowMessage.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to follow artisans.'**
  String get signInToFollowMessage;

  /// No description provided for @followedShopFeedback.
  ///
  /// In en, this message translates to:
  /// **'Following {shop}.'**
  String followedShopFeedback(String shop);

  /// No description provided for @unfollowedShopFeedback.
  ///
  /// In en, this message translates to:
  /// **'Unfollowed {shop}.'**
  String unfollowedShopFeedback(String shop);

  /// No description provided for @cartButtonSemantics.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Open cart} =1{Open cart, 1 item} other{Open cart, {count} items}}'**
  String cartButtonSemantics(int count);

  /// No description provided for @productPhotoSemantics.
  ///
  /// In en, this message translates to:
  /// **'{title}, photo {current} of {total}'**
  String productPhotoSemantics(String title, int current, int total);

  /// No description provided for @visitShopSemantics.
  ///
  /// In en, this message translates to:
  /// **'Open artisan shop {shop}'**
  String visitShopSemantics(String shop);

  /// No description provided for @itemUnavailableError.
  ///
  /// In en, this message translates to:
  /// **'This craft is currently unavailable or out of stock.'**
  String get itemUnavailableError;

  /// No description provided for @signInRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to continue.'**
  String get signInRequiredError;

  /// No description provided for @voiceUnsupportedLanguageNotice.
  ///
  /// In en, this message translates to:
  /// **'Microphone speech input is not available for this language yet. You can type your command below.'**
  String get voiceUnsupportedLanguageNotice;

  /// No description provided for @editProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit product'**
  String get editProductTitle;

  /// No description provided for @deleteDraftButton.
  ///
  /// In en, this message translates to:
  /// **'Delete draft'**
  String get deleteDraftButton;

  /// No description provided for @deleteDraftConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete unpublished product?'**
  String get deleteDraftConfirmTitle;

  /// No description provided for @deleteDraftConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the draft listing. Published or ordered products cannot be deleted.'**
  String get deleteDraftConfirmBody;

  /// No description provided for @editShopTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop settings'**
  String get editShopTitle;

  /// No description provided for @shopDescriptionEnField.
  ///
  /// In en, this message translates to:
  /// **'Shop description (English)'**
  String get shopDescriptionEnField;

  /// No description provided for @shopDescriptionHiField.
  ///
  /// In en, this message translates to:
  /// **'Shop description (Hindi)'**
  String get shopDescriptionHiField;

  /// No description provided for @shopStateField.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get shopStateField;

  /// No description provided for @verificationLockedNote.
  ///
  /// In en, this message translates to:
  /// **'Shop name, artisan name, and city stay locked while verification is pending review or approved.'**
  String get verificationLockedNote;

  /// No description provided for @verificationNotSubmittedDetail.
  ///
  /// In en, this message translates to:
  /// **'Submit your shop city and craft category so an admin can review your studio.'**
  String get verificationNotSubmittedDetail;

  /// No description provided for @verificationPendingDetail.
  ///
  /// In en, this message translates to:
  /// **'Your verification is waiting for admin review. Approved listings become public once both shop and product pass review.'**
  String get verificationPendingDetail;

  /// No description provided for @verificationApprovedDetail.
  ///
  /// In en, this message translates to:
  /// **'Your studio is verified. Any approved product with stock is visible to buyers.'**
  String get verificationApprovedDetail;

  /// No description provided for @verificationRejectedDetail.
  ///
  /// In en, this message translates to:
  /// **'Verification needs changes. Review the reason below and resubmit your shop details.'**
  String get verificationRejectedDetail;

  /// No description provided for @verificationSuspendedDetail.
  ///
  /// In en, this message translates to:
  /// **'Your studio is currently paused from public listings. Contact support or review admin notes.'**
  String get verificationSuspendedDetail;

  /// No description provided for @khataReceivedTotal.
  ///
  /// In en, this message translates to:
  /// **'Received: {amount}'**
  String khataReceivedTotal(String amount);

  /// No description provided for @khataOutstandingTotal.
  ///
  /// In en, this message translates to:
  /// **'Outstanding: {amount}'**
  String khataOutstandingTotal(String amount);

  /// No description provided for @khataCustomerFilter.
  ///
  /// In en, this message translates to:
  /// **'Showing entries for {name}'**
  String khataCustomerFilter(String name);

  /// No description provided for @todayOrdersFilterActive.
  ///
  /// In en, this message translates to:
  /// **'Showing today’s orders'**
  String get todayOrdersFilterActive;

  /// No description provided for @showAllOrdersButton.
  ///
  /// In en, this message translates to:
  /// **'Show all orders'**
  String get showAllOrdersButton;

  /// No description provided for @productsEmptySaathi.
  ///
  /// In en, this message translates to:
  /// **'No products yet. Add your first craft or ask Saathi to create one.'**
  String get productsEmptySaathi;

  /// No description provided for @ordersEmptySaathi.
  ///
  /// In en, this message translates to:
  /// **'No orders yet. Ask Saathi for today’s summary or check back after a buyer orders.'**
  String get ordersEmptySaathi;

  /// No description provided for @inventoryEmptySaathi.
  ///
  /// In en, this message translates to:
  /// **'Add a product first to manage stock here, or ask Saathi to add one.'**
  String get inventoryEmptySaathi;

  /// No description provided for @saathiLabel.
  ///
  /// In en, this message translates to:
  /// **'Saathi'**
  String get saathiLabel;

  /// No description provided for @saathiStateIdle.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get saathiStateIdle;

  /// No description provided for @saathiStateListening.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get saathiStateListening;

  /// No description provided for @saathiStateThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking'**
  String get saathiStateThinking;

  /// No description provided for @saathiStateSpeaking.
  ///
  /// In en, this message translates to:
  /// **'Speaking'**
  String get saathiStateSpeaking;

  /// No description provided for @saathiTourTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Saathi'**
  String get saathiTourTitle;

  /// No description provided for @saathiTourStep1.
  ///
  /// In en, this message translates to:
  /// **'1. Tap Saathi on any seller screen to speak or type with Wispr Flow / keyboard.'**
  String get saathiTourStep1;

  /// No description provided for @saathiTourStep2.
  ///
  /// In en, this message translates to:
  /// **'2. Every price, stock, khata, or order update asks you to review and confirm first.'**
  String get saathiTourStep2;

  /// No description provided for @saathiTourStep3.
  ///
  /// In en, this message translates to:
  /// **'3. Say “help” or “go back” anytime if you feel lost.'**
  String get saathiTourStep3;

  /// No description provided for @skipTourButton.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skipTourButton;

  /// No description provided for @nextStepButton.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextStepButton;

  /// No description provided for @saathiHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'What Saathi can do here'**
  String get saathiHelpTitle;

  /// No description provided for @saathiUnknownWithOptions.
  ///
  /// In en, this message translates to:
  /// **'I can’t do that yet, but here’s what I can help with on this screen:'**
  String get saathiUnknownWithOptions;

  /// No description provided for @saathiGoBackLabel.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get saathiGoBackLabel;

  /// No description provided for @orderTransitionSaved.
  ///
  /// In en, this message translates to:
  /// **'Order status updated.'**
  String get orderTransitionSaved;

  /// No description provided for @voiceOrderRef.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get voiceOrderRef;

  /// No description provided for @voiceNextStatus.
  ///
  /// In en, this message translates to:
  /// **'New status'**
  String get voiceNextStatus;

  /// No description provided for @tipGotItButton.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get tipGotItButton;

  /// No description provided for @tipExplainButton.
  ///
  /// In en, this message translates to:
  /// **'Explain'**
  String get tipExplainButton;

  /// No description provided for @hideTipsLabel.
  ///
  /// In en, this message translates to:
  /// **'Hide tips'**
  String get hideTipsLabel;

  /// No description provided for @tipHelpTooltip.
  ///
  /// In en, this message translates to:
  /// **'Help for this step'**
  String get tipHelpTooltip;

  /// No description provided for @tipCreateShopTitle.
  ///
  /// In en, this message translates to:
  /// **'Step: Create your shop'**
  String get tipCreateShopTitle;

  /// No description provided for @tipCreateShopBody.
  ///
  /// In en, this message translates to:
  /// **'Tell Saathi your shop name and city to get started.'**
  String get tipCreateShopBody;

  /// No description provided for @tipCreateShopExplain.
  ///
  /// In en, this message translates to:
  /// **'Say your shop name, city, and what you craft. Saathi will fill the details and ask you to confirm before creating your shop.'**
  String get tipCreateShopExplain;

  /// No description provided for @tipCreateShopExample.
  ///
  /// In en, this message translates to:
  /// **'Say: \'Meri nayi dukaan banani hai, Meera Pottery, Jaipur\''**
  String get tipCreateShopExample;

  /// No description provided for @tipAddProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Step: Add your first product'**
  String get tipAddProductTitle;

  /// No description provided for @tipAddProductBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the mic once and describe what you want to sell.'**
  String get tipAddProductBody;

  /// No description provided for @tipAddProductExplain.
  ///
  /// In en, this message translates to:
  /// **'Speak the product name, price, category, and stock count. You can change any detail before you confirm.'**
  String get tipAddProductExplain;

  /// No description provided for @tipAddProductExample.
  ///
  /// In en, this message translates to:
  /// **'Say: \'Naya product add karo, kaali mitti ka kulhad\''**
  String get tipAddProductExample;

  /// No description provided for @tipOrdersTitle.
  ///
  /// In en, this message translates to:
  /// **'Step: Manage orders'**
  String get tipOrdersTitle;

  /// No description provided for @tipOrdersBody.
  ///
  /// In en, this message translates to:
  /// **'Filter today’s orders or update order status by voice.'**
  String get tipOrdersBody;

  /// No description provided for @tipOrdersExplain.
  ///
  /// In en, this message translates to:
  /// **'Tap an order card or tell Saathi the order reference and status. Stock restores automatically if you cancel.'**
  String get tipOrdersExplain;

  /// No description provided for @tipOrdersExample.
  ///
  /// In en, this message translates to:
  /// **'Say: \'Aaj ke order dikhao\''**
  String get tipOrdersExample;

  /// No description provided for @tipShopTitle.
  ///
  /// In en, this message translates to:
  /// **'Step: Shop settings & tools'**
  String get tipShopTitle;

  /// No description provided for @tipShopBody.
  ///
  /// In en, this message translates to:
  /// **'Check verification status, edit shop details, or open Business Tools.'**
  String get tipShopBody;

  /// No description provided for @tipShopExplain.
  ///
  /// In en, this message translates to:
  /// **'Here you can check shop approval, edit descriptions, manage stock and khata, or toggle spoken replies and tips.'**
  String get tipShopExplain;

  /// No description provided for @tipShopExample.
  ///
  /// In en, this message translates to:
  /// **'Say: \'Meri dukaan approve hui kya?\''**
  String get tipShopExample;

  /// No description provided for @tipVoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Step: Run daily updates by voice'**
  String get tipVoiceTitle;

  /// No description provided for @tipVoiceBody.
  ///
  /// In en, this message translates to:
  /// **'Ask Saathi about sales, low stock, prices, or khata anytime.'**
  String get tipVoiceBody;

  /// No description provided for @tipVoiceExplain.
  ///
  /// In en, this message translates to:
  /// **'Every price, stock, khata, or order update asks you to confirm first. Say \'help\' or \'go back\' anytime.'**
  String get tipVoiceExplain;

  /// No description provided for @tipVoiceExample.
  ///
  /// In en, this message translates to:
  /// **'Say: \'Is kulhad ki keemat 250 rupaye kar do\''**
  String get tipVoiceExample;

  /// No description provided for @voiceChangeButton.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get voiceChangeButton;

  /// No description provided for @saathiSummaryHeading.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get saathiSummaryHeading;

  /// No description provided for @saathiTapStepHint.
  ///
  /// In en, this message translates to:
  /// **'Tap any step to correct'**
  String get saathiTapStepHint;

  /// No description provided for @saathiListeningLoopHint.
  ///
  /// In en, this message translates to:
  /// **'Listening continuously — say \'bas\' to stop'**
  String get saathiListeningLoopHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi', 'mr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'mr':
      return AppLocalizationsMr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
