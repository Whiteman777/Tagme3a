// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Tagme3a';

  @override
  String get language => 'Language';

  @override
  String get languageSubtitle => 'Choose your app language';

  @override
  String get english => 'English';

  @override
  String get arabicEgypt => 'العربية (مصر)';

  @override
  String get languageSaveError =>
      'Couldn\'t save the language preference. Please try again.';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get skip => 'Skip';

  @override
  String get next => 'Next';

  @override
  String get startNow => 'Get started';

  @override
  String get quickAccess => 'Quick access';

  @override
  String get settings => 'Settings';

  @override
  String get priceAlerts => 'Price alerts';

  @override
  String get favorites => 'Favorites';

  @override
  String get comparisons => 'Comparisons';

  @override
  String get priceHistory => 'Price history';

  @override
  String get accountDetails => 'Account details';

  @override
  String get accountDetailsHint => 'Name, email, phone number';

  @override
  String get notifications => 'Notifications';

  @override
  String get priceAndOfferNotifications => 'Price and offer notifications';

  @override
  String get enabled => 'Enabled';

  @override
  String get reviewListings => 'Listing review';

  @override
  String get reviewerTools => 'Tools for reviewers and administrators';

  @override
  String get helpAndSupport => 'Help and support';

  @override
  String get faqContact => 'Frequently asked questions and contact';

  @override
  String get aboutTagme3a => 'About Tagme3a';

  @override
  String get signOut => 'Sign out';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountMessage =>
      'This permanently deletes your account, saved builds, alerts, favorites, and profile data. This can\'t be undone.';

  @override
  String get accountDeleted => 'Your account has been deleted.';

  @override
  String get accountDeletionFailed =>
      'Couldn\'t delete your account. Please try again.';

  @override
  String get accountDeletionLocalCleanupFailed =>
      'Your account was deleted, but some data couldn\'t be cleared from this device.';

  @override
  String get helpPrompt => 'How can we help?';

  @override
  String get helpDescription =>
      'Help based on product and price information available in Tagme3a.';

  @override
  String get done => 'Done';

  @override
  String get languageChanged => 'Language updated';

  @override
  String get home => 'Home';

  @override
  String get store => 'Store';

  @override
  String get myBuilds => 'My builds';

  @override
  String get myAccount => 'Account';

  @override
  String get buildYourPc => 'Build your PC';

  @override
  String get startBuildingNow => 'Start your build now';

  @override
  String get search => 'Search';

  @override
  String get alerts => 'Alerts';

  @override
  String get searchPartsPrompt =>
      'Search for a CPU, graphics card, laptop or store';

  @override
  String get goodMorning => 'Good morning';

  @override
  String get readyToBuild => 'Ready to build your dream PC at the best price?';

  @override
  String get categoriesAndDevices => 'PC parts and devices';

  @override
  String get choosePartStartBuild => 'Choose a part and start your build';

  @override
  String get viewAll => 'View all';

  @override
  String get todaysTopDeals => 'Today\'s best deals';

  @override
  String updatedPricesFromStores(String count) {
    return 'Updated prices from $count trusted stores';
  }

  @override
  String get selectedLaptops => 'Laptops picked for you';

  @override
  String get errorLoadingPrices => 'Couldn\'t load prices';

  @override
  String get checkConnectionRetry => 'Check your connection and try again.';

  @override
  String get retry => 'Retry';

  @override
  String get onboardingCompareTitle => 'Compare prices in one place';

  @override
  String get onboardingCompareBody =>
      'Find the best offers from trusted local stores.';

  @override
  String get onboardingCompatibilityTitle => 'Build with compatible parts';

  @override
  String get onboardingCompatibilityBody =>
      'Check compatibility before choosing your components.';

  @override
  String get onboardingBestPriceTitle => 'Never miss a better price';

  @override
  String get onboardingBestPriceBody =>
      'Track prices and get notified when they drop.';

  @override
  String onboardingStep(String current, String total) {
    return '$current of $total';
  }

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get name => 'Name';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get continueAsGuest => 'Continue as guest';

  @override
  String get signIn => 'Sign in';

  @override
  String get createAccount => 'Create account';

  @override
  String get back => 'Back';

  @override
  String get welcomeTagme3a => 'Welcome to Tagme3a';

  @override
  String get createYourAccount => 'Create your account in a minute';

  @override
  String get saveBuildsAlerts => 'Sign in to save your builds.';

  @override
  String get signUpSaveBuilds => 'Create an account to save your builds.';

  @override
  String get fullName => 'Full name';

  @override
  String get passwordHint => 'At least 6 characters';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get createAccountAction => 'Create account';

  @override
  String get signInAction => 'Sign in';

  @override
  String get or => 'OR';

  @override
  String get termsNotice =>
      'By creating an account, you agree to the Terms of Use and Privacy Policy.';

  @override
  String get enterEmailFirst => 'Enter your email address first.';

  @override
  String get resetPassword => 'Reset password';

  @override
  String resetPasswordLink(String email) {
    return 'We\'ll send a reset link to $email';
  }

  @override
  String get sendLink => 'Send link';

  @override
  String get enterName => 'Enter your name.';

  @override
  String get enterEmail => 'Enter your email address.';

  @override
  String get invalidEmail => 'Enter a valid email address.';

  @override
  String get enterPassword => 'Enter your password.';

  @override
  String get passwordTooShort => 'Password must be at least 6 characters.';

  @override
  String get signInAgain => 'You can sign in again at any time.';

  @override
  String get logoutConfirmation => 'Sign out?';

  @override
  String get catalogTitle => 'Store';

  @override
  String get catalogSubtitle => 'Live prices from Egypt\'s top stores';

  @override
  String get catalogSearchHint => 'Search by name, brand or category...';

  @override
  String productsCount(String count) {
    return '$count products';
  }

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get catalogLoadError => 'Couldn\'t load the store';

  @override
  String get noProductsFound => 'No products found';

  @override
  String get tryDifferentSearch => 'Try another search or clear the filters.';

  @override
  String get priceAlertsTitle => 'Price alerts';

  @override
  String get priceAlertsSubtitle =>
      'We\'ll notify you when a price reaches your target';

  @override
  String get alertsLoadError => 'Couldn\'t load alerts';

  @override
  String get noAlerts => 'No alerts yet';

  @override
  String get alertsEmptyMessage =>
      'Open a product and tap the alert bell. We\'ll track the price and let you know when it drops.';

  @override
  String get browseProducts => 'Browse products';

  @override
  String get yourAlerts => 'Your alerts';

  @override
  String activeAlertsCount(String count) {
    return '$count active';
  }

  @override
  String alertsCount(String count) {
    return 'Total $count';
  }

  @override
  String get noComparisonItems => 'No products to compare';

  @override
  String get comparisonTitle => 'Comparison';

  @override
  String get selectProductsToCompare =>
      'Select two or more products to compare';

  @override
  String get clearComparison => 'Clear comparison';

  @override
  String get savedBuildsTitle => 'My builds';

  @override
  String get savedBuildLoadError => 'Couldn\'t load saved builds.';

  @override
  String get noSavedBuilds => 'No saved builds yet.';

  @override
  String get savedBuildUnavailable =>
      'This build\'s parts are no longer available to reopen.';

  @override
  String get savedLaptop => 'Saved laptop';

  @override
  String get savedLaptopSpecifications => 'Specifications';

  @override
  String get savedLaptopReasons => 'Why this laptop';

  @override
  String get desktopBuild => 'Desktop build';

  @override
  String get delete => 'Delete';

  @override
  String deleteSavedBuildError(String error) {
    return 'Couldn\'t delete build: $error';
  }

  @override
  String get adminReviewTitle => 'Listing review';

  @override
  String get refresh => 'Refresh';

  @override
  String get adminRestricted =>
      'This page is for reviewers and administrators.';

  @override
  String reviewRequestError(String error) {
    return 'Couldn\'t complete the request: $error';
  }

  @override
  String reviewLoadError(String error) {
    return 'Couldn\'t load the review queue: $error';
  }

  @override
  String get noPendingListings => 'No listings are waiting for review.';

  @override
  String unmatchedListingsCount(String count) {
    return 'Unmatched: $count';
  }

  @override
  String pageNumber(String page) {
    return 'Page $page';
  }

  @override
  String get previous => 'Previous';

  @override
  String get approveSuggestion => 'Approve suggestion';

  @override
  String get findMatchingProduct => 'Find a product';

  @override
  String get rejectListing => 'Reject listing';

  @override
  String get reject => 'Reject';

  @override
  String get builderTitle => 'Build your PC';

  @override
  String get builderSubtitle =>
      'Compatible parts and great prices from trusted stores';

  @override
  String get choiceAssistant => 'Parts finder';

  @override
  String get autoOptimize => 'Auto-optimize';

  @override
  String get buildOptimized => 'Build optimized and missing parts filled in';

  @override
  String get shareBuild => 'Share';

  @override
  String get buildShareReady => 'Build sharing link created';

  @override
  String get buildLoadError => 'Couldn\'t load the build';

  @override
  String get newBuildPrompt => 'Start a new build?';

  @override
  String get newBuildDescription =>
      'We\'ll restore the default compatible build. Any parts you chose will be replaced.';

  @override
  String get startOver => 'Start over';

  @override
  String get clearPartsPrompt => 'Remove all parts?';

  @override
  String get clearPartsDescription =>
      'All parts will be removed and every slot will be empty. You can then choose parts one at a time.';

  @override
  String get clearAll => 'Clear all';

  @override
  String get buildParts => 'Build parts';

  @override
  String get buildPartsHint => 'Tap a part to change or upgrade it';

  @override
  String get noCompatibleOptions => 'No options available';

  @override
  String get noAvailableParts =>
      'No parts are currently available in this category.';

  @override
  String get recommended => 'Recommended';

  @override
  String get builderOptions => 'Build options';

  @override
  String get tryAgain => 'Try again.';

  @override
  String get finderTitle => 'PC finder';

  @override
  String get finderSubtitle =>
      'Two quick steps to find the right recommendations';

  @override
  String get budgetAndDevice => 'Budget and device';

  @override
  String get chooseDeviceTitle => 'Choose your device';

  @override
  String get chooseDeviceDescription =>
      'Set your budget, then choose a device type and how you\'ll use it.';

  @override
  String get yourBudget => 'Your budget';

  @override
  String get required => 'Required';

  @override
  String get deviceType => 'Device type';

  @override
  String get laptopDevice => 'Laptop';

  @override
  String get desktopDevice => 'Desktop PC';

  @override
  String get laptopDeviceDescription => 'Lightweight and easy to carry';

  @override
  String get desktopDeviceDescription => 'More performance and room to upgrade';

  @override
  String finderStepProgress(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get usage => 'Usage';

  @override
  String get chooseLaptopOrDesktop => 'Choose a laptop or desktop first.';

  @override
  String get chooseAtLeastOneUse => 'Choose at least one use.';

  @override
  String get requirementsTitle => 'Your requirements';

  @override
  String get stepTwoOfTwo => 'Step 2 of 2';

  @override
  String get preferences => 'Preferences';

  @override
  String get recommendationsTitle => 'Your recommendations';

  @override
  String get preparingRecommendations => 'Finding the best options for you';

  @override
  String get editRequirements => 'Edit requirements';

  @override
  String get noRecommendations => 'No suitable recommendations right now';

  @override
  String get noRecommendationsMessage =>
      'No available items matched all selected preferences and the budget. Try changing a filter or choosing another priority.';

  @override
  String get finderPriorityDataUnavailable =>
      'No laptops matched all selected preferences. Weight or battery details may be missing for this priority.';

  @override
  String get searchItemHint => 'Search for a part or laptop...';

  @override
  String noResultsForQuery(String query) {
    return 'No results for \"$query\"';
  }

  @override
  String get searchNoResultsMessage => 'Try another model, brand or category.';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get searchResults => 'Search results';

  @override
  String buildCompletion(String done, String total) {
    return '$done of $total';
  }

  @override
  String get buildPriceDisclaimer =>
      'Prices and power estimates may vary by store. Check socket, power, clearance and ports before buying.';

  @override
  String chooseBuildSlot(String slot) {
    return 'Choose $slot';
  }

  @override
  String get compatiblePartsUpdated =>
      'Compatible parts for your build · updated prices';

  @override
  String removeBuildSlot(String slot) {
    return 'Remove $slot from the build';
  }

  @override
  String get noBuildYet => 'No build yet';

  @override
  String get emptyBuildGuidance =>
      'Choose your first part below, or start with a compatible recommended build.';

  @override
  String get startNewBuild => 'Start a new build';

  @override
  String get currentBuild => 'Your current build';

  @override
  String completedSlots(String count) {
    return '$count completed';
  }

  @override
  String get totalParts => 'Parts total';

  @override
  String get compatibility => 'Compatibility';

  @override
  String get estimatedPower => 'Estimated power';

  @override
  String get powerSupply => 'Power supply';

  @override
  String get reviewBuild => 'Review build';

  @override
  String get completeMissingParts => 'Complete missing parts';

  @override
  String get buildReady =>
      'Your build is complete and compatible. Ready to buy!';

  @override
  String get psuUpgraded => 'Power supply upgraded and alert resolved';

  @override
  String get balancedBuild => 'Balanced build — no conflicts or alerts.';

  @override
  String addSlotPart(String slot) {
    return 'Add $slot';
  }

  @override
  String get chooseCompatibleParts => 'Choose from compatible parts';

  @override
  String storesCount(String count) {
    return '$count stores';
  }

  @override
  String get powerAndUsage => 'Power and consumption';

  @override
  String get nearLimit => 'Near limit';

  @override
  String get safe => 'Safe';

  @override
  String get estimatedConsumption => 'Estimated consumption';

  @override
  String get withoutPsu => 'No power supply';

  @override
  String powerSupplyWatts(String watts) {
    return 'Power supply $watts';
  }

  @override
  String get addPsuForMargin =>
      'Add a power supply to calculate safety margin.';

  @override
  String remainingPowerMargin(String remaining, String total) {
    return '${remaining}W of ${total}W safety margin available.';
  }

  @override
  String get partsCompatibility => 'Part compatibility';

  @override
  String get recommendedReplacement => 'Recommended compatible replacement';

  @override
  String get replacePart => 'Replace selected part';

  @override
  String get replacementApplied =>
      'Part replaced with the compatible recommendation.';

  @override
  String get allPartsCompatible =>
      'All selected parts work together without conflicts.';

  @override
  String warningsNeedReview(String count) {
    return '$count warning(s) need review before buying.';
  }

  @override
  String get browseParts => 'Browse parts';

  @override
  String get componentCpu => 'Processor';

  @override
  String get componentMotherboard => 'Motherboard';

  @override
  String get componentGpu => 'Graphics card';

  @override
  String get componentRam => 'Memory';

  @override
  String get componentPsu => 'Power supply';

  @override
  String get componentCase => 'Case';

  @override
  String get componentCooler => 'Cooling';

  @override
  String get componentStorage => 'Storage';

  @override
  String trackedProducts(String count) {
    return '$count products tracked';
  }

  @override
  String savedItemsCount(String count) {
    return '$count saved items';
  }

  @override
  String get favoritesUnavailable =>
      'Favorites will be available in the full version';

  @override
  String get favoritesEmptyTitle => 'No saved products yet';

  @override
  String get favoritesEmptyDescription =>
      'Tap the heart on a product to save it here.';

  @override
  String get favoritesLoadFailed =>
      'Could not load favorites. Please try again.';

  @override
  String get favoritesSaveFailed =>
      'Could not save that favorite. Please try again.';

  @override
  String get addToFavorites => 'Add to favorites';

  @override
  String get removeFromFavorites => 'Remove from favorites';

  @override
  String get startComparingProducts => 'Compare two products';

  @override
  String selectedProductsCount(String count) {
    return '$count products selected';
  }

  @override
  String get trackLast30Days => 'Track the last 30 days';

  @override
  String get accountEditUnavailable =>
      'Profile editing is available in the full version';

  @override
  String get profileNameUpdated => 'Your name was updated.';

  @override
  String get profileNameRequired => 'Enter a name to continue.';

  @override
  String get appLegalese =>
      'Tagme3a · PC parts marketplace and price comparison in Egypt';

  @override
  String get aboutDescription =>
      'Tagme3a helps you compare local PC and laptop prices, plan compatible builds, and keep your saved picks in one place.';

  @override
  String get aboutCompareFeature => 'Compare current offers from local stores';

  @override
  String get aboutBuildFeature =>
      'Plan PC builds with component compatibility in mind';

  @override
  String get aboutLaptopFeature =>
      'Find laptops matched to your budget and needs';

  @override
  String get aboutPriceDisclaimer =>
      'Prices and availability may change. Confirm the latest details with the store.';

  @override
  String get guestMode => 'Guest mode';

  @override
  String get googleAccount => 'Google account';

  @override
  String get emailAccount => 'Email account';

  @override
  String get guest => 'Guest';

  @override
  String get signInToSaveWork => 'Sign in to save your work';

  @override
  String get myBuildsLabel => 'My builds';

  @override
  String get activeAlertsLabel => 'Active alerts';

  @override
  String get savedFavoritesLabel => 'Favorites';

  @override
  String get saveWorkTitle => 'Save your work to your account';

  @override
  String get saveWorkDescription =>
      'Sign in to keep your builds and alerts with you.';

  @override
  String get openBuild => 'Open build';

  @override
  String get categoryCpu => 'Processors';

  @override
  String get all => 'All';

  @override
  String get categoryGpu => 'Graphics cards';

  @override
  String get categoryMotherboard => 'Motherboards';

  @override
  String get categoryRam => 'Memory';

  @override
  String get categoryStorage => 'Storage';

  @override
  String get categoryPsu => 'Power supplies';

  @override
  String get categoryCooler => 'Cooling';

  @override
  String get categoryCase => 'Cases';

  @override
  String get categoryLaptop => 'Laptops';

  @override
  String get categoryPrebuilt => 'Prebuilt PCs';

  @override
  String get finderLaptop => 'Laptop';

  @override
  String get finderDesktop => 'Desktop PC';

  @override
  String get finderLaptopDescription => 'Lightweight and portable';

  @override
  String get finderDesktopDescription => 'More performance and upgrade options';

  @override
  String get usageGaming => 'Gaming';

  @override
  String get usageProgramming => 'Programming';

  @override
  String get usageDesign => 'Graphic design';

  @override
  String get usageVideoEditing => 'Video editing';

  @override
  String get usage3d => '3D design';

  @override
  String get usageOffice => 'Study and office';

  @override
  String get usageDaily => 'Everyday use';

  @override
  String get usageAi => 'Artificial intelligence';

  @override
  String get priorityPerformance => 'Maximum performance';

  @override
  String get priorityValue => 'Best value for money';

  @override
  String get priorityUpgradeability => 'Upgradeability';

  @override
  String get priorityPortability => 'Portability';

  @override
  String get priorityBattery => 'Battery life';

  @override
  String get priorityQuiet => 'Quiet operation';

  @override
  String get priorityBalanced => 'Balanced performance';

  @override
  String get marketBestValue => 'Best value for money';

  @override
  String get marketBestValueDescription => 'Prioritize total price and value.';

  @override
  String get laptopUseGaming => 'Gaming';

  @override
  String get laptopUseEngineering => 'Engineering';

  @override
  String get laptopUseEditing => 'Video editing';

  @override
  String get laptopUse3d => '3D design';

  @override
  String get laptopUseStudent => 'Study';

  @override
  String get specSocket => 'Socket';

  @override
  String get specSockets => 'Supported sockets';

  @override
  String get specCores => 'Cores';

  @override
  String get specTdp => 'Power draw';

  @override
  String get specGpuReferencePower => 'Reference graphics card power';

  @override
  String get specMinimumPsu => 'Minimum recommended PSU';

  @override
  String get specCooling => 'Cooling capacity';

  @override
  String get specMemory => 'Memory';

  @override
  String get specVram => 'Graphics memory';

  @override
  String get specLength => 'Length';

  @override
  String get specHeight => 'Height';

  @override
  String get specType => 'Type';

  @override
  String get specCapacity => 'Capacity';

  @override
  String get specSpeed => 'Speed';

  @override
  String get specWattage => 'Wattage';

  @override
  String get specEfficiency => 'Efficiency';

  @override
  String get specFormFactor => 'Form factor';

  @override
  String get specInterface => 'Interface';

  @override
  String get specCpu => 'Processor';

  @override
  String get specGpu => 'Graphics card';

  @override
  String get specRam => 'Memory';

  @override
  String get specStorage => 'Storage';

  @override
  String get specScreen => 'Screen';

  @override
  String get specWeight => 'Weight';

  @override
  String get specBattery => 'Battery';

  @override
  String get specMaxGpu => 'Maximum graphics-card length';

  @override
  String get specMaxCooler => 'Maximum cooler height';

  @override
  String get budgetRange5to15 => 'EGP 5–15K';

  @override
  String get budgetRange15to30 => 'EGP 15–30K';

  @override
  String get budgetRange30to50 => 'EGP 30–50K';

  @override
  String get budgetRange50to75 => 'EGP 50–75K';

  @override
  String get budgetRange75to100 => 'EGP 75–100K';

  @override
  String get budgetRange100to150 => 'EGP 100–150K';

  @override
  String get budgetOver150 => 'Over EGP 150K';

  @override
  String get budgetEconomic => 'Budget';

  @override
  String get budgetMedium => 'Mid-range';

  @override
  String get budgetMidHigh => 'Upper mid-range';

  @override
  String get budgetHigh => 'High-end';

  @override
  String get budgetPremium => 'Premium';

  @override
  String get chooseApplicableUses =>
      'What will you use the device for? Select all that apply.';

  @override
  String get productDetailsTitle => 'Product details';

  @override
  String get removeFromComparison => 'Remove from comparison';

  @override
  String get addToComparison => 'Add to comparison';

  @override
  String copiedProductLink(String product) {
    return 'Copied link for $product';
  }

  @override
  String addedProductToFavorites(String product) {
    return 'Added $product to favorites';
  }

  @override
  String removedProductFromFavorites(String product) {
    return 'Removed $product from favorites';
  }

  @override
  String get keySpecifications => 'Key specifications';

  @override
  String get quickSummaryBeforeBuying => 'A quick summary before you buy';

  @override
  String get availableOffers => 'Available offers';

  @override
  String trustedStorePriceSpread(String count, String spread) {
    return '$count trusted stores · price difference up to $spread';
  }

  @override
  String trustedStoresUpdated(String count) {
    return '$count trusted stores · prices updated';
  }

  @override
  String bestPriceAmount(String price) {
    return 'Best price $price';
  }

  @override
  String get priceHistoryTitle => 'Price history';

  @override
  String get last30DaysDaily => 'Last 30 days · updated daily';

  @override
  String get stable => 'Stable';

  @override
  String below30DayAverage(String percent) {
    return '$percent% below the 30-day average';
  }

  @override
  String get lowestPrice => 'Lowest price';

  @override
  String get highestPrice => 'Highest price';

  @override
  String get currentPrice => 'Current price';

  @override
  String get aboutProduct => 'About this product';

  @override
  String get priceVerificationDisclaimer =>
      'Every price includes its source and verification time. Prices are indicative and may change at the store.';

  @override
  String monthlyChange(String percent) {
    return '$percent% this month';
  }

  @override
  String get bestAvailablePrice => 'Best available price';

  @override
  String bestPriceFromMerchant(String merchant) {
    return 'Best price from $merchant';
  }

  @override
  String lastUpdatedWarranty(String time) {
    return 'Updated $time · warranty included';
  }

  @override
  String get inStock => 'In stock';

  @override
  String get outOfStock => 'Out of stock';

  @override
  String addingAlertFor(String product) {
    return 'Adding price alert for $product...';
  }

  @override
  String get addLaptopToCompare => 'Add laptop to comparison';

  @override
  String addToBuildPrice(String price) {
    return 'Add to build · $price';
  }

  @override
  String get addToBuildFlowTitle => 'Add to a build';

  @override
  String addToBuildFlowSubtitle(String product) {
    return 'Choose where $product should go.';
  }

  @override
  String get addToBuildNewAction => 'Start a new build';

  @override
  String addToBuildNewHint(String product, String slot) {
    return 'Start fresh with $product in the $slot slot.';
  }

  @override
  String get addToBuildExistingHeader => 'Your desktop builds';

  @override
  String get addToBuildNoExisting =>
      'No saved desktop builds yet. Start a new one with this part.';

  @override
  String addToBuildActionAdd(String slot) {
    return 'Add to $slot';
  }

  @override
  String addToBuildActionReplace(String slot) {
    return 'Replace $slot';
  }

  @override
  String addToBuildActionUpdate(String slot) {
    return 'Update $slot';
  }

  @override
  String get addToBuildActionOpen => 'Open build';

  @override
  String addToBuildCurrentPart(String slot, String component) {
    return '$slot: $component';
  }

  @override
  String addToBuildConfirmReplace(
    String component,
    String product,
    String build,
  ) {
    return 'Replace $component with $product in \"$build\"?';
  }

  @override
  String get addToBuildAlreadyPresent =>
      'This product is already in this build.';

  @override
  String addToBuildAlreadyInOtherBuild(String builds) {
    return 'This component is already in $builds; those builds are hidden.';
  }

  @override
  String get addToBuildNoEligibleBuilds =>
      'No other saved builds can take this component.';

  @override
  String get addToBuildUpdateFailed =>
      'Couldn\'t update this build. Please try again.';

  @override
  String get addToBuildUnsupported =>
      'This product can\'t be added to a desktop component slot.';

  @override
  String get addToBuildUpdating => 'Updating build…';

  @override
  String addToBuildUpdateDone(String product) {
    return 'Build updated with $product';
  }

  @override
  String addToBuildNewDone(String product) {
    return 'Started a new build with $product';
  }

  @override
  String productAddedToBuild(String product) {
    return 'Added $product to your build';
  }

  @override
  String merchantLinkUnavailable(String merchant) {
    return 'The link for $merchant is currently unavailable.';
  }

  @override
  String couldNotOpenMerchant(String merchant) {
    return 'Couldn\'t open $merchant.';
  }

  @override
  String rejectListingPrompt(String title) {
    return 'Exclude \"$title\" from matching?';
  }

  @override
  String get productSearchTitle => 'Choose the matching product';

  @override
  String get productNameOrModel => 'Product name or model';

  @override
  String productSearchError(String error) {
    return 'Search failed: $error';
  }

  @override
  String get noResults => 'No results.';

  @override
  String get listingMatchedSuccess =>
      'Product matched and offers recalculated.';

  @override
  String get listingRejectedSuccess => 'Listing excluded.';

  @override
  String get noProductsToCompare => 'No products to compare';

  @override
  String get comparison => 'Comparison';

  @override
  String get bestPrice => 'Best price';

  @override
  String get noAlertsYet => 'No alerts yet';

  @override
  String get managePriceAlerts =>
      'We\'ll let you know when a price reaches your target';

  @override
  String get optional => 'Optional';

  @override
  String get requirementsHeroTitle => 'Tell us what you need';

  @override
  String get requirementsHeroDescription =>
      'Choose your priorities and preferences, and we\'ll find the best options for your budget from Egyptian stores.';

  @override
  String get priorityHeading => 'Top priority';

  @override
  String get chooseOne => 'Choose one';

  @override
  String get desktopBuildExplanation =>
      'A desktop PC is made of separate components, so we choose each part individually to fit your budget.';

  @override
  String get finderExactStorageHint =>
      'Storage must match the selected capacity exactly; larger drives are not substituted.';

  @override
  String get marketPreferencesDescription =>
      'Choose whether to prioritize total price and value.';

  @override
  String get noPreference => 'No preference';

  @override
  String get brandPreference => 'Brand preference';

  @override
  String get marketPreferences => 'Egyptian market preferences';

  @override
  String get smartBuildAssistant => 'Smart build assistant';

  @override
  String get buildWithinBudget => 'Build your PC\nwithin your budget';

  @override
  String get buildHeroDescription =>
      'Set your budget and needs, and we\'ll choose compatible parts at the best prices in Egypt.';

  @override
  String get laptopsForGamingBudget => 'For a 65,000 EGP budget and gaming';

  @override
  String get allLaptops => 'All laptops';

  @override
  String get livePriceDisclaimer =>
      'Every price has a source and verified update time. We never present an outdated price as live.';

  @override
  String get activeStores => 'Active stores';

  @override
  String get trackedOffer => 'Tracked offers';

  @override
  String get lastUpdate => 'Last updated';

  @override
  String get smartRecommendation => 'Smart pick';

  @override
  String availableInStores(String count) {
    return 'Available at $count stores';
  }

  @override
  String get sortResults => 'Sort results';

  @override
  String get sort => 'Sort';

  @override
  String get sortRecommended => 'Recommended for you';

  @override
  String get sortPriceLow => 'Lowest price';

  @override
  String get sortPriceHigh => 'Highest price';

  @override
  String get sortDiscount => 'Biggest discount';

  @override
  String get popularSearchesThisWeek => 'Most searched this week';

  @override
  String get browseByCategory => 'Browse by category';

  @override
  String get trendingNow => 'Trending now';

  @override
  String offersCount(String count) {
    return '$count offers';
  }

  @override
  String get brandName => 'Tagme3a';

  @override
  String get brandTagline => 'Build smarter. Save more.';

  @override
  String get alertsNotificationsInfo =>
      'All alerts are delivered through notifications.';

  @override
  String get priceMonitoringDescription =>
      'We check prices on a schedule and notify you when they reach your target.';

  @override
  String get priceMonitoringTitle => 'Price tracking and alerts';

  @override
  String get allAlertsEnabledBadge => 'All enabled';

  @override
  String get someAlertsEnabledBadge => 'Partially enabled';

  @override
  String get activeAlert => 'Active alert';

  @override
  String get trackedProduct => 'Tracked product';

  @override
  String get allAlertsWorkingMessage =>
      'All alerts are active. We\'ll notify you as soon as a price drops.';

  @override
  String get someAlertsStoppedMessage =>
      'Some alerts are paused. Turn them on so you don\'t miss a deal.';

  @override
  String get allAlertsEnabledNotice => 'All alerts enabled';

  @override
  String get allAlertsPausedNotice => 'All alerts paused';

  @override
  String get disableAllAlerts => 'Disable all';

  @override
  String get enableAllAlerts => 'Enable all';

  @override
  String get alertAtAnyPriceDrop => 'Alert me about any price drop';

  @override
  String targetPriceAmount(String amount) {
    return 'Target: $amount';
  }

  @override
  String get targetReached => 'Target price reached 🎉';

  @override
  String amountRemainingToTarget(String amount) {
    return '$amount remaining to target';
  }

  @override
  String discountPercent(String percent) {
    return 'Down $percent%';
  }

  @override
  String get viewProduct => 'View product';

  @override
  String get productDetailsUnavailable =>
      'Product details are currently unavailable.';

  @override
  String get laptopsPageTitle => 'Find your laptop';

  @override
  String get laptopsPageSubtitle =>
      'Smart recommendations based on your needs and budget';

  @override
  String get bestLaptopPicks => 'Top picks for you';

  @override
  String get rankedByMatch => 'Ranked by match';

  @override
  String get noLaptopMatch => 'No matching laptops';

  @override
  String get adjustLaptopFilters =>
      'Try increasing your budget, choosing another use, or including imported models.';

  @override
  String get resetLaptopFilters => 'Reset filters';

  @override
  String get laptopRecommendationDisclaimer =>
      'Recommendations consider performance for your use, local availability, and value for money. Prices are indicative.';

  @override
  String get laptopUseQuestion => 'What will you use it for?';

  @override
  String get laptopUsePrompt => 'We\'ll rank the best models for you';

  @override
  String get yourBudgetLabel => 'Your budget';

  @override
  String get localStockOnly => 'Locally available only';

  @override
  String get noImportWait => 'No waiting for imports';

  @override
  String get laptopLoadError => 'Couldn\'t load laptop recommendations.';

  @override
  String matchPercent(String percent) {
    return 'Fit score $percent/100';
  }

  @override
  String finderSpecCoverage(String percent) {
    return 'Scored specs $percent%';
  }

  @override
  String get finderBuildStatus => 'Build status';

  @override
  String get finderBuildComplete => 'Complete';

  @override
  String get finderBuildIncomplete => 'Incomplete';

  @override
  String get imported => 'Imported';

  @override
  String get laptopDetailsTitle => 'Your laptop match';

  @override
  String get laptopDetailsSubtitle => 'Compare details before buying';

  @override
  String get share => 'Share';

  @override
  String suitableForUse(String useCase) {
    return 'A good fit for $useCase';
  }

  @override
  String get laptopScoringExplanation =>
      'A rule-based score from available specs, not a probability of suitability. Missing specs reduce confidence.';

  @override
  String get whyThisLaptop => 'Why this laptop?';

  @override
  String get useCasePerformance => 'Performance by use';

  @override
  String get laptopMatchDisclaimer =>
      'The match score is based on specifications and use; it is not a guarantee. Check with the store before buying.';

  @override
  String addedLaptopToFavorites(String laptop) {
    return 'Added $laptop to favorites';
  }

  @override
  String get bestChoice => 'Top choice';

  @override
  String get seeDetailsAndCompare => 'See details and compare';

  @override
  String updatedMinutesAgo(String count) {
    return 'Updated $count minutes ago';
  }

  @override
  String get bestOffer => 'Best offer';

  @override
  String lastChecked(String time) {
    return 'Last checked: $time';
  }

  @override
  String unavailableLastChecked(String time) {
    return 'Unavailable · last checked: $time';
  }

  @override
  String get finderDesktopPicks => 'Suggested PC builds';

  @override
  String get finderLaptopPicks => 'Top laptop picks';

  @override
  String get requestSummary => 'Your request';

  @override
  String marketPreferencesCount(String count) {
    return '$count market preferences';
  }

  @override
  String get finderLiveSource =>
      'Recommendations are from the Tagme3a service and use store prices.';

  @override
  String get finderFallbackSource =>
      'Couldn\'t reach the service. These are approximate local recommendations.';

  @override
  String get finderLoadError =>
      'Couldn\'t get recommendations. Please try again.';

  @override
  String get finderPreparingRecommendations => 'Preparing recommendations…';

  @override
  String get firstChoice => 'Top choice';

  @override
  String aboveBudgetBy(String amount) {
    return '$amount above your budget';
  }

  @override
  String get viewDetails => 'View details';

  @override
  String get copyBestOfferLink => 'Copy best offer link';

  @override
  String get saveToFavorites => 'Save to favorites';

  @override
  String get saveNewBuild => 'New build';

  @override
  String get saveBuildTitle => 'Save build';

  @override
  String get buildName => 'Build name';

  @override
  String get buildNameExample => 'e.g. Gaming build';

  @override
  String get saveLaptopTitle => 'Save laptop';

  @override
  String get addLaptopToMyBuilds => 'Add to My Builds';

  @override
  String get laptopChoiceName => 'Name';

  @override
  String get laptopNameExample => 'e.g. Editing laptop';

  @override
  String get saveUnavailableNoProductIds =>
      'This recommendation can\'t be saved because it doesn\'t contain product IDs.';

  @override
  String savedToMyBuilds(String name) {
    return 'Saved \"$name\" to My builds';
  }

  @override
  String saveBuildError(String error) {
    return 'Couldn\'t save the build: $error';
  }

  @override
  String saveLaptopError(String error) {
    return 'Couldn\'t save the laptop: $error';
  }

  @override
  String get saveBuildFailed => 'Couldn\'t save the build. Please try again.';

  @override
  String get saveLaptopFailed => 'Couldn\'t save the laptop. Please try again.';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get saveAction => 'Save';

  @override
  String get bestValue => 'Best value';

  @override
  String get higherPerformance => 'Higher performance';

  @override
  String get alternativeBuild => 'Alternative build';

  @override
  String caseOptionsCount(String count) {
    return 'Other case options ($count)';
  }

  @override
  String get originalCase => 'Original case';

  @override
  String gpuOptionsCount(String count) {
    return 'Other GPU options ($count)';
  }

  @override
  String get originalGpu => 'Original GPU';

  @override
  String get compatible => 'Compatible';

  @override
  String get needsReview => 'Needs review';

  @override
  String partsCount(String count) {
    return '$count parts';
  }

  @override
  String closestBuildOverBudget(String amount) {
    return 'The closest build is over your budget by $amount';
  }

  @override
  String get powerConsumption => 'Power use';

  @override
  String get recommendedPsu => 'Suggested PSU';

  @override
  String get copyOfferLinkSuccess => 'Offer link copied.';

  @override
  String get openBuildInBuilder => 'Open build in builder';

  @override
  String get finderPriceDisclaimer =>
      'Prices are indicative and change with store availability. Confirm the final price before buying.';

  @override
  String get newSearch => 'New search';

  @override
  String get bestAvailableOffer => 'Best available price';

  @override
  String get unknownCategory => 'Unspecified';

  @override
  String get currencyEgp => 'EGP';

  @override
  String get showRecommendations => 'Show recommendations';

  @override
  String get accountTitle => 'Account';

  @override
  String minutesAgo(String count) {
    return '$count minutes ago';
  }

  @override
  String compareSelectedCount(String count, String total) {
    return '$count of $total products';
  }

  @override
  String compareInstructions(String count) {
    return 'Prices and specifications are updated from the catalog. Compare up to $count products side by side before buying.';
  }

  @override
  String get compareEmptyMessage =>
      'Open a product or laptop and tap “Add to comparison” to compare up to four items side by side.';

  @override
  String get specsSideBySide => 'Specifications side by side';

  @override
  String get product => 'Product';

  @override
  String get unavailable => 'Unavailable';

  @override
  String maxCompareItems(String count) {
    return 'Comparison is full ($count products maximum).';
  }

  @override
  String removedFromComparison(String product) {
    return 'Removed $product from comparison';
  }

  @override
  String addedToComparison(String product) {
    return 'Added $product to comparison';
  }

  @override
  String get notificationsEnabled =>
      'Notifications are enabled on this device.';

  @override
  String get notificationsPermissionDenied =>
      'Allow notifications in your device settings to receive price alerts.';

  @override
  String get notificationsSetupFailed =>
      'Couldn\'t enable notifications right now. Please try again.';

  @override
  String get authUnavailable =>
      'Sign-in is unavailable on this device. Continue as a guest or try again later.';

  @override
  String get splashRealPrices => 'Real prices from Egyptian stores';

  @override
  String get googleSignInContinue => 'Continue with Google';

  @override
  String get googleSigningIn => 'Signing in…';

  @override
  String get homeLoadFailed =>
      'Couldn\'t load the home page. Please try again.';

  @override
  String get catalogLoadFailed => 'Couldn\'t load products. Please try again.';

  @override
  String get buildLoadFailed => 'Couldn\'t load your build.';

  @override
  String get productLoadFailed => 'Couldn\'t load product details.';

  @override
  String get laptopLoadFailed => 'Couldn\'t load laptop recommendations.';

  @override
  String get finderChooseDevice => 'Choose a device type first.';

  @override
  String get finderChooseUsage => 'Choose at least one use.';

  @override
  String get finderLoadFailed =>
      'Couldn\'t get recommendations. Please try again.';

  @override
  String get alertsUpdated => 'Alert updated.';

  @override
  String get alertsDeleted => 'Alert deleted.';

  @override
  String get alertsAllUpdated => 'All alerts updated.';

  @override
  String get alertSaved => 'Price alert saved.';

  @override
  String get alertsUpdateFailed => 'Couldn\'t update the alert.';

  @override
  String get alertsDeleteFailed => 'Couldn\'t delete the alert.';

  @override
  String get alertsAllUpdateFailed => 'Couldn\'t update all alerts.';

  @override
  String get alertCreateFailed => 'Couldn\'t create the alert.';

  @override
  String get alertSavedNotificationUnavailable =>
      'Price alert saved, but device notifications couldn\'t be enabled.';

  @override
  String get alertSavedNotificationPermission =>
      'Price alert saved. Allow notifications to receive timely alerts.';

  @override
  String get alertSavedNotificationToken =>
      'Price alert saved, but a device notification token couldn\'t be retrieved.';

  @override
  String get alertSavedNotificationRegistration =>
      'Price alert saved, but device notifications couldn\'t be registered.';

  @override
  String get notificationDefaultTitle =>
      'The price of a product you\'re following has dropped';

  @override
  String get notificationOpenAction => 'View';

  @override
  String get notificationOpenCheckFailed =>
      'Couldn\'t check the notification that opened the app.';

  @override
  String get notificationRestoreFailed =>
      'Couldn\'t restore this device\'s notification registration.';

  @override
  String get notificationRegistrationFailed =>
      'Couldn\'t register this device for notifications.';

  @override
  String get notificationProductUnavailable =>
      'The product link in this notification is unavailable.';

  @override
  String get notificationProductOpenFailed =>
      'Couldn\'t open the product from this notification.';

  @override
  String get resetPasswordEmailSent =>
      'A password reset link was sent to your email.';

  @override
  String get genericError => 'Something went wrong. Please try again.';

  @override
  String get authInvalidEmail => 'Enter a valid email address.';

  @override
  String get authUserDisabled => 'This account is disabled. Contact support.';

  @override
  String get authInvalidCredentials => 'The email or password is incorrect.';

  @override
  String get authEmailAlreadyInUse =>
      'This email is already registered. Try signing in.';

  @override
  String get authWeakPassword => 'Your password must be at least 6 characters.';

  @override
  String get authTooManyRequests =>
      'Too many attempts. Wait a moment and try again.';

  @override
  String get authNetworkError => 'Couldn\'t connect to the internet.';

  @override
  String get authMethodDisabled => 'This sign-in method is disabled.';

  @override
  String get authDifferentCredential =>
      'This email uses another sign-in method. Try signing in with email.';

  @override
  String get authRecentLoginRequired => 'Sign in again to continue.';

  @override
  String get finderIntegratedGraphics => 'Integrated graphics';

  @override
  String get finderLaptopScreen13to14 => '13–14 inches';

  @override
  String get finderLaptopScreen15to16 => '15–16 inches';

  @override
  String get finderLaptopScreen17plus => '17 inches or larger';

  @override
  String get buildPsuWarningTitle => 'Recommended by Tagme3a';

  @override
  String buildPsuWarningMessage(String gpu, String watts) {
    return '$gpu uses ${watts}W and needs at least a 750W power supply. We recommend 850W for extra headroom.';
  }

  @override
  String get buildPsuUpgrade => 'Upgrade to an 850W power supply';

  @override
  String get buildMissingPsuTitle => 'Add a power supply';

  @override
  String get buildMissingPsuMessage =>
      'No power supply is selected. Estimated power use will be calculated once you add one.';

  @override
  String laptopReasonGamingPerformance(String gpu) {
    return 'Strong gaming performance with $gpu';
  }

  @override
  String get laptopReasonHighRefresh => 'High-refresh display suited to gaming';

  @override
  String laptopReasonEngineeringCpu(String processor) {
    return '$processor processor for engineering software';
  }

  @override
  String laptopReasonLargeProjects(String ram) {
    return '$ram for large projects';
  }

  @override
  String laptopReasonEditingGpu(String gpu) {
    return 'Suitable for editing with $gpu';
  }

  @override
  String laptopReasonAccurateDisplay(String display) {
    return '$display display with accurate colors';
  }

  @override
  String laptopReasonRenderingMemory(String ram) {
    return '$ram for rendering scenes';
  }

  @override
  String laptopReason3dGpu(String gpu) {
    return '$gpu accelerates 3D design';
  }

  @override
  String get laptopReasonStudentValue =>
      'Good value for study and everyday use';

  @override
  String get laptopReasonLightweight => 'Lightweight with balanced performance';

  @override
  String get laptopReasonLocalStock =>
      'Available locally without import delays';

  @override
  String get laptopReasonUnderBudget => 'Below your budget with room to save';

  @override
  String get laptopReasonStrongValue => 'Strong performance for the price';

  @override
  String finderOverBudgetWarning(String amount) {
    return '$amount EGP over your budget';
  }

  @override
  String get finderUnavailableWarning => 'Currently unavailable locally';

  @override
  String get finderPsuIssue =>
      'Review the power supply recommendation for this build.';

  @override
  String get finderIssueDuplicateCategory =>
      'More than one component was selected for the same category.';

  @override
  String get finderIssueUnsupportedCategory =>
      'This product category cannot be used in a PC build.';

  @override
  String finderIssueMissingComponent(String component) {
    return 'Required to complete the build: $component.';
  }

  @override
  String get finderIssueCpuSocketMismatch =>
      'The processor and motherboard sockets are incompatible.';

  @override
  String get finderIssueCpuSocketUnknown =>
      'Processor or motherboard socket details are missing, so compatibility could not be verified.';

  @override
  String get finderIssueRamCapacityFallback =>
      'The requested RAM capacity is unavailable; using the closest available size.';

  @override
  String get finderIssueRamTypeMismatch =>
      'The memory type is incompatible with the motherboard.';

  @override
  String get finderIssueCpuMemoryMismatch =>
      'The processor memory type is incompatible with the motherboard.';

  @override
  String get finderIssueRamTypeUnknown =>
      'Memory type details are missing, so compatibility could not be verified.';

  @override
  String get finderIssueMotherboardFormFactorUnknown =>
      'Motherboard form factor details are missing, so case fit could not be verified.';

  @override
  String get finderIssueCaseFormFactorMismatch =>
      'The motherboard form factor is incompatible with the selected case.';

  @override
  String get finderIssueCaseFormFactorUnknown =>
      'Case form-factor support is missing, so motherboard fit could not be verified.';

  @override
  String get finderIssueGpuTooLong =>
      'The graphics card exceeds the case length clearance.';

  @override
  String get finderIssueCoolerSocketMismatch =>
      'The cooler does not support the processor socket.';

  @override
  String get finderIssueCoolerSocketUnknown =>
      'Cooler socket support is missing, so compatibility could not be verified.';

  @override
  String get finderIssueCoolerTooTall =>
      'The cooler exceeds the case height clearance.';

  @override
  String get finderIssueCoolerUndersized =>
      'The cooler is rated below the processor\'s power requirement.';

  @override
  String get finderIssuePowerEstimateIncomplete =>
      'Processor or graphics card power details are missing, so power supply headroom could not be verified.';

  @override
  String get finderIssueGpuPowerReference =>
      'Reference graphics card power is used because exact card power is unavailable; actual power may vary by model.';

  @override
  String get finderIssuePsuWattageUnknown =>
      'Power supply wattage is missing, so available headroom could not be verified.';

  @override
  String get finderIssuePsuUndersized =>
      'The selected power supply does not provide the recommended headroom.';

  @override
  String get finderIssuePsuConnectors =>
      'The power supply does not provide the graphics card\'s required power connectors.';

  @override
  String get viewCompatibilityDetails => 'View compatibility details';

  @override
  String get finderIssueStorageNoM2 =>
      'NVMe storage requires an M.2 slot, but the motherboard has none.';

  @override
  String get finderIssueStorageNoSata =>
      'SATA storage requires a SATA port, but the motherboard has none.';

  @override
  String get finderIssueMissingCooler =>
      'A high-power processor is selected without an aftermarket cooler. Confirm that a stock cooler is included.';

  @override
  String get finderIssueNoEligibleOffer =>
      'No eligible merchant offer is available for this component.';

  @override
  String get finderIssueGeneric =>
      'Review this build compatibility detail before purchasing.';

  @override
  String finderApiGpuReason(String value, String usage) {
    return '$value graphics is a key factor for $usage workloads.';
  }

  @override
  String finderApiCpuReason(String value, String usage) {
    return '$value provides the processing headroom needed for $usage.';
  }

  @override
  String finderApiRamReason(String value, String usage) {
    return '$value of memory supports $usage multitasking.';
  }

  @override
  String finderApiStorageReason(String value) {
    return '$value of storage leaves room for large files and projects.';
  }

  @override
  String finderApiDisplayReason(String value, String usage) {
    return '$value display suits $usage workloads.';
  }

  @override
  String finderApiPortabilityReason(String value) {
    return '$value keeps the laptop easy to carry.';
  }

  @override
  String finderApiBatteryReason(String value) {
    return '$value battery supports longer unplugged sessions.';
  }

  @override
  String finderApiFitsBudgetReason(String budget, String remaining) {
    return 'Fits your $budget EGP budget with $remaining EGP to spare.';
  }

  @override
  String finderApiOverBudgetReason(String amount) {
    return 'No suitable laptop fit the budget; this alternative is $amount EGP over.';
  }

  @override
  String finderBudgetLowerOption(String amount) {
    return 'A suitable option is available at $amount if you want to spend less.';
  }

  @override
  String finderBudgetUpperOption(String amount) {
    return 'A suitable option is available at $amount for a higher budget.';
  }

  @override
  String finderBudgetMinimum(String amount) {
    return 'Move your budget higher: the minimum for a suitable option is $amount.';
  }

  @override
  String finderApiMedianReason(String percent) {
    return 'Priced $percent% below the median matching laptop.';
  }

  @override
  String finderApiMissingSpecWarning(String label) {
    return '$label is missing from the curated specifications and was not scored.';
  }

  @override
  String finderApiUnknownSpecWarning(String label, String value) {
    return '$label value “$value” is not in the scoring table and was not scored.';
  }

  @override
  String finderApiSpecCoverageWarning(String percent) {
    return 'Specification coverage is $percent%. Add more details for a more confident score.';
  }

  @override
  String get justNow => 'Just now';

  @override
  String get unknownTime => 'Unknown';

  @override
  String hoursAgo(String count) {
    return '$count hours ago';
  }

  @override
  String daysAgo(String count) {
    return '$count days ago';
  }

  @override
  String monthsAgo(String count) {
    return '$count months ago';
  }

  @override
  String get openSavedBuild => 'Open build';

  @override
  String get backendDebugTitle => 'Backend connection test';

  @override
  String get backendDebugHelp =>
      'For an emulator use 10.0.2.2; for a real device use your computer\'s IP on the same network.';

  @override
  String get backendBaseUrl => 'Backend base URL';

  @override
  String get copyIdToken => 'Copy ID token';

  @override
  String get copyFcmToken => 'Copy FCM token';

  @override
  String get testAuthMe => 'Test /auth/me';

  @override
  String get testAuthSync => 'Test /auth/sync';

  @override
  String get backendDebugReady => 'Ready to test the backend connection.';

  @override
  String get backendUrlRequired => 'Enter the backend URL first.';

  @override
  String get backendDebugRunning => 'Running…';

  @override
  String backendDebugFailed(String error) {
    return 'Failed: $error';
  }

  @override
  String get firebaseIdTokenCopied =>
      'Firebase ID token copied to the clipboard.';

  @override
  String get requestFcmTokenInProgress =>
      'Requesting notification permission and fetching the FCM token…';

  @override
  String get fcmTokenNotReturned => 'No token was returned.';

  @override
  String fcmTokenUnavailable(String status, String error) {
    return 'FCM token unavailable\npermission=$status\n$error';
  }

  @override
  String fcmTokenCopied(String status, String apns, String token) {
    return 'FCM token copied\npermission=$status\nAPNs=$apns\n$token';
  }

  @override
  String fcmTokenCopiedAndRegistered(String status, String apns, String token) {
    return 'FCM token copied and device registered\npermission=$status\nAPNs=$apns\n$token';
  }

  @override
  String fcmTokenFailed(String error) {
    return 'Couldn\'t fetch the FCM token: $error';
  }

  @override
  String get unknownMerchant => 'Store';

  @override
  String get reviewRequestFailed =>
      'Couldn\'t complete the request. Please try again.';

  @override
  String get reviewLoadFailed =>
      'Couldn\'t load the review queue. Please try again.';

  @override
  String get savedBuildDeleteFailed =>
      'Couldn\'t delete the saved recommendation.';

  @override
  String productPriceCoverage(String count, String category) {
    return 'Price comparison from $count stores · $category';
  }

  @override
  String productAvailableDescription(String name, String brand, String count) {
    return '$name by $brand is available from $count Egyptian stores with updated prices.';
  }

  @override
  String productDescriptionFallback(String name, String brand) {
    return '$name by $brand.';
  }

  @override
  String get productBadgeVerifiedPrice => 'Verified price';

  @override
  String get productBadgeBestCoverage => 'Broad store coverage';

  @override
  String get specYes => 'Yes';

  @override
  String get specNo => 'No';

  @override
  String priceDropTitle(String product) {
    return 'Price dropped for $product';
  }

  @override
  String priceDropNotificationBody(
    String current,
    String previous,
    String percent,
  ) {
    return 'Now $current instead of $previous (down $percent%).';
  }

  @override
  String priceTargetNotificationBody(String current) {
    return 'The price is now $current and has reached your target.';
  }

  @override
  String priceUpdateNotificationBody(String current) {
    return 'The price is now $current.';
  }

  @override
  String get notCheckedYet => 'Not checked yet';

  @override
  String get checkedRecently => 'Checked recently';

  @override
  String get unknownProduct => 'Product';

  @override
  String get unknownUser => 'Tagme3a user';

  @override
  String get recommendationExplanation => 'Why this recommendation?';

  @override
  String get merchantOffer => 'Merchant offer';

  @override
  String get builderExplanationFallback =>
      'Based on the requested use case, budget and compatibility checks.';
}
