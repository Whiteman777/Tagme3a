import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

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
    Locale('ar'),
    Locale('ar', 'EG'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Tagme3a'**
  String get appTitle;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your app language'**
  String get languageSubtitle;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @arabicEgypt.
  ///
  /// In en, this message translates to:
  /// **'العربية (مصر)'**
  String get arabicEgypt;

  /// No description provided for @languageSaveError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the language preference. Please try again.'**
  String get languageSaveError;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @startNow.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get startNow;

  /// No description provided for @quickAccess.
  ///
  /// In en, this message translates to:
  /// **'Quick access'**
  String get quickAccess;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @priceAlerts.
  ///
  /// In en, this message translates to:
  /// **'Price alerts'**
  String get priceAlerts;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @comparisons.
  ///
  /// In en, this message translates to:
  /// **'Comparisons'**
  String get comparisons;

  /// No description provided for @priceHistory.
  ///
  /// In en, this message translates to:
  /// **'Price history'**
  String get priceHistory;

  /// No description provided for @accountDetails.
  ///
  /// In en, this message translates to:
  /// **'Account details'**
  String get accountDetails;

  /// No description provided for @accountDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Name, email, phone number'**
  String get accountDetailsHint;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @priceAndOfferNotifications.
  ///
  /// In en, this message translates to:
  /// **'Price and offer notifications'**
  String get priceAndOfferNotifications;

  /// No description provided for @enabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get enabled;

  /// No description provided for @reviewListings.
  ///
  /// In en, this message translates to:
  /// **'Listing review'**
  String get reviewListings;

  /// No description provided for @reviewerTools.
  ///
  /// In en, this message translates to:
  /// **'Tools for reviewers and administrators'**
  String get reviewerTools;

  /// No description provided for @helpAndSupport.
  ///
  /// In en, this message translates to:
  /// **'Help and support'**
  String get helpAndSupport;

  /// No description provided for @faqContact.
  ///
  /// In en, this message translates to:
  /// **'Frequently asked questions and contact'**
  String get faqContact;

  /// No description provided for @aboutTagme3a.
  ///
  /// In en, this message translates to:
  /// **'About Tagme3a'**
  String get aboutTagme3a;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountMessage.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your account, saved builds, alerts, favorites, and profile data. This can\'t be undone.'**
  String get deleteAccountMessage;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your account has been deleted.'**
  String get accountDeleted;

  /// No description provided for @accountDeletionFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete your account. Please try again.'**
  String get accountDeletionFailed;

  /// No description provided for @accountDeletionLocalCleanupFailed.
  ///
  /// In en, this message translates to:
  /// **'Your account was deleted, but some data couldn\'t be cleared from this device.'**
  String get accountDeletionLocalCleanupFailed;

  /// No description provided for @helpPrompt.
  ///
  /// In en, this message translates to:
  /// **'How can we help?'**
  String get helpPrompt;

  /// No description provided for @helpDescription.
  ///
  /// In en, this message translates to:
  /// **'Help based on product and price information available in Tagme3a.'**
  String get helpDescription;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @languageChanged.
  ///
  /// In en, this message translates to:
  /// **'Language updated'**
  String get languageChanged;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @store.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get store;

  /// No description provided for @myBuilds.
  ///
  /// In en, this message translates to:
  /// **'My builds'**
  String get myBuilds;

  /// No description provided for @myAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get myAccount;

  /// No description provided for @buildYourPc.
  ///
  /// In en, this message translates to:
  /// **'Build your PC'**
  String get buildYourPc;

  /// No description provided for @startBuildingNow.
  ///
  /// In en, this message translates to:
  /// **'Start your build now'**
  String get startBuildingNow;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @alerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get alerts;

  /// No description provided for @searchPartsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Search for a CPU, graphics card, laptop or store'**
  String get searchPartsPrompt;

  /// No description provided for @goodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get goodMorning;

  /// No description provided for @readyToBuild.
  ///
  /// In en, this message translates to:
  /// **'Ready to build your dream PC at the best price?'**
  String get readyToBuild;

  /// No description provided for @categoriesAndDevices.
  ///
  /// In en, this message translates to:
  /// **'PC parts and devices'**
  String get categoriesAndDevices;

  /// No description provided for @choosePartStartBuild.
  ///
  /// In en, this message translates to:
  /// **'Choose a part and start your build'**
  String get choosePartStartBuild;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @todaysTopDeals.
  ///
  /// In en, this message translates to:
  /// **'Today\'s best deals'**
  String get todaysTopDeals;

  /// No description provided for @updatedPricesFromStores.
  ///
  /// In en, this message translates to:
  /// **'Updated prices from {count} trusted stores'**
  String updatedPricesFromStores(String count);

  /// No description provided for @selectedLaptops.
  ///
  /// In en, this message translates to:
  /// **'Laptops picked for you'**
  String get selectedLaptops;

  /// No description provided for @errorLoadingPrices.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load prices'**
  String get errorLoadingPrices;

  /// No description provided for @checkConnectionRetry.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get checkConnectionRetry;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @onboardingCompareTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare prices in one place'**
  String get onboardingCompareTitle;

  /// No description provided for @onboardingCompareBody.
  ///
  /// In en, this message translates to:
  /// **'Find the best offers from trusted local stores.'**
  String get onboardingCompareBody;

  /// No description provided for @onboardingCompatibilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Build with compatible parts'**
  String get onboardingCompatibilityTitle;

  /// No description provided for @onboardingCompatibilityBody.
  ///
  /// In en, this message translates to:
  /// **'Check compatibility before choosing your components.'**
  String get onboardingCompatibilityBody;

  /// No description provided for @onboardingBestPriceTitle.
  ///
  /// In en, this message translates to:
  /// **'Never miss a better price'**
  String get onboardingBestPriceTitle;

  /// No description provided for @onboardingBestPriceBody.
  ///
  /// In en, this message translates to:
  /// **'Track prices and get notified when they drop.'**
  String get onboardingBestPriceBody;

  /// No description provided for @onboardingStep.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String onboardingStep(String current, String total);

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @continueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as guest'**
  String get continueAsGuest;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @welcomeTagme3a.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Tagme3a'**
  String get welcomeTagme3a;

  /// No description provided for @createYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Create your account in a minute'**
  String get createYourAccount;

  /// No description provided for @saveBuildsAlerts.
  ///
  /// In en, this message translates to:
  /// **'Sign in to save your builds.'**
  String get saveBuildsAlerts;

  /// No description provided for @signUpSaveBuilds.
  ///
  /// In en, this message translates to:
  /// **'Create an account to save your builds.'**
  String get signUpSaveBuilds;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get passwordHint;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @createAccountAction.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccountAction;

  /// No description provided for @signInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInAction;

  /// No description provided for @or.
  ///
  /// In en, this message translates to:
  /// **'OR'**
  String get or;

  /// No description provided for @termsNotice.
  ///
  /// In en, this message translates to:
  /// **'By creating an account, you agree to the Terms of Use and Privacy Policy.'**
  String get termsNotice;

  /// No description provided for @enterEmailFirst.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address first.'**
  String get enterEmailFirst;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// No description provided for @resetPasswordLink.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send a reset link to {email}'**
  String resetPasswordLink(String email);

  /// No description provided for @sendLink.
  ///
  /// In en, this message translates to:
  /// **'Send link'**
  String get sendLink;

  /// No description provided for @enterName.
  ///
  /// In en, this message translates to:
  /// **'Enter your name.'**
  String get enterName;

  /// No description provided for @enterEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address.'**
  String get enterEmail;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get invalidEmail;

  /// No description provided for @enterPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get enterPassword;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get passwordTooShort;

  /// No description provided for @signInAgain.
  ///
  /// In en, this message translates to:
  /// **'You can sign in again at any time.'**
  String get signInAgain;

  /// No description provided for @logoutConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get logoutConfirmation;

  /// No description provided for @catalogTitle.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get catalogTitle;

  /// No description provided for @catalogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Live prices from Egypt\'s top stores'**
  String get catalogSubtitle;

  /// No description provided for @catalogSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name, brand or category...'**
  String get catalogSearchHint;

  /// No description provided for @productsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} products'**
  String productsCount(String count);

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @catalogLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the store'**
  String get catalogLoadError;

  /// No description provided for @noProductsFound.
  ///
  /// In en, this message translates to:
  /// **'No products found'**
  String get noProductsFound;

  /// No description provided for @tryDifferentSearch.
  ///
  /// In en, this message translates to:
  /// **'Try another search or clear the filters.'**
  String get tryDifferentSearch;

  /// No description provided for @priceAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Price alerts'**
  String get priceAlertsTitle;

  /// No description provided for @priceAlertsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll notify you when a price reaches your target'**
  String get priceAlertsSubtitle;

  /// No description provided for @alertsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load alerts'**
  String get alertsLoadError;

  /// No description provided for @noAlerts.
  ///
  /// In en, this message translates to:
  /// **'No alerts yet'**
  String get noAlerts;

  /// No description provided for @alertsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Open a product and tap the alert bell. We\'ll track the price and let you know when it drops.'**
  String get alertsEmptyMessage;

  /// No description provided for @browseProducts.
  ///
  /// In en, this message translates to:
  /// **'Browse products'**
  String get browseProducts;

  /// No description provided for @yourAlerts.
  ///
  /// In en, this message translates to:
  /// **'Your alerts'**
  String get yourAlerts;

  /// No description provided for @activeAlertsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String activeAlertsCount(String count);

  /// No description provided for @alertsCount.
  ///
  /// In en, this message translates to:
  /// **'Total {count}'**
  String alertsCount(String count);

  /// No description provided for @noComparisonItems.
  ///
  /// In en, this message translates to:
  /// **'No products to compare'**
  String get noComparisonItems;

  /// No description provided for @comparisonTitle.
  ///
  /// In en, this message translates to:
  /// **'Comparison'**
  String get comparisonTitle;

  /// No description provided for @selectProductsToCompare.
  ///
  /// In en, this message translates to:
  /// **'Select two or more products to compare'**
  String get selectProductsToCompare;

  /// No description provided for @clearComparison.
  ///
  /// In en, this message translates to:
  /// **'Clear comparison'**
  String get clearComparison;

  /// No description provided for @savedBuildsTitle.
  ///
  /// In en, this message translates to:
  /// **'My builds'**
  String get savedBuildsTitle;

  /// No description provided for @savedBuildLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load saved builds.'**
  String get savedBuildLoadError;

  /// No description provided for @noSavedBuilds.
  ///
  /// In en, this message translates to:
  /// **'No saved builds yet.'**
  String get noSavedBuilds;

  /// No description provided for @savedBuildUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This build\'s parts are no longer available to reopen.'**
  String get savedBuildUnavailable;

  /// No description provided for @savedLaptop.
  ///
  /// In en, this message translates to:
  /// **'Saved laptop'**
  String get savedLaptop;

  /// No description provided for @savedLaptopSpecifications.
  ///
  /// In en, this message translates to:
  /// **'Specifications'**
  String get savedLaptopSpecifications;

  /// No description provided for @savedLaptopReasons.
  ///
  /// In en, this message translates to:
  /// **'Why this laptop'**
  String get savedLaptopReasons;

  /// No description provided for @desktopBuild.
  ///
  /// In en, this message translates to:
  /// **'Desktop build'**
  String get desktopBuild;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteSavedBuildError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete build: {error}'**
  String deleteSavedBuildError(String error);

  /// No description provided for @adminReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Listing review'**
  String get adminReviewTitle;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @adminRestricted.
  ///
  /// In en, this message translates to:
  /// **'This page is for reviewers and administrators.'**
  String get adminRestricted;

  /// No description provided for @reviewRequestError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t complete the request: {error}'**
  String reviewRequestError(String error);

  /// No description provided for @reviewLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the review queue: {error}'**
  String reviewLoadError(String error);

  /// No description provided for @noPendingListings.
  ///
  /// In en, this message translates to:
  /// **'No listings are waiting for review.'**
  String get noPendingListings;

  /// No description provided for @unmatchedListingsCount.
  ///
  /// In en, this message translates to:
  /// **'Unmatched: {count}'**
  String unmatchedListingsCount(String count);

  /// No description provided for @pageNumber.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String pageNumber(String page);

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @approveSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Approve suggestion'**
  String get approveSuggestion;

  /// No description provided for @findMatchingProduct.
  ///
  /// In en, this message translates to:
  /// **'Find a product'**
  String get findMatchingProduct;

  /// No description provided for @rejectListing.
  ///
  /// In en, this message translates to:
  /// **'Reject listing'**
  String get rejectListing;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @builderTitle.
  ///
  /// In en, this message translates to:
  /// **'Build your PC'**
  String get builderTitle;

  /// No description provided for @builderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Compatible parts and great prices from trusted stores'**
  String get builderSubtitle;

  /// No description provided for @choiceAssistant.
  ///
  /// In en, this message translates to:
  /// **'Parts finder'**
  String get choiceAssistant;

  /// No description provided for @autoOptimize.
  ///
  /// In en, this message translates to:
  /// **'Auto-optimize'**
  String get autoOptimize;

  /// No description provided for @buildOptimized.
  ///
  /// In en, this message translates to:
  /// **'Build optimized and missing parts filled in'**
  String get buildOptimized;

  /// No description provided for @shareBuild.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareBuild;

  /// No description provided for @buildShareReady.
  ///
  /// In en, this message translates to:
  /// **'Build sharing link created'**
  String get buildShareReady;

  /// No description provided for @buildLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the build'**
  String get buildLoadError;

  /// No description provided for @newBuildPrompt.
  ///
  /// In en, this message translates to:
  /// **'Start a new build?'**
  String get newBuildPrompt;

  /// No description provided for @newBuildDescription.
  ///
  /// In en, this message translates to:
  /// **'We\'ll restore the default compatible build. Any parts you chose will be replaced.'**
  String get newBuildDescription;

  /// No description provided for @startOver.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get startOver;

  /// No description provided for @clearPartsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Remove all parts?'**
  String get clearPartsPrompt;

  /// No description provided for @clearPartsDescription.
  ///
  /// In en, this message translates to:
  /// **'All parts will be removed and every slot will be empty. You can then choose parts one at a time.'**
  String get clearPartsDescription;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearAll;

  /// No description provided for @buildParts.
  ///
  /// In en, this message translates to:
  /// **'Build parts'**
  String get buildParts;

  /// No description provided for @buildPartsHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a part to change or upgrade it'**
  String get buildPartsHint;

  /// No description provided for @noCompatibleOptions.
  ///
  /// In en, this message translates to:
  /// **'No options available'**
  String get noCompatibleOptions;

  /// No description provided for @noAvailableParts.
  ///
  /// In en, this message translates to:
  /// **'No parts are currently available in this category.'**
  String get noAvailableParts;

  /// No description provided for @recommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get recommended;

  /// No description provided for @builderOptions.
  ///
  /// In en, this message translates to:
  /// **'Build options'**
  String get builderOptions;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again.'**
  String get tryAgain;

  /// No description provided for @finderTitle.
  ///
  /// In en, this message translates to:
  /// **'PC finder'**
  String get finderTitle;

  /// No description provided for @finderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Two quick steps to find the right recommendations'**
  String get finderSubtitle;

  /// No description provided for @budgetAndDevice.
  ///
  /// In en, this message translates to:
  /// **'Budget and device'**
  String get budgetAndDevice;

  /// No description provided for @chooseDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your device'**
  String get chooseDeviceTitle;

  /// No description provided for @chooseDeviceDescription.
  ///
  /// In en, this message translates to:
  /// **'Set your budget, then choose a device type and how you\'ll use it.'**
  String get chooseDeviceDescription;

  /// No description provided for @yourBudget.
  ///
  /// In en, this message translates to:
  /// **'Your budget'**
  String get yourBudget;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @deviceType.
  ///
  /// In en, this message translates to:
  /// **'Device type'**
  String get deviceType;

  /// No description provided for @laptopDevice.
  ///
  /// In en, this message translates to:
  /// **'Laptop'**
  String get laptopDevice;

  /// No description provided for @desktopDevice.
  ///
  /// In en, this message translates to:
  /// **'Desktop PC'**
  String get desktopDevice;

  /// No description provided for @laptopDeviceDescription.
  ///
  /// In en, this message translates to:
  /// **'Lightweight and easy to carry'**
  String get laptopDeviceDescription;

  /// No description provided for @desktopDeviceDescription.
  ///
  /// In en, this message translates to:
  /// **'More performance and room to upgrade'**
  String get desktopDeviceDescription;

  /// No description provided for @finderStepProgress.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String finderStepProgress(int current, int total);

  /// No description provided for @usage.
  ///
  /// In en, this message translates to:
  /// **'Usage'**
  String get usage;

  /// No description provided for @chooseLaptopOrDesktop.
  ///
  /// In en, this message translates to:
  /// **'Choose a laptop or desktop first.'**
  String get chooseLaptopOrDesktop;

  /// No description provided for @chooseAtLeastOneUse.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one use.'**
  String get chooseAtLeastOneUse;

  /// No description provided for @requirementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your requirements'**
  String get requirementsTitle;

  /// No description provided for @stepTwoOfTwo.
  ///
  /// In en, this message translates to:
  /// **'Step 2 of 2'**
  String get stepTwoOfTwo;

  /// No description provided for @preferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferences;

  /// No description provided for @recommendationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your recommendations'**
  String get recommendationsTitle;

  /// No description provided for @preparingRecommendations.
  ///
  /// In en, this message translates to:
  /// **'Finding the best options for you'**
  String get preparingRecommendations;

  /// No description provided for @editRequirements.
  ///
  /// In en, this message translates to:
  /// **'Edit requirements'**
  String get editRequirements;

  /// No description provided for @noRecommendations.
  ///
  /// In en, this message translates to:
  /// **'No suitable recommendations right now'**
  String get noRecommendations;

  /// No description provided for @noRecommendationsMessage.
  ///
  /// In en, this message translates to:
  /// **'No available items matched all selected preferences and the budget. Try changing a filter or choosing another priority.'**
  String get noRecommendationsMessage;

  /// No description provided for @finderPriorityDataUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No laptops matched all selected preferences. Weight or battery details may be missing for this priority.'**
  String get finderPriorityDataUnavailable;

  /// No description provided for @searchItemHint.
  ///
  /// In en, this message translates to:
  /// **'Search for a part or laptop...'**
  String get searchItemHint;

  /// No description provided for @noResultsForQuery.
  ///
  /// In en, this message translates to:
  /// **'No results for \"{query}\"'**
  String noResultsForQuery(String query);

  /// No description provided for @searchNoResultsMessage.
  ///
  /// In en, this message translates to:
  /// **'Try another model, brand or category.'**
  String get searchNoResultsMessage;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @searchResults.
  ///
  /// In en, this message translates to:
  /// **'Search results'**
  String get searchResults;

  /// No description provided for @buildCompletion.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String buildCompletion(String done, String total);

  /// No description provided for @buildPriceDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Prices and power estimates may vary by store. Check socket, power, clearance and ports before buying.'**
  String get buildPriceDisclaimer;

  /// No description provided for @chooseBuildSlot.
  ///
  /// In en, this message translates to:
  /// **'Choose {slot}'**
  String chooseBuildSlot(String slot);

  /// No description provided for @compatiblePartsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Compatible parts for your build · updated prices'**
  String get compatiblePartsUpdated;

  /// No description provided for @removeBuildSlot.
  ///
  /// In en, this message translates to:
  /// **'Remove {slot} from the build'**
  String removeBuildSlot(String slot);

  /// No description provided for @noBuildYet.
  ///
  /// In en, this message translates to:
  /// **'No build yet'**
  String get noBuildYet;

  /// No description provided for @emptyBuildGuidance.
  ///
  /// In en, this message translates to:
  /// **'Choose your first part below, or start with a compatible recommended build.'**
  String get emptyBuildGuidance;

  /// No description provided for @startNewBuild.
  ///
  /// In en, this message translates to:
  /// **'Start a new build'**
  String get startNewBuild;

  /// No description provided for @currentBuild.
  ///
  /// In en, this message translates to:
  /// **'Your current build'**
  String get currentBuild;

  /// No description provided for @completedSlots.
  ///
  /// In en, this message translates to:
  /// **'{count} completed'**
  String completedSlots(String count);

  /// No description provided for @totalParts.
  ///
  /// In en, this message translates to:
  /// **'Parts total'**
  String get totalParts;

  /// No description provided for @compatibility.
  ///
  /// In en, this message translates to:
  /// **'Compatibility'**
  String get compatibility;

  /// No description provided for @estimatedPower.
  ///
  /// In en, this message translates to:
  /// **'Estimated power'**
  String get estimatedPower;

  /// No description provided for @powerSupply.
  ///
  /// In en, this message translates to:
  /// **'Power supply'**
  String get powerSupply;

  /// No description provided for @reviewBuild.
  ///
  /// In en, this message translates to:
  /// **'Review build'**
  String get reviewBuild;

  /// No description provided for @completeMissingParts.
  ///
  /// In en, this message translates to:
  /// **'Complete missing parts'**
  String get completeMissingParts;

  /// No description provided for @buildReady.
  ///
  /// In en, this message translates to:
  /// **'Your build is complete and compatible. Ready to buy!'**
  String get buildReady;

  /// No description provided for @psuUpgraded.
  ///
  /// In en, this message translates to:
  /// **'Power supply upgraded and alert resolved'**
  String get psuUpgraded;

  /// No description provided for @balancedBuild.
  ///
  /// In en, this message translates to:
  /// **'Balanced build — no conflicts or alerts.'**
  String get balancedBuild;

  /// No description provided for @addSlotPart.
  ///
  /// In en, this message translates to:
  /// **'Add {slot}'**
  String addSlotPart(String slot);

  /// No description provided for @chooseCompatibleParts.
  ///
  /// In en, this message translates to:
  /// **'Choose from compatible parts'**
  String get chooseCompatibleParts;

  /// No description provided for @storesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} stores'**
  String storesCount(String count);

  /// No description provided for @powerAndUsage.
  ///
  /// In en, this message translates to:
  /// **'Power and consumption'**
  String get powerAndUsage;

  /// No description provided for @nearLimit.
  ///
  /// In en, this message translates to:
  /// **'Near limit'**
  String get nearLimit;

  /// No description provided for @safe.
  ///
  /// In en, this message translates to:
  /// **'Safe'**
  String get safe;

  /// No description provided for @estimatedConsumption.
  ///
  /// In en, this message translates to:
  /// **'Estimated consumption'**
  String get estimatedConsumption;

  /// No description provided for @withoutPsu.
  ///
  /// In en, this message translates to:
  /// **'No power supply'**
  String get withoutPsu;

  /// No description provided for @powerSupplyWatts.
  ///
  /// In en, this message translates to:
  /// **'Power supply {watts}'**
  String powerSupplyWatts(String watts);

  /// No description provided for @addPsuForMargin.
  ///
  /// In en, this message translates to:
  /// **'Add a power supply to calculate safety margin.'**
  String get addPsuForMargin;

  /// No description provided for @remainingPowerMargin.
  ///
  /// In en, this message translates to:
  /// **'{remaining}W of {total}W safety margin available.'**
  String remainingPowerMargin(String remaining, String total);

  /// No description provided for @partsCompatibility.
  ///
  /// In en, this message translates to:
  /// **'Part compatibility'**
  String get partsCompatibility;

  /// No description provided for @recommendedReplacement.
  ///
  /// In en, this message translates to:
  /// **'Recommended compatible replacement'**
  String get recommendedReplacement;

  /// No description provided for @replacePart.
  ///
  /// In en, this message translates to:
  /// **'Replace selected part'**
  String get replacePart;

  /// No description provided for @replacementApplied.
  ///
  /// In en, this message translates to:
  /// **'Part replaced with the compatible recommendation.'**
  String get replacementApplied;

  /// No description provided for @allPartsCompatible.
  ///
  /// In en, this message translates to:
  /// **'All selected parts work together without conflicts.'**
  String get allPartsCompatible;

  /// No description provided for @warningsNeedReview.
  ///
  /// In en, this message translates to:
  /// **'{count} warning(s) need review before buying.'**
  String warningsNeedReview(String count);

  /// No description provided for @browseParts.
  ///
  /// In en, this message translates to:
  /// **'Browse parts'**
  String get browseParts;

  /// No description provided for @componentCpu.
  ///
  /// In en, this message translates to:
  /// **'Processor'**
  String get componentCpu;

  /// No description provided for @componentMotherboard.
  ///
  /// In en, this message translates to:
  /// **'Motherboard'**
  String get componentMotherboard;

  /// No description provided for @componentGpu.
  ///
  /// In en, this message translates to:
  /// **'Graphics card'**
  String get componentGpu;

  /// No description provided for @componentRam.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get componentRam;

  /// No description provided for @componentPsu.
  ///
  /// In en, this message translates to:
  /// **'Power supply'**
  String get componentPsu;

  /// No description provided for @componentCase.
  ///
  /// In en, this message translates to:
  /// **'Case'**
  String get componentCase;

  /// No description provided for @componentCooler.
  ///
  /// In en, this message translates to:
  /// **'Cooling'**
  String get componentCooler;

  /// No description provided for @componentStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get componentStorage;

  /// No description provided for @trackedProducts.
  ///
  /// In en, this message translates to:
  /// **'{count} products tracked'**
  String trackedProducts(String count);

  /// No description provided for @savedItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} saved items'**
  String savedItemsCount(String count);

  /// No description provided for @favoritesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Favorites will be available in the full version'**
  String get favoritesUnavailable;

  /// No description provided for @favoritesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved products yet'**
  String get favoritesEmptyTitle;

  /// No description provided for @favoritesEmptyDescription.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a product to save it here.'**
  String get favoritesEmptyDescription;

  /// No description provided for @favoritesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load favorites. Please try again.'**
  String get favoritesLoadFailed;

  /// No description provided for @favoritesSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save that favorite. Please try again.'**
  String get favoritesSaveFailed;

  /// No description provided for @addToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get addToFavorites;

  /// No description provided for @removeFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFromFavorites;

  /// No description provided for @startComparingProducts.
  ///
  /// In en, this message translates to:
  /// **'Compare two products'**
  String get startComparingProducts;

  /// No description provided for @selectedProductsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} products selected'**
  String selectedProductsCount(String count);

  /// No description provided for @trackLast30Days.
  ///
  /// In en, this message translates to:
  /// **'Track the last 30 days'**
  String get trackLast30Days;

  /// No description provided for @accountEditUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Profile editing is available in the full version'**
  String get accountEditUnavailable;

  /// No description provided for @profileNameUpdated.
  ///
  /// In en, this message translates to:
  /// **'Your name was updated.'**
  String get profileNameUpdated;

  /// No description provided for @profileNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name to continue.'**
  String get profileNameRequired;

  /// No description provided for @appLegalese.
  ///
  /// In en, this message translates to:
  /// **'Tagme3a · PC parts marketplace and price comparison in Egypt'**
  String get appLegalese;

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'Tagme3a helps you compare local PC and laptop prices, plan compatible builds, and keep your saved picks in one place.'**
  String get aboutDescription;

  /// No description provided for @aboutCompareFeature.
  ///
  /// In en, this message translates to:
  /// **'Compare current offers from local stores'**
  String get aboutCompareFeature;

  /// No description provided for @aboutBuildFeature.
  ///
  /// In en, this message translates to:
  /// **'Plan PC builds with component compatibility in mind'**
  String get aboutBuildFeature;

  /// No description provided for @aboutLaptopFeature.
  ///
  /// In en, this message translates to:
  /// **'Find laptops matched to your budget and needs'**
  String get aboutLaptopFeature;

  /// No description provided for @aboutPriceDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Prices and availability may change. Confirm the latest details with the store.'**
  String get aboutPriceDisclaimer;

  /// No description provided for @guestMode.
  ///
  /// In en, this message translates to:
  /// **'Guest mode'**
  String get guestMode;

  /// No description provided for @googleAccount.
  ///
  /// In en, this message translates to:
  /// **'Google account'**
  String get googleAccount;

  /// No description provided for @emailAccount.
  ///
  /// In en, this message translates to:
  /// **'Email account'**
  String get emailAccount;

  /// No description provided for @guest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get guest;

  /// No description provided for @signInToSaveWork.
  ///
  /// In en, this message translates to:
  /// **'Sign in to save your work'**
  String get signInToSaveWork;

  /// No description provided for @myBuildsLabel.
  ///
  /// In en, this message translates to:
  /// **'My builds'**
  String get myBuildsLabel;

  /// No description provided for @activeAlertsLabel.
  ///
  /// In en, this message translates to:
  /// **'Active alerts'**
  String get activeAlertsLabel;

  /// No description provided for @savedFavoritesLabel.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get savedFavoritesLabel;

  /// No description provided for @saveWorkTitle.
  ///
  /// In en, this message translates to:
  /// **'Save your work to your account'**
  String get saveWorkTitle;

  /// No description provided for @saveWorkDescription.
  ///
  /// In en, this message translates to:
  /// **'Sign in to keep your builds and alerts with you.'**
  String get saveWorkDescription;

  /// No description provided for @openBuild.
  ///
  /// In en, this message translates to:
  /// **'Open build'**
  String get openBuild;

  /// No description provided for @categoryCpu.
  ///
  /// In en, this message translates to:
  /// **'Processors'**
  String get categoryCpu;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @categoryGpu.
  ///
  /// In en, this message translates to:
  /// **'Graphics cards'**
  String get categoryGpu;

  /// No description provided for @categoryMotherboard.
  ///
  /// In en, this message translates to:
  /// **'Motherboards'**
  String get categoryMotherboard;

  /// No description provided for @categoryRam.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get categoryRam;

  /// No description provided for @categoryStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get categoryStorage;

  /// No description provided for @categoryPsu.
  ///
  /// In en, this message translates to:
  /// **'Power supplies'**
  String get categoryPsu;

  /// No description provided for @categoryCooler.
  ///
  /// In en, this message translates to:
  /// **'Cooling'**
  String get categoryCooler;

  /// No description provided for @categoryCase.
  ///
  /// In en, this message translates to:
  /// **'Cases'**
  String get categoryCase;

  /// No description provided for @categoryLaptop.
  ///
  /// In en, this message translates to:
  /// **'Laptops'**
  String get categoryLaptop;

  /// No description provided for @categoryPrebuilt.
  ///
  /// In en, this message translates to:
  /// **'Prebuilt PCs'**
  String get categoryPrebuilt;

  /// No description provided for @finderLaptop.
  ///
  /// In en, this message translates to:
  /// **'Laptop'**
  String get finderLaptop;

  /// No description provided for @finderDesktop.
  ///
  /// In en, this message translates to:
  /// **'Desktop PC'**
  String get finderDesktop;

  /// No description provided for @finderLaptopDescription.
  ///
  /// In en, this message translates to:
  /// **'Lightweight and portable'**
  String get finderLaptopDescription;

  /// No description provided for @finderDesktopDescription.
  ///
  /// In en, this message translates to:
  /// **'More performance and upgrade options'**
  String get finderDesktopDescription;

  /// No description provided for @usageGaming.
  ///
  /// In en, this message translates to:
  /// **'Gaming'**
  String get usageGaming;

  /// No description provided for @usageProgramming.
  ///
  /// In en, this message translates to:
  /// **'Programming'**
  String get usageProgramming;

  /// No description provided for @usageDesign.
  ///
  /// In en, this message translates to:
  /// **'Graphic design'**
  String get usageDesign;

  /// No description provided for @usageVideoEditing.
  ///
  /// In en, this message translates to:
  /// **'Video editing'**
  String get usageVideoEditing;

  /// No description provided for @usage3d.
  ///
  /// In en, this message translates to:
  /// **'3D design'**
  String get usage3d;

  /// No description provided for @usageOffice.
  ///
  /// In en, this message translates to:
  /// **'Study and office'**
  String get usageOffice;

  /// No description provided for @usageDaily.
  ///
  /// In en, this message translates to:
  /// **'Everyday use'**
  String get usageDaily;

  /// No description provided for @usageAi.
  ///
  /// In en, this message translates to:
  /// **'Artificial intelligence'**
  String get usageAi;

  /// No description provided for @priorityPerformance.
  ///
  /// In en, this message translates to:
  /// **'Maximum performance'**
  String get priorityPerformance;

  /// No description provided for @priorityValue.
  ///
  /// In en, this message translates to:
  /// **'Best value for money'**
  String get priorityValue;

  /// No description provided for @priorityUpgradeability.
  ///
  /// In en, this message translates to:
  /// **'Upgradeability'**
  String get priorityUpgradeability;

  /// No description provided for @priorityPortability.
  ///
  /// In en, this message translates to:
  /// **'Portability'**
  String get priorityPortability;

  /// No description provided for @priorityBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery life'**
  String get priorityBattery;

  /// No description provided for @priorityQuiet.
  ///
  /// In en, this message translates to:
  /// **'Quiet operation'**
  String get priorityQuiet;

  /// No description provided for @priorityBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced performance'**
  String get priorityBalanced;

  /// No description provided for @marketBestValue.
  ///
  /// In en, this message translates to:
  /// **'Best value for money'**
  String get marketBestValue;

  /// No description provided for @marketBestValueDescription.
  ///
  /// In en, this message translates to:
  /// **'Prioritize total price and value.'**
  String get marketBestValueDescription;

  /// No description provided for @laptopUseGaming.
  ///
  /// In en, this message translates to:
  /// **'Gaming'**
  String get laptopUseGaming;

  /// No description provided for @laptopUseEngineering.
  ///
  /// In en, this message translates to:
  /// **'Engineering'**
  String get laptopUseEngineering;

  /// No description provided for @laptopUseEditing.
  ///
  /// In en, this message translates to:
  /// **'Video editing'**
  String get laptopUseEditing;

  /// No description provided for @laptopUse3d.
  ///
  /// In en, this message translates to:
  /// **'3D design'**
  String get laptopUse3d;

  /// No description provided for @laptopUseStudent.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get laptopUseStudent;

  /// No description provided for @specSocket.
  ///
  /// In en, this message translates to:
  /// **'Socket'**
  String get specSocket;

  /// No description provided for @specSockets.
  ///
  /// In en, this message translates to:
  /// **'Supported sockets'**
  String get specSockets;

  /// No description provided for @specCores.
  ///
  /// In en, this message translates to:
  /// **'Cores'**
  String get specCores;

  /// No description provided for @specTdp.
  ///
  /// In en, this message translates to:
  /// **'Power draw'**
  String get specTdp;

  /// No description provided for @specGpuReferencePower.
  ///
  /// In en, this message translates to:
  /// **'Reference graphics card power'**
  String get specGpuReferencePower;

  /// No description provided for @specMinimumPsu.
  ///
  /// In en, this message translates to:
  /// **'Minimum recommended PSU'**
  String get specMinimumPsu;

  /// No description provided for @specCooling.
  ///
  /// In en, this message translates to:
  /// **'Cooling capacity'**
  String get specCooling;

  /// No description provided for @specMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get specMemory;

  /// No description provided for @specVram.
  ///
  /// In en, this message translates to:
  /// **'Graphics memory'**
  String get specVram;

  /// No description provided for @specLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get specLength;

  /// No description provided for @specHeight.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get specHeight;

  /// No description provided for @specType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get specType;

  /// No description provided for @specCapacity.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get specCapacity;

  /// No description provided for @specSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get specSpeed;

  /// No description provided for @specWattage.
  ///
  /// In en, this message translates to:
  /// **'Wattage'**
  String get specWattage;

  /// No description provided for @specEfficiency.
  ///
  /// In en, this message translates to:
  /// **'Efficiency'**
  String get specEfficiency;

  /// No description provided for @specFormFactor.
  ///
  /// In en, this message translates to:
  /// **'Form factor'**
  String get specFormFactor;

  /// No description provided for @specInterface.
  ///
  /// In en, this message translates to:
  /// **'Interface'**
  String get specInterface;

  /// No description provided for @specCpu.
  ///
  /// In en, this message translates to:
  /// **'Processor'**
  String get specCpu;

  /// No description provided for @specGpu.
  ///
  /// In en, this message translates to:
  /// **'Graphics card'**
  String get specGpu;

  /// No description provided for @specRam.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get specRam;

  /// No description provided for @specStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get specStorage;

  /// No description provided for @specScreen.
  ///
  /// In en, this message translates to:
  /// **'Screen'**
  String get specScreen;

  /// No description provided for @specWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get specWeight;

  /// No description provided for @specBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get specBattery;

  /// No description provided for @specMaxGpu.
  ///
  /// In en, this message translates to:
  /// **'Maximum graphics-card length'**
  String get specMaxGpu;

  /// No description provided for @specMaxCooler.
  ///
  /// In en, this message translates to:
  /// **'Maximum cooler height'**
  String get specMaxCooler;

  /// No description provided for @budgetRange5to15.
  ///
  /// In en, this message translates to:
  /// **'EGP 5–15K'**
  String get budgetRange5to15;

  /// No description provided for @budgetRange15to30.
  ///
  /// In en, this message translates to:
  /// **'EGP 15–30K'**
  String get budgetRange15to30;

  /// No description provided for @budgetRange30to50.
  ///
  /// In en, this message translates to:
  /// **'EGP 30–50K'**
  String get budgetRange30to50;

  /// No description provided for @budgetRange50to75.
  ///
  /// In en, this message translates to:
  /// **'EGP 50–75K'**
  String get budgetRange50to75;

  /// No description provided for @budgetRange75to100.
  ///
  /// In en, this message translates to:
  /// **'EGP 75–100K'**
  String get budgetRange75to100;

  /// No description provided for @budgetRange100to150.
  ///
  /// In en, this message translates to:
  /// **'EGP 100–150K'**
  String get budgetRange100to150;

  /// No description provided for @budgetOver150.
  ///
  /// In en, this message translates to:
  /// **'Over EGP 150K'**
  String get budgetOver150;

  /// No description provided for @budgetEconomic.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get budgetEconomic;

  /// No description provided for @budgetMedium.
  ///
  /// In en, this message translates to:
  /// **'Mid-range'**
  String get budgetMedium;

  /// No description provided for @budgetMidHigh.
  ///
  /// In en, this message translates to:
  /// **'Upper mid-range'**
  String get budgetMidHigh;

  /// No description provided for @budgetHigh.
  ///
  /// In en, this message translates to:
  /// **'High-end'**
  String get budgetHigh;

  /// No description provided for @budgetPremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get budgetPremium;

  /// No description provided for @chooseApplicableUses.
  ///
  /// In en, this message translates to:
  /// **'What will you use the device for? Select all that apply.'**
  String get chooseApplicableUses;

  /// No description provided for @productDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Product details'**
  String get productDetailsTitle;

  /// No description provided for @removeFromComparison.
  ///
  /// In en, this message translates to:
  /// **'Remove from comparison'**
  String get removeFromComparison;

  /// No description provided for @addToComparison.
  ///
  /// In en, this message translates to:
  /// **'Add to comparison'**
  String get addToComparison;

  /// No description provided for @copiedProductLink.
  ///
  /// In en, this message translates to:
  /// **'Copied link for {product}'**
  String copiedProductLink(String product);

  /// No description provided for @addedProductToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Added {product} to favorites'**
  String addedProductToFavorites(String product);

  /// No description provided for @removedProductFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Removed {product} from favorites'**
  String removedProductFromFavorites(String product);

  /// No description provided for @keySpecifications.
  ///
  /// In en, this message translates to:
  /// **'Key specifications'**
  String get keySpecifications;

  /// No description provided for @quickSummaryBeforeBuying.
  ///
  /// In en, this message translates to:
  /// **'A quick summary before you buy'**
  String get quickSummaryBeforeBuying;

  /// No description provided for @availableOffers.
  ///
  /// In en, this message translates to:
  /// **'Available offers'**
  String get availableOffers;

  /// No description provided for @trustedStorePriceSpread.
  ///
  /// In en, this message translates to:
  /// **'{count} trusted stores · price difference up to {spread}'**
  String trustedStorePriceSpread(String count, String spread);

  /// No description provided for @trustedStoresUpdated.
  ///
  /// In en, this message translates to:
  /// **'{count} trusted stores · prices updated'**
  String trustedStoresUpdated(String count);

  /// No description provided for @bestPriceAmount.
  ///
  /// In en, this message translates to:
  /// **'Best price {price}'**
  String bestPriceAmount(String price);

  /// No description provided for @priceHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Price history'**
  String get priceHistoryTitle;

  /// No description provided for @last30DaysDaily.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days · updated daily'**
  String get last30DaysDaily;

  /// No description provided for @stable.
  ///
  /// In en, this message translates to:
  /// **'Stable'**
  String get stable;

  /// No description provided for @below30DayAverage.
  ///
  /// In en, this message translates to:
  /// **'{percent}% below the 30-day average'**
  String below30DayAverage(String percent);

  /// No description provided for @lowestPrice.
  ///
  /// In en, this message translates to:
  /// **'Lowest price'**
  String get lowestPrice;

  /// No description provided for @highestPrice.
  ///
  /// In en, this message translates to:
  /// **'Highest price'**
  String get highestPrice;

  /// No description provided for @currentPrice.
  ///
  /// In en, this message translates to:
  /// **'Current price'**
  String get currentPrice;

  /// No description provided for @aboutProduct.
  ///
  /// In en, this message translates to:
  /// **'About this product'**
  String get aboutProduct;

  /// No description provided for @priceVerificationDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Every price includes its source and verification time. Prices are indicative and may change at the store.'**
  String get priceVerificationDisclaimer;

  /// No description provided for @monthlyChange.
  ///
  /// In en, this message translates to:
  /// **'{percent}% this month'**
  String monthlyChange(String percent);

  /// No description provided for @bestAvailablePrice.
  ///
  /// In en, this message translates to:
  /// **'Best available price'**
  String get bestAvailablePrice;

  /// No description provided for @bestPriceFromMerchant.
  ///
  /// In en, this message translates to:
  /// **'Best price from {merchant}'**
  String bestPriceFromMerchant(String merchant);

  /// No description provided for @lastUpdatedWarranty.
  ///
  /// In en, this message translates to:
  /// **'Updated {time} · warranty included'**
  String lastUpdatedWarranty(String time);

  /// No description provided for @inStock.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get inStock;

  /// No description provided for @outOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outOfStock;

  /// No description provided for @addingAlertFor.
  ///
  /// In en, this message translates to:
  /// **'Adding price alert for {product}...'**
  String addingAlertFor(String product);

  /// No description provided for @addLaptopToCompare.
  ///
  /// In en, this message translates to:
  /// **'Add laptop to comparison'**
  String get addLaptopToCompare;

  /// No description provided for @addToBuildPrice.
  ///
  /// In en, this message translates to:
  /// **'Add to build · {price}'**
  String addToBuildPrice(String price);

  /// No description provided for @addToBuildFlowTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to a build'**
  String get addToBuildFlowTitle;

  /// No description provided for @addToBuildFlowSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose where {product} should go.'**
  String addToBuildFlowSubtitle(String product);

  /// No description provided for @addToBuildNewAction.
  ///
  /// In en, this message translates to:
  /// **'Start a new build'**
  String get addToBuildNewAction;

  /// No description provided for @addToBuildNewHint.
  ///
  /// In en, this message translates to:
  /// **'Start fresh with {product} in the {slot} slot.'**
  String addToBuildNewHint(String product, String slot);

  /// No description provided for @addToBuildExistingHeader.
  ///
  /// In en, this message translates to:
  /// **'Your desktop builds'**
  String get addToBuildExistingHeader;

  /// No description provided for @addToBuildNoExisting.
  ///
  /// In en, this message translates to:
  /// **'No saved desktop builds yet. Start a new one with this part.'**
  String get addToBuildNoExisting;

  /// No description provided for @addToBuildActionAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to {slot}'**
  String addToBuildActionAdd(String slot);

  /// No description provided for @addToBuildActionReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace {slot}'**
  String addToBuildActionReplace(String slot);

  /// No description provided for @addToBuildActionUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update {slot}'**
  String addToBuildActionUpdate(String slot);

  /// No description provided for @addToBuildActionOpen.
  ///
  /// In en, this message translates to:
  /// **'Open build'**
  String get addToBuildActionOpen;

  /// No description provided for @addToBuildCurrentPart.
  ///
  /// In en, this message translates to:
  /// **'{slot}: {component}'**
  String addToBuildCurrentPart(String slot, String component);

  /// No description provided for @addToBuildConfirmReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace {component} with {product} in \"{build}\"?'**
  String addToBuildConfirmReplace(
    String component,
    String product,
    String build,
  );

  /// No description provided for @addToBuildAlreadyPresent.
  ///
  /// In en, this message translates to:
  /// **'This product is already in this build.'**
  String get addToBuildAlreadyPresent;

  /// No description provided for @addToBuildAlreadyInOtherBuild.
  ///
  /// In en, this message translates to:
  /// **'This component is already in {builds}; those builds are hidden.'**
  String addToBuildAlreadyInOtherBuild(String builds);

  /// No description provided for @addToBuildNoEligibleBuilds.
  ///
  /// In en, this message translates to:
  /// **'No other saved builds can take this component.'**
  String get addToBuildNoEligibleBuilds;

  /// No description provided for @addToBuildUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update this build. Please try again.'**
  String get addToBuildUpdateFailed;

  /// No description provided for @addToBuildUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This product can\'t be added to a desktop component slot.'**
  String get addToBuildUnsupported;

  /// No description provided for @addToBuildUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating build…'**
  String get addToBuildUpdating;

  /// No description provided for @addToBuildUpdateDone.
  ///
  /// In en, this message translates to:
  /// **'Build updated with {product}'**
  String addToBuildUpdateDone(String product);

  /// No description provided for @addToBuildNewDone.
  ///
  /// In en, this message translates to:
  /// **'Started a new build with {product}'**
  String addToBuildNewDone(String product);

  /// No description provided for @productAddedToBuild.
  ///
  /// In en, this message translates to:
  /// **'Added {product} to your build'**
  String productAddedToBuild(String product);

  /// No description provided for @merchantLinkUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The link for {merchant} is currently unavailable.'**
  String merchantLinkUnavailable(String merchant);

  /// No description provided for @couldNotOpenMerchant.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open {merchant}.'**
  String couldNotOpenMerchant(String merchant);

  /// No description provided for @rejectListingPrompt.
  ///
  /// In en, this message translates to:
  /// **'Exclude \"{title}\" from matching?'**
  String rejectListingPrompt(String title);

  /// No description provided for @productSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the matching product'**
  String get productSearchTitle;

  /// No description provided for @productNameOrModel.
  ///
  /// In en, this message translates to:
  /// **'Product name or model'**
  String get productNameOrModel;

  /// No description provided for @productSearchError.
  ///
  /// In en, this message translates to:
  /// **'Search failed: {error}'**
  String productSearchError(String error);

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results.'**
  String get noResults;

  /// No description provided for @listingMatchedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Product matched and offers recalculated.'**
  String get listingMatchedSuccess;

  /// No description provided for @listingRejectedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Listing excluded.'**
  String get listingRejectedSuccess;

  /// No description provided for @noProductsToCompare.
  ///
  /// In en, this message translates to:
  /// **'No products to compare'**
  String get noProductsToCompare;

  /// No description provided for @comparison.
  ///
  /// In en, this message translates to:
  /// **'Comparison'**
  String get comparison;

  /// No description provided for @bestPrice.
  ///
  /// In en, this message translates to:
  /// **'Best price'**
  String get bestPrice;

  /// No description provided for @noAlertsYet.
  ///
  /// In en, this message translates to:
  /// **'No alerts yet'**
  String get noAlertsYet;

  /// No description provided for @managePriceAlerts.
  ///
  /// In en, this message translates to:
  /// **'We\'ll let you know when a price reaches your target'**
  String get managePriceAlerts;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @requirementsHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us what you need'**
  String get requirementsHeroTitle;

  /// No description provided for @requirementsHeroDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose your priorities and preferences, and we\'ll find the best options for your budget from Egyptian stores.'**
  String get requirementsHeroDescription;

  /// No description provided for @priorityHeading.
  ///
  /// In en, this message translates to:
  /// **'Top priority'**
  String get priorityHeading;

  /// No description provided for @chooseOne.
  ///
  /// In en, this message translates to:
  /// **'Choose one'**
  String get chooseOne;

  /// No description provided for @desktopBuildExplanation.
  ///
  /// In en, this message translates to:
  /// **'A desktop PC is made of separate components, so we choose each part individually to fit your budget.'**
  String get desktopBuildExplanation;

  /// No description provided for @finderExactStorageHint.
  ///
  /// In en, this message translates to:
  /// **'Storage must match the selected capacity exactly; larger drives are not substituted.'**
  String get finderExactStorageHint;

  /// No description provided for @marketPreferencesDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose whether to prioritize total price and value.'**
  String get marketPreferencesDescription;

  /// No description provided for @noPreference.
  ///
  /// In en, this message translates to:
  /// **'No preference'**
  String get noPreference;

  /// No description provided for @brandPreference.
  ///
  /// In en, this message translates to:
  /// **'Brand preference'**
  String get brandPreference;

  /// No description provided for @marketPreferences.
  ///
  /// In en, this message translates to:
  /// **'Egyptian market preferences'**
  String get marketPreferences;

  /// No description provided for @smartBuildAssistant.
  ///
  /// In en, this message translates to:
  /// **'Smart build assistant'**
  String get smartBuildAssistant;

  /// No description provided for @buildWithinBudget.
  ///
  /// In en, this message translates to:
  /// **'Build your PC\nwithin your budget'**
  String get buildWithinBudget;

  /// No description provided for @buildHeroDescription.
  ///
  /// In en, this message translates to:
  /// **'Set your budget and needs, and we\'ll choose compatible parts at the best prices in Egypt.'**
  String get buildHeroDescription;

  /// No description provided for @laptopsForGamingBudget.
  ///
  /// In en, this message translates to:
  /// **'For a 65,000 EGP budget and gaming'**
  String get laptopsForGamingBudget;

  /// No description provided for @allLaptops.
  ///
  /// In en, this message translates to:
  /// **'All laptops'**
  String get allLaptops;

  /// No description provided for @livePriceDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Every price has a source and verified update time. We never present an outdated price as live.'**
  String get livePriceDisclaimer;

  /// No description provided for @activeStores.
  ///
  /// In en, this message translates to:
  /// **'Active stores'**
  String get activeStores;

  /// No description provided for @trackedOffer.
  ///
  /// In en, this message translates to:
  /// **'Tracked offers'**
  String get trackedOffer;

  /// No description provided for @lastUpdate.
  ///
  /// In en, this message translates to:
  /// **'Last updated'**
  String get lastUpdate;

  /// No description provided for @smartRecommendation.
  ///
  /// In en, this message translates to:
  /// **'Smart pick'**
  String get smartRecommendation;

  /// No description provided for @availableInStores.
  ///
  /// In en, this message translates to:
  /// **'Available at {count} stores'**
  String availableInStores(String count);

  /// No description provided for @sortResults.
  ///
  /// In en, this message translates to:
  /// **'Sort results'**
  String get sortResults;

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// No description provided for @sortRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended for you'**
  String get sortRecommended;

  /// No description provided for @sortPriceLow.
  ///
  /// In en, this message translates to:
  /// **'Lowest price'**
  String get sortPriceLow;

  /// No description provided for @sortPriceHigh.
  ///
  /// In en, this message translates to:
  /// **'Highest price'**
  String get sortPriceHigh;

  /// No description provided for @sortDiscount.
  ///
  /// In en, this message translates to:
  /// **'Biggest discount'**
  String get sortDiscount;

  /// No description provided for @popularSearchesThisWeek.
  ///
  /// In en, this message translates to:
  /// **'Most searched this week'**
  String get popularSearchesThisWeek;

  /// No description provided for @browseByCategory.
  ///
  /// In en, this message translates to:
  /// **'Browse by category'**
  String get browseByCategory;

  /// No description provided for @trendingNow.
  ///
  /// In en, this message translates to:
  /// **'Trending now'**
  String get trendingNow;

  /// No description provided for @offersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} offers'**
  String offersCount(String count);

  /// No description provided for @brandName.
  ///
  /// In en, this message translates to:
  /// **'Tagme3a'**
  String get brandName;

  /// No description provided for @brandTagline.
  ///
  /// In en, this message translates to:
  /// **'Build smarter. Save more.'**
  String get brandTagline;

  /// No description provided for @alertsNotificationsInfo.
  ///
  /// In en, this message translates to:
  /// **'All alerts are delivered through notifications.'**
  String get alertsNotificationsInfo;

  /// No description provided for @priceMonitoringDescription.
  ///
  /// In en, this message translates to:
  /// **'We check prices on a schedule and notify you when they reach your target.'**
  String get priceMonitoringDescription;

  /// No description provided for @priceMonitoringTitle.
  ///
  /// In en, this message translates to:
  /// **'Price tracking and alerts'**
  String get priceMonitoringTitle;

  /// No description provided for @allAlertsEnabledBadge.
  ///
  /// In en, this message translates to:
  /// **'All enabled'**
  String get allAlertsEnabledBadge;

  /// No description provided for @someAlertsEnabledBadge.
  ///
  /// In en, this message translates to:
  /// **'Partially enabled'**
  String get someAlertsEnabledBadge;

  /// No description provided for @activeAlert.
  ///
  /// In en, this message translates to:
  /// **'Active alert'**
  String get activeAlert;

  /// No description provided for @trackedProduct.
  ///
  /// In en, this message translates to:
  /// **'Tracked product'**
  String get trackedProduct;

  /// No description provided for @allAlertsWorkingMessage.
  ///
  /// In en, this message translates to:
  /// **'All alerts are active. We\'ll notify you as soon as a price drops.'**
  String get allAlertsWorkingMessage;

  /// No description provided for @someAlertsStoppedMessage.
  ///
  /// In en, this message translates to:
  /// **'Some alerts are paused. Turn them on so you don\'t miss a deal.'**
  String get someAlertsStoppedMessage;

  /// No description provided for @allAlertsEnabledNotice.
  ///
  /// In en, this message translates to:
  /// **'All alerts enabled'**
  String get allAlertsEnabledNotice;

  /// No description provided for @allAlertsPausedNotice.
  ///
  /// In en, this message translates to:
  /// **'All alerts paused'**
  String get allAlertsPausedNotice;

  /// No description provided for @disableAllAlerts.
  ///
  /// In en, this message translates to:
  /// **'Disable all'**
  String get disableAllAlerts;

  /// No description provided for @enableAllAlerts.
  ///
  /// In en, this message translates to:
  /// **'Enable all'**
  String get enableAllAlerts;

  /// No description provided for @alertAtAnyPriceDrop.
  ///
  /// In en, this message translates to:
  /// **'Alert me about any price drop'**
  String get alertAtAnyPriceDrop;

  /// No description provided for @targetPriceAmount.
  ///
  /// In en, this message translates to:
  /// **'Target: {amount}'**
  String targetPriceAmount(String amount);

  /// No description provided for @targetReached.
  ///
  /// In en, this message translates to:
  /// **'Target price reached 🎉'**
  String get targetReached;

  /// No description provided for @amountRemainingToTarget.
  ///
  /// In en, this message translates to:
  /// **'{amount} remaining to target'**
  String amountRemainingToTarget(String amount);

  /// No description provided for @discountPercent.
  ///
  /// In en, this message translates to:
  /// **'Down {percent}%'**
  String discountPercent(String percent);

  /// No description provided for @viewProduct.
  ///
  /// In en, this message translates to:
  /// **'View product'**
  String get viewProduct;

  /// No description provided for @productDetailsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Product details are currently unavailable.'**
  String get productDetailsUnavailable;

  /// No description provided for @laptopsPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Find your laptop'**
  String get laptopsPageTitle;

  /// No description provided for @laptopsPageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Smart recommendations based on your needs and budget'**
  String get laptopsPageSubtitle;

  /// No description provided for @bestLaptopPicks.
  ///
  /// In en, this message translates to:
  /// **'Top picks for you'**
  String get bestLaptopPicks;

  /// No description provided for @rankedByMatch.
  ///
  /// In en, this message translates to:
  /// **'Ranked by match'**
  String get rankedByMatch;

  /// No description provided for @noLaptopMatch.
  ///
  /// In en, this message translates to:
  /// **'No matching laptops'**
  String get noLaptopMatch;

  /// No description provided for @adjustLaptopFilters.
  ///
  /// In en, this message translates to:
  /// **'Try increasing your budget, choosing another use, or including imported models.'**
  String get adjustLaptopFilters;

  /// No description provided for @resetLaptopFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get resetLaptopFilters;

  /// No description provided for @laptopRecommendationDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Recommendations consider performance for your use, local availability, and value for money. Prices are indicative.'**
  String get laptopRecommendationDisclaimer;

  /// No description provided for @laptopUseQuestion.
  ///
  /// In en, this message translates to:
  /// **'What will you use it for?'**
  String get laptopUseQuestion;

  /// No description provided for @laptopUsePrompt.
  ///
  /// In en, this message translates to:
  /// **'We\'ll rank the best models for you'**
  String get laptopUsePrompt;

  /// No description provided for @yourBudgetLabel.
  ///
  /// In en, this message translates to:
  /// **'Your budget'**
  String get yourBudgetLabel;

  /// No description provided for @localStockOnly.
  ///
  /// In en, this message translates to:
  /// **'Locally available only'**
  String get localStockOnly;

  /// No description provided for @noImportWait.
  ///
  /// In en, this message translates to:
  /// **'No waiting for imports'**
  String get noImportWait;

  /// No description provided for @laptopLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load laptop recommendations.'**
  String get laptopLoadError;

  /// No description provided for @matchPercent.
  ///
  /// In en, this message translates to:
  /// **'Fit score {percent}/100'**
  String matchPercent(String percent);

  /// No description provided for @finderSpecCoverage.
  ///
  /// In en, this message translates to:
  /// **'Scored specs {percent}%'**
  String finderSpecCoverage(String percent);

  /// No description provided for @finderBuildStatus.
  ///
  /// In en, this message translates to:
  /// **'Build status'**
  String get finderBuildStatus;

  /// No description provided for @finderBuildComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get finderBuildComplete;

  /// No description provided for @finderBuildIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Incomplete'**
  String get finderBuildIncomplete;

  /// No description provided for @imported.
  ///
  /// In en, this message translates to:
  /// **'Imported'**
  String get imported;

  /// No description provided for @laptopDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your laptop match'**
  String get laptopDetailsTitle;

  /// No description provided for @laptopDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Compare details before buying'**
  String get laptopDetailsSubtitle;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @suitableForUse.
  ///
  /// In en, this message translates to:
  /// **'A good fit for {useCase}'**
  String suitableForUse(String useCase);

  /// No description provided for @laptopScoringExplanation.
  ///
  /// In en, this message translates to:
  /// **'A rule-based score from available specs, not a probability of suitability. Missing specs reduce confidence.'**
  String get laptopScoringExplanation;

  /// No description provided for @whyThisLaptop.
  ///
  /// In en, this message translates to:
  /// **'Why this laptop?'**
  String get whyThisLaptop;

  /// No description provided for @useCasePerformance.
  ///
  /// In en, this message translates to:
  /// **'Performance by use'**
  String get useCasePerformance;

  /// No description provided for @laptopMatchDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'The match score is based on specifications and use; it is not a guarantee. Check with the store before buying.'**
  String get laptopMatchDisclaimer;

  /// No description provided for @addedLaptopToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Added {laptop} to favorites'**
  String addedLaptopToFavorites(String laptop);

  /// No description provided for @bestChoice.
  ///
  /// In en, this message translates to:
  /// **'Top choice'**
  String get bestChoice;

  /// No description provided for @seeDetailsAndCompare.
  ///
  /// In en, this message translates to:
  /// **'See details and compare'**
  String get seeDetailsAndCompare;

  /// No description provided for @updatedMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {count} minutes ago'**
  String updatedMinutesAgo(String count);

  /// No description provided for @bestOffer.
  ///
  /// In en, this message translates to:
  /// **'Best offer'**
  String get bestOffer;

  /// No description provided for @lastChecked.
  ///
  /// In en, this message translates to:
  /// **'Last checked: {time}'**
  String lastChecked(String time);

  /// No description provided for @unavailableLastChecked.
  ///
  /// In en, this message translates to:
  /// **'Unavailable · last checked: {time}'**
  String unavailableLastChecked(String time);

  /// No description provided for @finderDesktopPicks.
  ///
  /// In en, this message translates to:
  /// **'Suggested PC builds'**
  String get finderDesktopPicks;

  /// No description provided for @finderLaptopPicks.
  ///
  /// In en, this message translates to:
  /// **'Top laptop picks'**
  String get finderLaptopPicks;

  /// No description provided for @requestSummary.
  ///
  /// In en, this message translates to:
  /// **'Your request'**
  String get requestSummary;

  /// No description provided for @marketPreferencesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} market preferences'**
  String marketPreferencesCount(String count);

  /// No description provided for @finderLiveSource.
  ///
  /// In en, this message translates to:
  /// **'Recommendations are from the Tagme3a service and use store prices.'**
  String get finderLiveSource;

  /// No description provided for @finderFallbackSource.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the service. These are approximate local recommendations.'**
  String get finderFallbackSource;

  /// No description provided for @finderLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get recommendations. Please try again.'**
  String get finderLoadError;

  /// No description provided for @finderPreparingRecommendations.
  ///
  /// In en, this message translates to:
  /// **'Preparing recommendations…'**
  String get finderPreparingRecommendations;

  /// No description provided for @firstChoice.
  ///
  /// In en, this message translates to:
  /// **'Top choice'**
  String get firstChoice;

  /// No description provided for @aboveBudgetBy.
  ///
  /// In en, this message translates to:
  /// **'{amount} above your budget'**
  String aboveBudgetBy(String amount);

  /// No description provided for @viewDetails.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get viewDetails;

  /// No description provided for @copyBestOfferLink.
  ///
  /// In en, this message translates to:
  /// **'Copy best offer link'**
  String get copyBestOfferLink;

  /// No description provided for @saveToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Save to favorites'**
  String get saveToFavorites;

  /// No description provided for @saveNewBuild.
  ///
  /// In en, this message translates to:
  /// **'New build'**
  String get saveNewBuild;

  /// No description provided for @saveBuildTitle.
  ///
  /// In en, this message translates to:
  /// **'Save build'**
  String get saveBuildTitle;

  /// No description provided for @buildName.
  ///
  /// In en, this message translates to:
  /// **'Build name'**
  String get buildName;

  /// No description provided for @buildNameExample.
  ///
  /// In en, this message translates to:
  /// **'e.g. Gaming build'**
  String get buildNameExample;

  /// No description provided for @saveLaptopTitle.
  ///
  /// In en, this message translates to:
  /// **'Save laptop'**
  String get saveLaptopTitle;

  /// No description provided for @addLaptopToMyBuilds.
  ///
  /// In en, this message translates to:
  /// **'Add to My Builds'**
  String get addLaptopToMyBuilds;

  /// No description provided for @laptopChoiceName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get laptopChoiceName;

  /// No description provided for @laptopNameExample.
  ///
  /// In en, this message translates to:
  /// **'e.g. Editing laptop'**
  String get laptopNameExample;

  /// No description provided for @saveUnavailableNoProductIds.
  ///
  /// In en, this message translates to:
  /// **'This recommendation can\'t be saved because it doesn\'t contain product IDs.'**
  String get saveUnavailableNoProductIds;

  /// No description provided for @savedToMyBuilds.
  ///
  /// In en, this message translates to:
  /// **'Saved \"{name}\" to My builds'**
  String savedToMyBuilds(String name);

  /// No description provided for @saveBuildError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the build: {error}'**
  String saveBuildError(String error);

  /// No description provided for @saveLaptopError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the laptop: {error}'**
  String saveLaptopError(String error);

  /// No description provided for @saveBuildFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the build. Please try again.'**
  String get saveBuildFailed;

  /// No description provided for @saveLaptopFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the laptop. Please try again.'**
  String get saveLaptopFailed;

  /// No description provided for @cancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelAction;

  /// No description provided for @saveAction.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveAction;

  /// No description provided for @bestValue.
  ///
  /// In en, this message translates to:
  /// **'Best value'**
  String get bestValue;

  /// No description provided for @higherPerformance.
  ///
  /// In en, this message translates to:
  /// **'Higher performance'**
  String get higherPerformance;

  /// No description provided for @alternativeBuild.
  ///
  /// In en, this message translates to:
  /// **'Alternative build'**
  String get alternativeBuild;

  /// No description provided for @caseOptionsCount.
  ///
  /// In en, this message translates to:
  /// **'Other case options ({count})'**
  String caseOptionsCount(String count);

  /// No description provided for @originalCase.
  ///
  /// In en, this message translates to:
  /// **'Original case'**
  String get originalCase;

  /// No description provided for @gpuOptionsCount.
  ///
  /// In en, this message translates to:
  /// **'Other GPU options ({count})'**
  String gpuOptionsCount(String count);

  /// No description provided for @originalGpu.
  ///
  /// In en, this message translates to:
  /// **'Original GPU'**
  String get originalGpu;

  /// No description provided for @compatible.
  ///
  /// In en, this message translates to:
  /// **'Compatible'**
  String get compatible;

  /// No description provided for @needsReview.
  ///
  /// In en, this message translates to:
  /// **'Needs review'**
  String get needsReview;

  /// No description provided for @partsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} parts'**
  String partsCount(String count);

  /// No description provided for @closestBuildOverBudget.
  ///
  /// In en, this message translates to:
  /// **'The closest build is over your budget by {amount}'**
  String closestBuildOverBudget(String amount);

  /// No description provided for @powerConsumption.
  ///
  /// In en, this message translates to:
  /// **'Power use'**
  String get powerConsumption;

  /// No description provided for @recommendedPsu.
  ///
  /// In en, this message translates to:
  /// **'Suggested PSU'**
  String get recommendedPsu;

  /// No description provided for @copyOfferLinkSuccess.
  ///
  /// In en, this message translates to:
  /// **'Offer link copied.'**
  String get copyOfferLinkSuccess;

  /// No description provided for @openBuildInBuilder.
  ///
  /// In en, this message translates to:
  /// **'Open build in builder'**
  String get openBuildInBuilder;

  /// No description provided for @finderPriceDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Prices are indicative and change with store availability. Confirm the final price before buying.'**
  String get finderPriceDisclaimer;

  /// No description provided for @newSearch.
  ///
  /// In en, this message translates to:
  /// **'New search'**
  String get newSearch;

  /// No description provided for @bestAvailableOffer.
  ///
  /// In en, this message translates to:
  /// **'Best available price'**
  String get bestAvailableOffer;

  /// No description provided for @unknownCategory.
  ///
  /// In en, this message translates to:
  /// **'Unspecified'**
  String get unknownCategory;

  /// No description provided for @currencyEgp.
  ///
  /// In en, this message translates to:
  /// **'EGP'**
  String get currencyEgp;

  /// No description provided for @showRecommendations.
  ///
  /// In en, this message translates to:
  /// **'Show recommendations'**
  String get showRecommendations;

  /// No description provided for @accountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountTitle;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} minutes ago'**
  String minutesAgo(String count);

  /// No description provided for @compareSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} products'**
  String compareSelectedCount(String count, String total);

  /// No description provided for @compareInstructions.
  ///
  /// In en, this message translates to:
  /// **'Prices and specifications are updated from the catalog. Compare up to {count} products side by side before buying.'**
  String compareInstructions(String count);

  /// No description provided for @compareEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Open a product or laptop and tap “Add to comparison” to compare up to four items side by side.'**
  String get compareEmptyMessage;

  /// No description provided for @specsSideBySide.
  ///
  /// In en, this message translates to:
  /// **'Specifications side by side'**
  String get specsSideBySide;

  /// No description provided for @product.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get product;

  /// No description provided for @unavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get unavailable;

  /// No description provided for @maxCompareItems.
  ///
  /// In en, this message translates to:
  /// **'Comparison is full ({count} products maximum).'**
  String maxCompareItems(String count);

  /// No description provided for @removedFromComparison.
  ///
  /// In en, this message translates to:
  /// **'Removed {product} from comparison'**
  String removedFromComparison(String product);

  /// No description provided for @addedToComparison.
  ///
  /// In en, this message translates to:
  /// **'Added {product} to comparison'**
  String addedToComparison(String product);

  /// No description provided for @notificationsEnabled.
  ///
  /// In en, this message translates to:
  /// **'Notifications are enabled on this device.'**
  String get notificationsEnabled;

  /// No description provided for @notificationsPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications in your device settings to receive price alerts.'**
  String get notificationsPermissionDenied;

  /// No description provided for @notificationsSetupFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t enable notifications right now. Please try again.'**
  String get notificationsSetupFailed;

  /// No description provided for @authUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sign-in is unavailable on this device. Continue as a guest or try again later.'**
  String get authUnavailable;

  /// No description provided for @splashRealPrices.
  ///
  /// In en, this message translates to:
  /// **'Real prices from Egyptian stores'**
  String get splashRealPrices;

  /// No description provided for @googleSignInContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get googleSignInContinue;

  /// No description provided for @googleSigningIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get googleSigningIn;

  /// No description provided for @homeLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the home page. Please try again.'**
  String get homeLoadFailed;

  /// No description provided for @catalogLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load products. Please try again.'**
  String get catalogLoadFailed;

  /// No description provided for @buildLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your build.'**
  String get buildLoadFailed;

  /// No description provided for @productLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load product details.'**
  String get productLoadFailed;

  /// No description provided for @laptopLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load laptop recommendations.'**
  String get laptopLoadFailed;

  /// No description provided for @finderChooseDevice.
  ///
  /// In en, this message translates to:
  /// **'Choose a device type first.'**
  String get finderChooseDevice;

  /// No description provided for @finderChooseUsage.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one use.'**
  String get finderChooseUsage;

  /// No description provided for @finderLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get recommendations. Please try again.'**
  String get finderLoadFailed;

  /// No description provided for @alertsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Alert updated.'**
  String get alertsUpdated;

  /// No description provided for @alertsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Alert deleted.'**
  String get alertsDeleted;

  /// No description provided for @alertsAllUpdated.
  ///
  /// In en, this message translates to:
  /// **'All alerts updated.'**
  String get alertsAllUpdated;

  /// No description provided for @alertSaved.
  ///
  /// In en, this message translates to:
  /// **'Price alert saved.'**
  String get alertSaved;

  /// No description provided for @alertsUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the alert.'**
  String get alertsUpdateFailed;

  /// No description provided for @alertsDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the alert.'**
  String get alertsDeleteFailed;

  /// No description provided for @alertsAllUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update all alerts.'**
  String get alertsAllUpdateFailed;

  /// No description provided for @alertCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create the alert.'**
  String get alertCreateFailed;

  /// No description provided for @alertSavedNotificationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Price alert saved, but device notifications couldn\'t be enabled.'**
  String get alertSavedNotificationUnavailable;

  /// No description provided for @alertSavedNotificationPermission.
  ///
  /// In en, this message translates to:
  /// **'Price alert saved. Allow notifications to receive timely alerts.'**
  String get alertSavedNotificationPermission;

  /// No description provided for @alertSavedNotificationToken.
  ///
  /// In en, this message translates to:
  /// **'Price alert saved, but a device notification token couldn\'t be retrieved.'**
  String get alertSavedNotificationToken;

  /// No description provided for @alertSavedNotificationRegistration.
  ///
  /// In en, this message translates to:
  /// **'Price alert saved, but device notifications couldn\'t be registered.'**
  String get alertSavedNotificationRegistration;

  /// No description provided for @notificationDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'The price of a product you\'re following has dropped'**
  String get notificationDefaultTitle;

  /// No description provided for @notificationOpenAction.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get notificationOpenAction;

  /// No description provided for @notificationOpenCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check the notification that opened the app.'**
  String get notificationOpenCheckFailed;

  /// No description provided for @notificationRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore this device\'s notification registration.'**
  String get notificationRestoreFailed;

  /// No description provided for @notificationRegistrationFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t register this device for notifications.'**
  String get notificationRegistrationFailed;

  /// No description provided for @notificationProductUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The product link in this notification is unavailable.'**
  String get notificationProductUnavailable;

  /// No description provided for @notificationProductOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the product from this notification.'**
  String get notificationProductOpenFailed;

  /// No description provided for @resetPasswordEmailSent.
  ///
  /// In en, this message translates to:
  /// **'A password reset link was sent to your email.'**
  String get resetPasswordEmailSent;

  /// No description provided for @genericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get genericError;

  /// No description provided for @authInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get authInvalidEmail;

  /// No description provided for @authUserDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account is disabled. Contact support.'**
  String get authUserDisabled;

  /// No description provided for @authInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'The email or password is incorrect.'**
  String get authInvalidCredentials;

  /// No description provided for @authEmailAlreadyInUse.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered. Try signing in.'**
  String get authEmailAlreadyInUse;

  /// No description provided for @authWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Your password must be at least 6 characters.'**
  String get authWeakPassword;

  /// No description provided for @authTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a moment and try again.'**
  String get authTooManyRequests;

  /// No description provided for @authNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect to the internet.'**
  String get authNetworkError;

  /// No description provided for @authMethodDisabled.
  ///
  /// In en, this message translates to:
  /// **'This sign-in method is disabled.'**
  String get authMethodDisabled;

  /// No description provided for @authDifferentCredential.
  ///
  /// In en, this message translates to:
  /// **'This email uses another sign-in method. Try signing in with email.'**
  String get authDifferentCredential;

  /// No description provided for @authRecentLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to continue.'**
  String get authRecentLoginRequired;

  /// No description provided for @finderIntegratedGraphics.
  ///
  /// In en, this message translates to:
  /// **'Integrated graphics'**
  String get finderIntegratedGraphics;

  /// No description provided for @finderLaptopScreen13to14.
  ///
  /// In en, this message translates to:
  /// **'13–14 inches'**
  String get finderLaptopScreen13to14;

  /// No description provided for @finderLaptopScreen15to16.
  ///
  /// In en, this message translates to:
  /// **'15–16 inches'**
  String get finderLaptopScreen15to16;

  /// No description provided for @finderLaptopScreen17plus.
  ///
  /// In en, this message translates to:
  /// **'17 inches or larger'**
  String get finderLaptopScreen17plus;

  /// No description provided for @buildPsuWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Recommended by Tagme3a'**
  String get buildPsuWarningTitle;

  /// No description provided for @buildPsuWarningMessage.
  ///
  /// In en, this message translates to:
  /// **'{gpu} uses {watts}W and needs at least a 750W power supply. We recommend 850W for extra headroom.'**
  String buildPsuWarningMessage(String gpu, String watts);

  /// No description provided for @buildPsuUpgrade.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to an 850W power supply'**
  String get buildPsuUpgrade;

  /// No description provided for @buildMissingPsuTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a power supply'**
  String get buildMissingPsuTitle;

  /// No description provided for @buildMissingPsuMessage.
  ///
  /// In en, this message translates to:
  /// **'No power supply is selected. Estimated power use will be calculated once you add one.'**
  String get buildMissingPsuMessage;

  /// No description provided for @laptopReasonGamingPerformance.
  ///
  /// In en, this message translates to:
  /// **'Strong gaming performance with {gpu}'**
  String laptopReasonGamingPerformance(String gpu);

  /// No description provided for @laptopReasonHighRefresh.
  ///
  /// In en, this message translates to:
  /// **'High-refresh display suited to gaming'**
  String get laptopReasonHighRefresh;

  /// No description provided for @laptopReasonEngineeringCpu.
  ///
  /// In en, this message translates to:
  /// **'{processor} processor for engineering software'**
  String laptopReasonEngineeringCpu(String processor);

  /// No description provided for @laptopReasonLargeProjects.
  ///
  /// In en, this message translates to:
  /// **'{ram} for large projects'**
  String laptopReasonLargeProjects(String ram);

  /// No description provided for @laptopReasonEditingGpu.
  ///
  /// In en, this message translates to:
  /// **'Suitable for editing with {gpu}'**
  String laptopReasonEditingGpu(String gpu);

  /// No description provided for @laptopReasonAccurateDisplay.
  ///
  /// In en, this message translates to:
  /// **'{display} display with accurate colors'**
  String laptopReasonAccurateDisplay(String display);

  /// No description provided for @laptopReasonRenderingMemory.
  ///
  /// In en, this message translates to:
  /// **'{ram} for rendering scenes'**
  String laptopReasonRenderingMemory(String ram);

  /// No description provided for @laptopReason3dGpu.
  ///
  /// In en, this message translates to:
  /// **'{gpu} accelerates 3D design'**
  String laptopReason3dGpu(String gpu);

  /// No description provided for @laptopReasonStudentValue.
  ///
  /// In en, this message translates to:
  /// **'Good value for study and everyday use'**
  String get laptopReasonStudentValue;

  /// No description provided for @laptopReasonLightweight.
  ///
  /// In en, this message translates to:
  /// **'Lightweight with balanced performance'**
  String get laptopReasonLightweight;

  /// No description provided for @laptopReasonLocalStock.
  ///
  /// In en, this message translates to:
  /// **'Available locally without import delays'**
  String get laptopReasonLocalStock;

  /// No description provided for @laptopReasonUnderBudget.
  ///
  /// In en, this message translates to:
  /// **'Below your budget with room to save'**
  String get laptopReasonUnderBudget;

  /// No description provided for @laptopReasonStrongValue.
  ///
  /// In en, this message translates to:
  /// **'Strong performance for the price'**
  String get laptopReasonStrongValue;

  /// No description provided for @finderOverBudgetWarning.
  ///
  /// In en, this message translates to:
  /// **'{amount} EGP over your budget'**
  String finderOverBudgetWarning(String amount);

  /// No description provided for @finderUnavailableWarning.
  ///
  /// In en, this message translates to:
  /// **'Currently unavailable locally'**
  String get finderUnavailableWarning;

  /// No description provided for @finderPsuIssue.
  ///
  /// In en, this message translates to:
  /// **'Review the power supply recommendation for this build.'**
  String get finderPsuIssue;

  /// No description provided for @finderIssueDuplicateCategory.
  ///
  /// In en, this message translates to:
  /// **'More than one component was selected for the same category.'**
  String get finderIssueDuplicateCategory;

  /// No description provided for @finderIssueUnsupportedCategory.
  ///
  /// In en, this message translates to:
  /// **'This product category cannot be used in a PC build.'**
  String get finderIssueUnsupportedCategory;

  /// No description provided for @finderIssueMissingComponent.
  ///
  /// In en, this message translates to:
  /// **'Required to complete the build: {component}.'**
  String finderIssueMissingComponent(String component);

  /// No description provided for @finderIssueCpuSocketMismatch.
  ///
  /// In en, this message translates to:
  /// **'The processor and motherboard sockets are incompatible.'**
  String get finderIssueCpuSocketMismatch;

  /// No description provided for @finderIssueCpuSocketUnknown.
  ///
  /// In en, this message translates to:
  /// **'Processor or motherboard socket details are missing, so compatibility could not be verified.'**
  String get finderIssueCpuSocketUnknown;

  /// No description provided for @finderIssueRamCapacityFallback.
  ///
  /// In en, this message translates to:
  /// **'The requested RAM capacity is unavailable; using the closest available size.'**
  String get finderIssueRamCapacityFallback;

  /// No description provided for @finderIssueRamTypeMismatch.
  ///
  /// In en, this message translates to:
  /// **'The memory type is incompatible with the motherboard.'**
  String get finderIssueRamTypeMismatch;

  /// No description provided for @finderIssueCpuMemoryMismatch.
  ///
  /// In en, this message translates to:
  /// **'The processor memory type is incompatible with the motherboard.'**
  String get finderIssueCpuMemoryMismatch;

  /// No description provided for @finderIssueRamTypeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Memory type details are missing, so compatibility could not be verified.'**
  String get finderIssueRamTypeUnknown;

  /// No description provided for @finderIssueMotherboardFormFactorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Motherboard form factor details are missing, so case fit could not be verified.'**
  String get finderIssueMotherboardFormFactorUnknown;

  /// No description provided for @finderIssueCaseFormFactorMismatch.
  ///
  /// In en, this message translates to:
  /// **'The motherboard form factor is incompatible with the selected case.'**
  String get finderIssueCaseFormFactorMismatch;

  /// No description provided for @finderIssueCaseFormFactorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Case form-factor support is missing, so motherboard fit could not be verified.'**
  String get finderIssueCaseFormFactorUnknown;

  /// No description provided for @finderIssueGpuTooLong.
  ///
  /// In en, this message translates to:
  /// **'The graphics card exceeds the case length clearance.'**
  String get finderIssueGpuTooLong;

  /// No description provided for @finderIssueCoolerSocketMismatch.
  ///
  /// In en, this message translates to:
  /// **'The cooler does not support the processor socket.'**
  String get finderIssueCoolerSocketMismatch;

  /// No description provided for @finderIssueCoolerSocketUnknown.
  ///
  /// In en, this message translates to:
  /// **'Cooler socket support is missing, so compatibility could not be verified.'**
  String get finderIssueCoolerSocketUnknown;

  /// No description provided for @finderIssueCoolerTooTall.
  ///
  /// In en, this message translates to:
  /// **'The cooler exceeds the case height clearance.'**
  String get finderIssueCoolerTooTall;

  /// No description provided for @finderIssueCoolerUndersized.
  ///
  /// In en, this message translates to:
  /// **'The cooler is rated below the processor\'s power requirement.'**
  String get finderIssueCoolerUndersized;

  /// No description provided for @finderIssuePowerEstimateIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Processor or graphics card power details are missing, so power supply headroom could not be verified.'**
  String get finderIssuePowerEstimateIncomplete;

  /// No description provided for @finderIssueGpuPowerReference.
  ///
  /// In en, this message translates to:
  /// **'Reference graphics card power is used because exact card power is unavailable; actual power may vary by model.'**
  String get finderIssueGpuPowerReference;

  /// No description provided for @finderIssuePsuWattageUnknown.
  ///
  /// In en, this message translates to:
  /// **'Power supply wattage is missing, so available headroom could not be verified.'**
  String get finderIssuePsuWattageUnknown;

  /// No description provided for @finderIssuePsuUndersized.
  ///
  /// In en, this message translates to:
  /// **'The selected power supply does not provide the recommended headroom.'**
  String get finderIssuePsuUndersized;

  /// No description provided for @finderIssuePsuConnectors.
  ///
  /// In en, this message translates to:
  /// **'The power supply does not provide the graphics card\'s required power connectors.'**
  String get finderIssuePsuConnectors;

  /// No description provided for @viewCompatibilityDetails.
  ///
  /// In en, this message translates to:
  /// **'View compatibility details'**
  String get viewCompatibilityDetails;

  /// No description provided for @finderIssueStorageNoM2.
  ///
  /// In en, this message translates to:
  /// **'NVMe storage requires an M.2 slot, but the motherboard has none.'**
  String get finderIssueStorageNoM2;

  /// No description provided for @finderIssueStorageNoSata.
  ///
  /// In en, this message translates to:
  /// **'SATA storage requires a SATA port, but the motherboard has none.'**
  String get finderIssueStorageNoSata;

  /// No description provided for @finderIssueMissingCooler.
  ///
  /// In en, this message translates to:
  /// **'A high-power processor is selected without an aftermarket cooler. Confirm that a stock cooler is included.'**
  String get finderIssueMissingCooler;

  /// No description provided for @finderIssueNoEligibleOffer.
  ///
  /// In en, this message translates to:
  /// **'No eligible merchant offer is available for this component.'**
  String get finderIssueNoEligibleOffer;

  /// No description provided for @finderIssueGeneric.
  ///
  /// In en, this message translates to:
  /// **'Review this build compatibility detail before purchasing.'**
  String get finderIssueGeneric;

  /// No description provided for @finderApiGpuReason.
  ///
  /// In en, this message translates to:
  /// **'{value} graphics is a key factor for {usage} workloads.'**
  String finderApiGpuReason(String value, String usage);

  /// No description provided for @finderApiCpuReason.
  ///
  /// In en, this message translates to:
  /// **'{value} provides the processing headroom needed for {usage}.'**
  String finderApiCpuReason(String value, String usage);

  /// No description provided for @finderApiRamReason.
  ///
  /// In en, this message translates to:
  /// **'{value} of memory supports {usage} multitasking.'**
  String finderApiRamReason(String value, String usage);

  /// No description provided for @finderApiStorageReason.
  ///
  /// In en, this message translates to:
  /// **'{value} of storage leaves room for large files and projects.'**
  String finderApiStorageReason(String value);

  /// No description provided for @finderApiDisplayReason.
  ///
  /// In en, this message translates to:
  /// **'{value} display suits {usage} workloads.'**
  String finderApiDisplayReason(String value, String usage);

  /// No description provided for @finderApiPortabilityReason.
  ///
  /// In en, this message translates to:
  /// **'{value} keeps the laptop easy to carry.'**
  String finderApiPortabilityReason(String value);

  /// No description provided for @finderApiBatteryReason.
  ///
  /// In en, this message translates to:
  /// **'{value} battery supports longer unplugged sessions.'**
  String finderApiBatteryReason(String value);

  /// No description provided for @finderApiFitsBudgetReason.
  ///
  /// In en, this message translates to:
  /// **'Fits your {budget} EGP budget with {remaining} EGP to spare.'**
  String finderApiFitsBudgetReason(String budget, String remaining);

  /// No description provided for @finderApiOverBudgetReason.
  ///
  /// In en, this message translates to:
  /// **'No suitable laptop fit the budget; this alternative is {amount} EGP over.'**
  String finderApiOverBudgetReason(String amount);

  /// No description provided for @finderBudgetLowerOption.
  ///
  /// In en, this message translates to:
  /// **'A suitable option is available at {amount} if you want to spend less.'**
  String finderBudgetLowerOption(String amount);

  /// No description provided for @finderBudgetUpperOption.
  ///
  /// In en, this message translates to:
  /// **'A suitable option is available at {amount} for a higher budget.'**
  String finderBudgetUpperOption(String amount);

  /// No description provided for @finderBudgetMinimum.
  ///
  /// In en, this message translates to:
  /// **'Move your budget higher: the minimum for a suitable option is {amount}.'**
  String finderBudgetMinimum(String amount);

  /// No description provided for @finderApiMedianReason.
  ///
  /// In en, this message translates to:
  /// **'Priced {percent}% below the median matching laptop.'**
  String finderApiMedianReason(String percent);

  /// No description provided for @finderApiMissingSpecWarning.
  ///
  /// In en, this message translates to:
  /// **'{label} is missing from the curated specifications and was not scored.'**
  String finderApiMissingSpecWarning(String label);

  /// No description provided for @finderApiUnknownSpecWarning.
  ///
  /// In en, this message translates to:
  /// **'{label} value “{value}” is not in the scoring table and was not scored.'**
  String finderApiUnknownSpecWarning(String label, String value);

  /// No description provided for @finderApiSpecCoverageWarning.
  ///
  /// In en, this message translates to:
  /// **'Specification coverage is {percent}%. Add more details for a more confident score.'**
  String finderApiSpecCoverageWarning(String percent);

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// No description provided for @unknownTime.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknownTime;

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} hours ago'**
  String hoursAgo(String count);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} days ago'**
  String daysAgo(String count);

  /// No description provided for @monthsAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} months ago'**
  String monthsAgo(String count);

  /// No description provided for @openSavedBuild.
  ///
  /// In en, this message translates to:
  /// **'Open build'**
  String get openSavedBuild;

  /// No description provided for @backendDebugTitle.
  ///
  /// In en, this message translates to:
  /// **'Backend connection test'**
  String get backendDebugTitle;

  /// No description provided for @backendDebugHelp.
  ///
  /// In en, this message translates to:
  /// **'For an emulator use 10.0.2.2; for a real device use your computer\'s IP on the same network.'**
  String get backendDebugHelp;

  /// No description provided for @backendBaseUrl.
  ///
  /// In en, this message translates to:
  /// **'Backend base URL'**
  String get backendBaseUrl;

  /// No description provided for @copyIdToken.
  ///
  /// In en, this message translates to:
  /// **'Copy ID token'**
  String get copyIdToken;

  /// No description provided for @copyFcmToken.
  ///
  /// In en, this message translates to:
  /// **'Copy FCM token'**
  String get copyFcmToken;

  /// No description provided for @testAuthMe.
  ///
  /// In en, this message translates to:
  /// **'Test /auth/me'**
  String get testAuthMe;

  /// No description provided for @testAuthSync.
  ///
  /// In en, this message translates to:
  /// **'Test /auth/sync'**
  String get testAuthSync;

  /// No description provided for @backendDebugReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to test the backend connection.'**
  String get backendDebugReady;

  /// No description provided for @backendUrlRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the backend URL first.'**
  String get backendUrlRequired;

  /// No description provided for @backendDebugRunning.
  ///
  /// In en, this message translates to:
  /// **'Running…'**
  String get backendDebugRunning;

  /// No description provided for @backendDebugFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed: {error}'**
  String backendDebugFailed(String error);

  /// No description provided for @firebaseIdTokenCopied.
  ///
  /// In en, this message translates to:
  /// **'Firebase ID token copied to the clipboard.'**
  String get firebaseIdTokenCopied;

  /// No description provided for @requestFcmTokenInProgress.
  ///
  /// In en, this message translates to:
  /// **'Requesting notification permission and fetching the FCM token…'**
  String get requestFcmTokenInProgress;

  /// No description provided for @fcmTokenNotReturned.
  ///
  /// In en, this message translates to:
  /// **'No token was returned.'**
  String get fcmTokenNotReturned;

  /// No description provided for @fcmTokenUnavailable.
  ///
  /// In en, this message translates to:
  /// **'FCM token unavailable\npermission={status}\n{error}'**
  String fcmTokenUnavailable(String status, String error);

  /// No description provided for @fcmTokenCopied.
  ///
  /// In en, this message translates to:
  /// **'FCM token copied\npermission={status}\nAPNs={apns}\n{token}'**
  String fcmTokenCopied(String status, String apns, String token);

  /// No description provided for @fcmTokenCopiedAndRegistered.
  ///
  /// In en, this message translates to:
  /// **'FCM token copied and device registered\npermission={status}\nAPNs={apns}\n{token}'**
  String fcmTokenCopiedAndRegistered(String status, String apns, String token);

  /// No description provided for @fcmTokenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t fetch the FCM token: {error}'**
  String fcmTokenFailed(String error);

  /// No description provided for @unknownMerchant.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get unknownMerchant;

  /// No description provided for @reviewRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t complete the request. Please try again.'**
  String get reviewRequestFailed;

  /// No description provided for @reviewLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the review queue. Please try again.'**
  String get reviewLoadFailed;

  /// No description provided for @savedBuildDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the saved recommendation.'**
  String get savedBuildDeleteFailed;

  /// No description provided for @productPriceCoverage.
  ///
  /// In en, this message translates to:
  /// **'Price comparison from {count} stores · {category}'**
  String productPriceCoverage(String count, String category);

  /// No description provided for @productAvailableDescription.
  ///
  /// In en, this message translates to:
  /// **'{name} by {brand} is available from {count} Egyptian stores with updated prices.'**
  String productAvailableDescription(String name, String brand, String count);

  /// No description provided for @productDescriptionFallback.
  ///
  /// In en, this message translates to:
  /// **'{name} by {brand}.'**
  String productDescriptionFallback(String name, String brand);

  /// No description provided for @productBadgeVerifiedPrice.
  ///
  /// In en, this message translates to:
  /// **'Verified price'**
  String get productBadgeVerifiedPrice;

  /// No description provided for @productBadgeBestCoverage.
  ///
  /// In en, this message translates to:
  /// **'Broad store coverage'**
  String get productBadgeBestCoverage;

  /// No description provided for @specYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get specYes;

  /// No description provided for @specNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get specNo;

  /// No description provided for @priceDropTitle.
  ///
  /// In en, this message translates to:
  /// **'Price dropped for {product}'**
  String priceDropTitle(String product);

  /// No description provided for @priceDropNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Now {current} instead of {previous} (down {percent}%).'**
  String priceDropNotificationBody(
    String current,
    String previous,
    String percent,
  );

  /// No description provided for @priceTargetNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'The price is now {current} and has reached your target.'**
  String priceTargetNotificationBody(String current);

  /// No description provided for @priceUpdateNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'The price is now {current}.'**
  String priceUpdateNotificationBody(String current);

  /// No description provided for @notCheckedYet.
  ///
  /// In en, this message translates to:
  /// **'Not checked yet'**
  String get notCheckedYet;

  /// No description provided for @checkedRecently.
  ///
  /// In en, this message translates to:
  /// **'Checked recently'**
  String get checkedRecently;

  /// No description provided for @unknownProduct.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get unknownProduct;

  /// No description provided for @unknownUser.
  ///
  /// In en, this message translates to:
  /// **'Tagme3a user'**
  String get unknownUser;

  /// No description provided for @recommendationExplanation.
  ///
  /// In en, this message translates to:
  /// **'Why this recommendation?'**
  String get recommendationExplanation;

  /// No description provided for @merchantOffer.
  ///
  /// In en, this message translates to:
  /// **'Merchant offer'**
  String get merchantOffer;

  /// No description provided for @builderExplanationFallback.
  ///
  /// In en, this message translates to:
  /// **'Based on the requested use case, budget and compatibility checks.'**
  String get builderExplanationFallback;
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
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'ar':
      {
        switch (locale.countryCode) {
          case 'EG':
            return AppLocalizationsArEg();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
