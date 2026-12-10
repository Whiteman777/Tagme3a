// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'تجميعة';

  @override
  String get language => 'اللغة';

  @override
  String get languageSubtitle => 'اختر لغة التطبيق';

  @override
  String get english => 'English';

  @override
  String get arabicEgypt => 'العربية (مصر)';

  @override
  String get languageSaveError => 'تعذر حفظ إعداد اللغة. حاول مرة أخرى.';

  @override
  String get cancel => 'إلغاء';

  @override
  String get save => 'حفظ';

  @override
  String get skip => 'تخطي';

  @override
  String get next => 'التالي';

  @override
  String get startNow => 'ابدأ الآن';

  @override
  String get quickAccess => 'وصول سريع';

  @override
  String get settings => 'الإعدادات';

  @override
  String get priceAlerts => 'تنبيهات الأسعار';

  @override
  String get favorites => 'المفضلة';

  @override
  String get comparisons => 'المقارنات';

  @override
  String get priceHistory => 'سجل الأسعار';

  @override
  String get accountDetails => 'بيانات الحساب';

  @override
  String get accountDetailsHint => 'الاسم، البريد، رقم الموبايل';

  @override
  String get notifications => 'الإشعارات';

  @override
  String get priceAndOfferNotifications => 'تنبيهات الأسعار والعروض';

  @override
  String get enabled => 'مفعّلة';

  @override
  String get reviewListings => 'مراجعة الإعلانات';

  @override
  String get reviewerTools => 'أدوات المراجعين والمشرفين';

  @override
  String get helpAndSupport => 'المساعدة والدعم';

  @override
  String get faqContact => 'أسئلة شائعة وتواصل معنا';

  @override
  String get aboutTagme3a => 'عن تجميعة';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountTitle => 'تحب تحذف حسابك؟';

  @override
  String get deleteAccountMessage =>
      'هيتم حذف حسابك وتجميعاتك المحفوظة وتنبيهاتك ومفضلاتك وبيانات ملفك الشخصي نهائيًا. مش هتقدر تتراجع عن الخطوة دي.';

  @override
  String get accountDeleted => 'تم حذف حسابك.';

  @override
  String get accountDeletionFailed => 'ما قدرناش نحذف حسابك. حاول تاني.';

  @override
  String get accountDeletionLocalCleanupFailed =>
      'تم حذف حسابك، لكن ما قدرناش نمسح بعض البيانات من الجهاز.';

  @override
  String get helpPrompt => 'إزاي نساعدك؟';

  @override
  String get helpDescription =>
      'مساعدة مبنية على بيانات المنتجات والأسعار المتاحة في تجميعة.';

  @override
  String get done => 'تمام';

  @override
  String get languageChanged => 'تم تغيير اللغة';

  @override
  String get home => 'الرئيسية';

  @override
  String get store => 'المتجر';

  @override
  String get myBuilds => 'تجميعاتي';

  @override
  String get myAccount => 'حسابي';

  @override
  String get buildYourPc => 'جمّع جهازك';

  @override
  String get startBuildingNow => 'ابدأ التجميعة الآن';

  @override
  String get search => 'البحث';

  @override
  String get alerts => 'التنبيهات';

  @override
  String get searchPartsPrompt => 'ابحث عن معالج، كارت شاشة، لابتوب أو متجر';

  @override
  String get goodMorning => 'صباح الخير';

  @override
  String get readyToBuild => 'جاهز تبني جهاز أحلامك بأفضل سعر؟';

  @override
  String get categoriesAndDevices => 'أقسام القطع والأجهزة';

  @override
  String get choosePartStartBuild => 'اختار القطعة وابدأ تجميعتك';

  @override
  String get viewAll => 'عرض الكل';

  @override
  String get todaysTopDeals => 'أفضل العروض الحصرية اليوم';

  @override
  String updatedPricesFromStores(String count) {
    return 'أسعار محدثة من $count متاجر موثوقة';
  }

  @override
  String get selectedLaptops => 'لابتوبات مختارة لك';

  @override
  String get errorLoadingPrices => 'تعذر الوصول للأسعار';

  @override
  String get checkConnectionRetry =>
      'تأكد من الاتصال وحاول تحميل الصفحة مرة أخرى.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get onboardingCompareTitle => 'قارن الأسعار في مكان واحد';

  @override
  String get onboardingCompareBody =>
      'اعثر على أفضل العروض من المتاجر المحلية الموثوقة.';

  @override
  String get onboardingCompatibilityTitle => 'ابنِ جهازاً بقطع متوافقة';

  @override
  String get onboardingCompatibilityBody => 'تحقق من توافق القطع قبل اختيارها.';

  @override
  String get onboardingBestPriceTitle => 'ما تفوّتش أفضل سعر';

  @override
  String get onboardingBestPriceBody => 'تابع الأسعار واعرف أول ما تنزل.';

  @override
  String onboardingStep(String current, String total) {
    return '$current من $total';
  }

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة السر';

  @override
  String get name => 'الاسم';

  @override
  String get forgotPassword => 'نسيت كلمة السر؟';

  @override
  String get continueAsGuest => 'متابعة كزائر';

  @override
  String get signIn => 'دخول';

  @override
  String get createAccount => 'حساب جديد';

  @override
  String get back => 'رجوع';

  @override
  String get welcomeTagme3a => 'أهلاً بيك في تجميعة';

  @override
  String get createYourAccount => 'اعمل حسابك في دقيقة';

  @override
  String get saveBuildsAlerts => 'سجّل دخولك عشان تحفظ تجميعاتك.';

  @override
  String get signUpSaveBuilds => 'خطوة واحدة وتقدر تحفظ تجميعاتك.';

  @override
  String get fullName => 'اسمك الكامل';

  @override
  String get passwordHint => '٦ حروف على الأقل';

  @override
  String get showPassword => 'إظهار كلمة السر';

  @override
  String get hidePassword => 'إخفاء كلمة السر';

  @override
  String get createAccountAction => 'إنشاء الحساب';

  @override
  String get signInAction => 'تسجيل الدخول';

  @override
  String get or => 'أو';

  @override
  String get termsNotice =>
      'بإنشاء حسابك، أنت موافق على شروط الاستخدام وسياسة الخصوصية.';

  @override
  String get enterEmailFirst => 'اكتب بريدك الإلكتروني الأول.';

  @override
  String get resetPassword => 'استعادة كلمة السر';

  @override
  String resetPasswordLink(String email) {
    return 'هنبعت لينك إعادة التعيين على $email';
  }

  @override
  String get sendLink => 'ابعت اللينك';

  @override
  String get enterName => 'اكتب اسمك.';

  @override
  String get enterEmail => 'اكتب البريد الإلكتروني.';

  @override
  String get invalidEmail => 'البريد الإلكتروني مش صحيح.';

  @override
  String get enterPassword => 'اكتب كلمة السر.';

  @override
  String get passwordTooShort => 'كلمة السر لازم تكون ٦ حروف على الأقل.';

  @override
  String get signInAgain => 'هتقدر تسجل دخولك تاني في أي وقت.';

  @override
  String get logoutConfirmation => 'تسجيل الخروج؟';

  @override
  String get catalogTitle => 'المتجر';

  @override
  String get catalogSubtitle => 'أسعار حية من أفضل متاجر مصر';

  @override
  String get catalogSearchHint => 'ابحث بالاسم أو البراند أو القسم...';

  @override
  String productsCount(String count) {
    return '$count منتجات';
  }

  @override
  String get clearFilters => 'مسح الفلاتر';

  @override
  String get catalogLoadError => 'تعذر تحميل المتجر';

  @override
  String get noProductsFound => 'ما لقيناش نتائج';

  @override
  String get tryDifferentSearch =>
      'جرّب اسمًا مختلفًا أو امسح الفلاتر وابدأ من كل المنتجات.';

  @override
  String get priceAlertsTitle => 'تنبيهات الأسعار';

  @override
  String get priceAlertsSubtitle => 'هنقولك أول ما السعر ينزل لهدفك';

  @override
  String get alertsLoadError => 'تعذر تحميل التنبيهات';

  @override
  String get noAlerts => 'مفيش تنبيهات لسه';

  @override
  String get alertsEmptyMessage =>
      'افتح أي منتج واضغط على جرس التنبيه، وإحنا هنرصد السعر ونبلغك أول ما ينزل.';

  @override
  String get browseProducts => 'تصفح المنتجات';

  @override
  String get yourAlerts => 'تنبيهاتك';

  @override
  String activeAlertsCount(String count) {
    return '$count مفعّل';
  }

  @override
  String alertsCount(String count) {
    return 'إجمالي $count';
  }

  @override
  String get noComparisonItems => 'ما فيش منتجات للمقارنة';

  @override
  String get comparisonTitle => 'المقارنة';

  @override
  String get selectProductsToCompare => 'اختَر منتجين أو أكثر للمقارنة';

  @override
  String get clearComparison => 'مسح المقارنة';

  @override
  String get savedBuildsTitle => 'تجميعاتي';

  @override
  String get savedBuildLoadError => 'تعذر تحميل التجميعات المحفوظة.';

  @override
  String get noSavedBuilds => 'لا توجد تجميعات محفوظة بعد.';

  @override
  String get savedBuildUnavailable =>
      'لم تعد قطع هذه التجميعة متاحة لإعادة فتحها.';

  @override
  String get savedLaptop => 'لابتوب محفوظ';

  @override
  String get savedLaptopSpecifications => 'المواصفات';

  @override
  String get savedLaptopReasons => 'لماذا هذا اللابتوب؟';

  @override
  String get desktopBuild => 'تجميعة مكتبية';

  @override
  String get delete => 'حذف';

  @override
  String deleteSavedBuildError(String error) {
    return 'تعذر حذف التجميعة: $error';
  }

  @override
  String get adminReviewTitle => 'مراجعة الإعلانات';

  @override
  String get refresh => 'تحديث';

  @override
  String get adminRestricted => 'هذه الصفحة مخصصة للمراجعين والمشرفين.';

  @override
  String reviewRequestError(String error) {
    return 'تعذر تنفيذ الطلب: $error';
  }

  @override
  String reviewLoadError(String error) {
    return 'تعذر تحميل قائمة المراجعة: $error';
  }

  @override
  String get noPendingListings => 'لا توجد إعلانات بانتظار المراجعة.';

  @override
  String unmatchedListingsCount(String count) {
    return 'غير المطابق: $count';
  }

  @override
  String pageNumber(String page) {
    return 'صفحة $page';
  }

  @override
  String get previous => 'السابق';

  @override
  String get approveSuggestion => 'اعتماد الاقتراح';

  @override
  String get findMatchingProduct => 'بحث عن منتج';

  @override
  String get rejectListing => 'رفض الإعلان';

  @override
  String get reject => 'رفض';

  @override
  String get builderTitle => 'جمّع جهازك';

  @override
  String get builderSubtitle => 'قطع متوافقة وأفضل سعر من متاجر موثوقة';

  @override
  String get choiceAssistant => 'مساعد الاختيار';

  @override
  String get autoOptimize => 'تحسين تلقائي';

  @override
  String get buildOptimized => 'تم تحسين التجميعة تلقائياً وملء القطع الناقصة';

  @override
  String get shareBuild => 'مشاركة';

  @override
  String get buildShareReady => 'تم إنشاء رابط لمشاركة تجميعتك';

  @override
  String get buildLoadError => 'تعذر تحميل التجميعة';

  @override
  String get newBuildPrompt => 'تجميعة جديدة؟';

  @override
  String get newBuildDescription =>
      'سنرجع التجميعة إلى الاقتراح الافتراضي المتوافق. أي قطع اخترتها بنفسك سيتم استبدالها.';

  @override
  String get startOver => 'ابدأ من جديد';

  @override
  String get clearPartsPrompt => 'مسح جميع القطع؟';

  @override
  String get clearPartsDescription =>
      'سيتم إزالة كل القطع من التجميعة وتصبح جميع الخانات فارغة. يمكنك بعد ذلك اختيار القطع يدوياً واحدة تلو الأخرى.';

  @override
  String get clearAll => 'مسح الكل';

  @override
  String get buildParts => 'قطع التجميعة';

  @override
  String get buildPartsHint => 'اضغط على أي قطعة لتغييرها أو ترقيتها';

  @override
  String get noCompatibleOptions => 'لا توجد خيارات';

  @override
  String get noAvailableParts => 'لم نجد قطعاً متاحة لهذا القسم حالياً.';

  @override
  String get recommended => 'موصى به';

  @override
  String get builderOptions => 'خيارات التجميعة';

  @override
  String get tryAgain => 'حاول مرة أخرى.';

  @override
  String get finderTitle => 'مساعد الاختيار';

  @override
  String get finderSubtitle => 'خطوتين ونجهّز لك أنسب ترشيحات';

  @override
  String get budgetAndDevice => 'الميزانية والجهاز';

  @override
  String get chooseDeviceTitle => 'اختار جهازك المناسب';

  @override
  String get chooseDeviceDescription =>
      'ابدأ بميزانيتك، بعدها اختار نوع الجهاز والاستخدام.';

  @override
  String get yourBudget => 'ميزانيتك';

  @override
  String get required => 'مطلوب';

  @override
  String get deviceType => 'نوع الجهاز';

  @override
  String get laptopDevice => 'لابتوب';

  @override
  String get desktopDevice => 'كمبيوتر مكتبي';

  @override
  String get laptopDeviceDescription => 'خفيف وسهل التنقل';

  @override
  String get desktopDeviceDescription => 'أداء أعلى وإمكانية ترقية';

  @override
  String finderStepProgress(int current, int total) {
    return 'الخطوة $current من $total';
  }

  @override
  String get usage => 'الاستخدام';

  @override
  String get chooseLaptopOrDesktop => 'اختار لابتوب أو كمبيوتر مكتبي الأول.';

  @override
  String get chooseAtLeastOneUse => 'اختار استخدام واحد على الأقل.';

  @override
  String get requirementsTitle => 'متطلباتك';

  @override
  String get stepTwoOfTwo => 'الخطوة 2 من 2';

  @override
  String get preferences => 'التفضيلات';

  @override
  String get recommendationsTitle => 'ترشيحاتك';

  @override
  String get preparingRecommendations => 'بنجهّز لك أفضل الخيارات';

  @override
  String get editRequirements => 'تعديل المتطلبات';

  @override
  String get noRecommendations => 'مفيش ترشيحات مناسبة حالياً';

  @override
  String get noRecommendationsMessage =>
      'لم نجد منتجات متاحة تطابق كل اختياراتك وميزانيتك. جرّب تغيير أحد الفلاتر أو اختيار أولوية أخرى.';

  @override
  String get finderPriorityDataUnavailable =>
      'لم نجد لابتوبات تطابق كل اختياراتك. قد تكون بيانات الوزن أو البطارية غير متوفرة لهذه الأولوية.';

  @override
  String get searchItemHint => 'ابحث عن قطعة أو لابتوب...';

  @override
  String noResultsForQuery(String query) {
    return 'ما لقيناش نتائج لـ \"$query\"';
  }

  @override
  String get searchNoResultsMessage =>
      'جرّب اسم موديل مختلف، أو ابحث باسم البراند أو القسم.';

  @override
  String get clearSearch => 'مسح البحث';

  @override
  String get searchResults => 'نتائج البحث';

  @override
  String buildCompletion(String done, String total) {
    return '$done من $total';
  }

  @override
  String get buildPriceDisclaimer =>
      'الأسعار والاستهلاك تقديرية وقد تتغير بين المتاجر. راجع المقبس والقدرة والمساحة والمنافذ قبل الشراء.';

  @override
  String chooseBuildSlot(String slot) {
    return 'اختر $slot';
  }

  @override
  String get compatiblePartsUpdated => 'قطع متوافقة مع تجميعتك · أسعار محدثة';

  @override
  String removeBuildSlot(String slot) {
    return 'إزالة $slot من التجميعة';
  }

  @override
  String get noBuildYet => 'لا توجد تجميعة حالياً';

  @override
  String get emptyBuildGuidance =>
      'اختر القطعة الأولى من الخانات بالأسفل، أو ابدأ بتجميعة متوافقة مقترحة.';

  @override
  String get startNewBuild => 'ابدأ تجميعة جديدة';

  @override
  String get currentBuild => 'تجميعتك الحالية';

  @override
  String completedSlots(String count) {
    return '$count مكتملة';
  }

  @override
  String get totalParts => 'إجمالي القطع';

  @override
  String get compatibility => 'التوافق';

  @override
  String get estimatedPower => 'الاستهلاك المتوقع';

  @override
  String get powerSupply => 'مزود الطاقة';

  @override
  String get reviewBuild => 'راجع التجميعة';

  @override
  String get completeMissingParts => 'أكمل القطع الناقصة';

  @override
  String get buildReady => 'تجميعتك مكتملة ومتوافقة. جاهز للشراء!';

  @override
  String get psuUpgraded => 'تمت ترقية مزود الطاقة وحل التنبيه';

  @override
  String get balancedBuild => 'تجميعة متوازنة — لا توجد تعارضات أو تنبيهات.';

  @override
  String addSlotPart(String slot) {
    return 'أضف $slot';
  }

  @override
  String get chooseCompatibleParts => 'اختر من القطع المتوافقة';

  @override
  String storesCount(String count) {
    return '$count متاجر';
  }

  @override
  String get powerAndUsage => 'الطاقة والاستهلاك';

  @override
  String get nearLimit => 'قريب من الحد';

  @override
  String get safe => 'آمن';

  @override
  String get estimatedConsumption => 'استهلاك تقديري';

  @override
  String get withoutPsu => 'بدون مزود';

  @override
  String powerSupplyWatts(String watts) {
    return 'مزود $watts';
  }

  @override
  String get addPsuForMargin => 'أضف مزود طاقة لحساب هامش الأمان.';

  @override
  String remainingPowerMargin(String remaining, String total) {
    return 'هامش الأمان المتاح ${remaining}W من أصل ${total}W.';
  }

  @override
  String get partsCompatibility => 'توافق القطع';

  @override
  String get recommendedReplacement => 'بديل متوافق مقترح';

  @override
  String get replacePart => 'استبدال القطعة المحددة';

  @override
  String get replacementApplied => 'تم استبدال القطعة ببديل متوافق.';

  @override
  String get allPartsCompatible =>
      'كل القطع المختارة تعمل مع بعضها بدون تعارضات.';

  @override
  String warningsNeedReview(String count) {
    return 'يوجد $count تنبيه يحتاج مراجعة قبل الشراء.';
  }

  @override
  String get browseParts => 'تصفح القطع';

  @override
  String get componentCpu => 'المعالج';

  @override
  String get componentMotherboard => 'اللوحة الأم';

  @override
  String get componentGpu => 'كارت الشاشة';

  @override
  String get componentRam => 'الرامات';

  @override
  String get componentPsu => 'مزود الطاقة';

  @override
  String get componentCase => 'الصندوق';

  @override
  String get componentCooler => 'التبريد';

  @override
  String get componentStorage => 'التخزين';

  @override
  String trackedProducts(String count) {
    return '$count منتجات مرصودة';
  }

  @override
  String savedItemsCount(String count) {
    return '$count قطع محفوظة';
  }

  @override
  String get favoritesUnavailable => 'المفضلة هتتوفر في النسخة الكاملة';

  @override
  String get favoritesEmptyTitle => 'لسه مفيش منتجات محفوظة';

  @override
  String get favoritesEmptyDescription =>
      'اضغط على القلب في أي منتج عشان تحفظه هنا.';

  @override
  String get favoritesLoadFailed => 'تعذر تحميل المفضلة. حاول مرة تانية.';

  @override
  String get favoritesSaveFailed =>
      'تعذر حفظ المنتج في المفضلة. حاول مرة تانية.';

  @override
  String get addToFavorites => 'أضف للمفضلة';

  @override
  String get removeFromFavorites => 'إزالة من المفضلة';

  @override
  String get startComparingProducts => 'ابدأ مقارنة منتجين';

  @override
  String selectedProductsCount(String count) {
    return '$count منتجات مختارة';
  }

  @override
  String get trackLast30Days => 'تتبع آخر 30 يوم';

  @override
  String get accountEditUnavailable => 'تعديل البيانات متاح في النسخة الكاملة';

  @override
  String get profileNameUpdated => 'تم تحديث اسمك.';

  @override
  String get profileNameRequired => 'اكتب اسمك للمتابعة.';

  @override
  String get appLegalese => 'تجميعة · سوق قطع ومقارنة أسعار في مصر';

  @override
  String get aboutDescription =>
      'تساعدك تجميعة على مقارنة أسعار أجهزة الكمبيوتر المحمول ومكونات الكمبيوتر في مصر، وتجهيز تجميعات متوافقة، والاحتفاظ باختياراتك في مكان واحد.';

  @override
  String get aboutCompareFeature => 'قارن أحدث العروض من المتاجر المحلية';

  @override
  String get aboutBuildFeature => 'خطط لتجميعة كمبيوتر مع مراعاة توافق القطع';

  @override
  String get aboutLaptopFeature => 'اعثر على لابتوب مناسب لميزانيتك واحتياجاتك';

  @override
  String get aboutPriceDisclaimer =>
      'قد تتغير الأسعار وحالة التوفر. تأكد من أحدث التفاصيل لدى المتجر.';

  @override
  String get guestMode => 'وضع الزائر';

  @override
  String get googleAccount => 'حساب Google';

  @override
  String get emailAccount => 'حساب بالبريد';

  @override
  String get guest => 'زائر';

  @override
  String get signInToSaveWork => 'سجّل دخولك عشان تحفظ شغلك';

  @override
  String get myBuildsLabel => 'تجميعاتي';

  @override
  String get activeAlertsLabel => 'تنبيهات نشطة';

  @override
  String get savedFavoritesLabel => 'مفضلة';

  @override
  String get saveWorkTitle => 'احفظ شغلك على حسابك';

  @override
  String get saveWorkDescription =>
      'سجّل دخولك عشان تجميعاتك وتنبيهاتك تفضل معاك.';

  @override
  String get openBuild => 'فتح التجميعة';

  @override
  String get categoryCpu => 'المعالجات';

  @override
  String get all => 'الكل';

  @override
  String get categoryGpu => 'كروت الشاشة';

  @override
  String get categoryMotherboard => 'اللوحات الأم';

  @override
  String get categoryRam => 'الرامات';

  @override
  String get categoryStorage => 'التخزين';

  @override
  String get categoryPsu => 'مزودات الطاقة';

  @override
  String get categoryCooler => 'التبريد';

  @override
  String get categoryCase => 'الصناديق';

  @override
  String get categoryLaptop => 'اللابتوبات';

  @override
  String get categoryPrebuilt => 'أجهزة كمبيوتر جاهزة';

  @override
  String get finderLaptop => 'لابتوب';

  @override
  String get finderDesktop => 'كمبيوتر مكتبي';

  @override
  String get finderLaptopDescription => 'خفيف وسهل التنقل';

  @override
  String get finderDesktopDescription => 'أداء أعلى وإمكانية ترقية';

  @override
  String get usageGaming => 'الألعاب';

  @override
  String get usageProgramming => 'البرمجة';

  @override
  String get usageDesign => 'التصميم الجرافيكي';

  @override
  String get usageVideoEditing => 'المونتاج';

  @override
  String get usage3d => 'التصميم ثلاثي الأبعاد';

  @override
  String get usageOffice => 'الدراسة والمكتب';

  @override
  String get usageDaily => 'الاستخدام اليومي';

  @override
  String get usageAi => 'الذكاء الاصطناعي';

  @override
  String get priorityPerformance => 'أقصى أداء';

  @override
  String get priorityValue => 'أفضل قيمة مقابل السعر';

  @override
  String get priorityUpgradeability => 'قابلية الترقية';

  @override
  String get priorityPortability => 'سهولة التنقل';

  @override
  String get priorityBattery => 'عمر البطارية';

  @override
  String get priorityQuiet => 'تشغيل هادئ';

  @override
  String get priorityBalanced => 'أداء متوازن';

  @override
  String get marketBestValue => 'أفضل قيمة مقابل السعر';

  @override
  String get marketBestValueDescription => 'نفضّل السعر الإجمالي والقيمة.';

  @override
  String get laptopUseGaming => 'الألعاب';

  @override
  String get laptopUseEngineering => 'الهندسة';

  @override
  String get laptopUseEditing => 'المونتاج';

  @override
  String get laptopUse3d => 'التصميم 3D';

  @override
  String get laptopUseStudent => 'الدراسة';

  @override
  String get specSocket => 'المقبس';

  @override
  String get specSockets => 'المقابس المدعومة';

  @override
  String get specCores => 'الأنوية';

  @override
  String get specTdp => 'الاستهلاك';

  @override
  String get specGpuReferencePower => 'قدرة بطاقة الرسوميات المرجعية';

  @override
  String get specMinimumPsu => 'الحد الأدنى الموصى به لمزود الطاقة';

  @override
  String get specCooling => 'قدرة التبريد';

  @override
  String get specMemory => 'الذاكرة';

  @override
  String get specVram => 'ذاكرة كارت الشاشة';

  @override
  String get specLength => 'الطول';

  @override
  String get specHeight => 'الارتفاع';

  @override
  String get specType => 'النوع';

  @override
  String get specCapacity => 'السعة';

  @override
  String get specSpeed => 'السرعة';

  @override
  String get specWattage => 'القدرة';

  @override
  String get specEfficiency => 'الكفاءة';

  @override
  String get specFormFactor => 'الحجم';

  @override
  String get specInterface => 'الواجهة';

  @override
  String get specCpu => 'المعالج';

  @override
  String get specGpu => 'كارت الشاشة';

  @override
  String get specRam => 'الرام';

  @override
  String get specStorage => 'التخزين';

  @override
  String get specScreen => 'الشاشة';

  @override
  String get specWeight => 'الوزن';

  @override
  String get specBattery => 'البطارية';

  @override
  String get specMaxGpu => 'أقصى طول لكارت الشاشة';

  @override
  String get specMaxCooler => 'أقصى ارتفاع للمبرد';

  @override
  String get budgetRange5to15 => '٥ – ١٥ ألف';

  @override
  String get budgetRange15to30 => '١٥ – ٣٠ ألف';

  @override
  String get budgetRange30to50 => '٣٠ – ٥٠ ألف';

  @override
  String get budgetRange50to75 => '٥٠ – ٧٥ ألف';

  @override
  String get budgetRange75to100 => '٧٥ – ١٠٠ ألف';

  @override
  String get budgetRange100to150 => '١٠٠ – ١٥٠ ألف';

  @override
  String get budgetOver150 => 'أكثر من ١٥٠ ألف';

  @override
  String get budgetEconomic => 'اقتصادي';

  @override
  String get budgetMedium => 'متوسط';

  @override
  String get budgetMidHigh => 'متوسط – عالي';

  @override
  String get budgetHigh => 'عالي';

  @override
  String get budgetPremium => 'بريميوم';

  @override
  String get chooseApplicableUses =>
      'هتستخدم الجهاز في إيه؟ اختار كل اللي ينطبق عليك.';

  @override
  String get productDetailsTitle => 'تفاصيل المنتج';

  @override
  String get removeFromComparison => 'إزالة من المقارنة';

  @override
  String get addToComparison => 'أضف للمقارنة';

  @override
  String copiedProductLink(String product) {
    return 'تم نسخ رابط $product';
  }

  @override
  String addedProductToFavorites(String product) {
    return 'تمت إضافة $product للمفضلة';
  }

  @override
  String removedProductFromFavorites(String product) {
    return 'تمت إزالة $product من المفضلة';
  }

  @override
  String get keySpecifications => 'أهم المواصفات';

  @override
  String get quickSummaryBeforeBuying => 'الملخص السريع قبل ما تشتري';

  @override
  String get availableOffers => 'العروض المتاحة';

  @override
  String trustedStorePriceSpread(String count, String spread) {
    return '$count متاجر موثوقة · فرق الأسعار حتى $spread';
  }

  @override
  String trustedStoresUpdated(String count) {
    return '$count متاجر موثوقة · الأسعار محدثة';
  }

  @override
  String bestPriceAmount(String price) {
    return 'أفضل سعر $price';
  }

  @override
  String get priceHistoryTitle => 'تاريخ السعر';

  @override
  String get last30DaysDaily => 'آخر 30 يوم · نتابع التغير يومياً';

  @override
  String get stable => 'مستقر';

  @override
  String below30DayAverage(String percent) {
    return 'أقل من متوسط 30 يوم بنسبة $percent%';
  }

  @override
  String get lowestPrice => 'أقل سعر';

  @override
  String get highestPrice => 'أعلى سعر';

  @override
  String get currentPrice => 'السعر الحالي';

  @override
  String get aboutProduct => 'عن المنتج';

  @override
  String get priceVerificationDisclaimer =>
      'كل سعر معروض له مصدر ووقت تحقق. الأسعار استرشادية وقابلة للتغير من المتجر.';

  @override
  String monthlyChange(String percent) {
    return '$percent% هذا الشهر';
  }

  @override
  String get bestAvailablePrice => 'أفضل سعر متاح';

  @override
  String bestPriceFromMerchant(String merchant) {
    return 'أفضل سعر من $merchant';
  }

  @override
  String lastUpdatedWarranty(String time) {
    return 'آخر تحديث $time · شامل الضمان';
  }

  @override
  String get inStock => 'متوفر';

  @override
  String get outOfStock => 'غير متوفر';

  @override
  String addingAlertFor(String product) {
    return 'جاري تسجيل تنبيه $product...';
  }

  @override
  String get addLaptopToCompare => 'أضف اللابتوب للمقارنة';

  @override
  String addToBuildPrice(String price) {
    return 'أضف إلى التجميعة · $price';
  }

  @override
  String get addToBuildFlowTitle => 'أضف إلى تجميعة';

  @override
  String addToBuildFlowSubtitle(String product) {
    return 'اختار مكان $product.';
  }

  @override
  String get addToBuildNewAction => 'ابدأ تجميعة جديدة';

  @override
  String addToBuildNewHint(String product, String slot) {
    return 'ابدأ من جديد مع $product في خانة $slot.';
  }

  @override
  String get addToBuildExistingHeader => 'تجميعات الكمبيوتر';

  @override
  String get addToBuildNoExisting =>
      'لسه مفيش تجميعات محفوظة. ابدأ تجميعة جديدة بالقطعة دي.';

  @override
  String addToBuildActionAdd(String slot) {
    return 'أضف إلى $slot';
  }

  @override
  String addToBuildActionReplace(String slot) {
    return 'استبدل $slot';
  }

  @override
  String addToBuildActionUpdate(String slot) {
    return 'حدّث $slot';
  }

  @override
  String get addToBuildActionOpen => 'افتح التجميعة';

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
    return 'تستبدل $component بـ $product في تجميعة \"$build\"؟';
  }

  @override
  String get addToBuildAlreadyPresent => 'القطعة دي موجودة بالفعل في التجميعة.';

  @override
  String addToBuildAlreadyInOtherBuild(String builds) {
    return 'المكوّن ده موجود بالفعل في $builds، وتم إخفاء التجميعات دي.';
  }

  @override
  String get addToBuildNoEligibleBuilds =>
      'مفيش تجميعات محفوظة تانية ينفع تضيف لها المكوّن ده.';

  @override
  String get addToBuildUpdateFailed => 'تعذر تحديث التجميعة. حاول مرة تانية.';

  @override
  String get addToBuildUnsupported =>
      'المنتج ده مش مكوّن كمبيوتر ينفع إضافته للتجميعة.';

  @override
  String get addToBuildUpdating => 'جاري تحديث التجميعة…';

  @override
  String addToBuildUpdateDone(String product) {
    return 'تم تحديث التجميعة وإضافة $product';
  }

  @override
  String addToBuildNewDone(String product) {
    return 'بدأنا تجميعة جديدة بـ $product';
  }

  @override
  String productAddedToBuild(String product) {
    return 'تمت إضافة $product إلى تجميعتك';
  }

  @override
  String merchantLinkUnavailable(String merchant) {
    return 'رابط $merchant غير متاح حالياً.';
  }

  @override
  String couldNotOpenMerchant(String merchant) {
    return 'تعذر فتح متجر $merchant.';
  }

  @override
  String rejectListingPrompt(String title) {
    return 'هل تريد استبعاد \"$title\" من المطابقة؟';
  }

  @override
  String get productSearchTitle => 'اختيار المنتج المطابق';

  @override
  String get productNameOrModel => 'اسم المنتج أو الموديل';

  @override
  String productSearchError(String error) {
    return 'تعذر البحث: $error';
  }

  @override
  String get noResults => 'لا توجد نتائج.';

  @override
  String get listingMatchedSuccess => 'تم ربط المنتج وإعادة احتساب عروضه.';

  @override
  String get listingRejectedSuccess => 'تم استبعاد الإعلان.';

  @override
  String get noProductsToCompare => 'ما فيش منتجات للمقارنة';

  @override
  String get comparison => 'المقارنة';

  @override
  String get bestPrice => 'الأفضل سعراً';

  @override
  String get noAlertsYet => 'مفيش تنبيهات لسه';

  @override
  String get managePriceAlerts => 'هنقولك أول ما السعر ينزل لهدفك';

  @override
  String get optional => 'اختياري';

  @override
  String get requirementsHeroTitle => 'أخبرنا باحتياجاتك';

  @override
  String get requirementsHeroDescription =>
      'اختر الأولويات والتفضيلات، وسنرشح الأنسب لميزانيتك من المتاجر المصرية.';

  @override
  String get priorityHeading => 'الأولوية الأهم';

  @override
  String get chooseOne => 'اختر واحدة';

  @override
  String get desktopBuildExplanation =>
      'يتكون الكمبيوتر المكتبي من قطع منفصلة، لذلك نختار كل قطعة بما يناسب الميزانية.';

  @override
  String get finderExactStorageHint =>
      'يجب أن تطابق سعة التخزين المختارة الرقم المحدد؛ لن نستبدلها بوحدة أكبر.';

  @override
  String get marketPreferencesDescription =>
      'اختر ما إذا كنت تفضل السعر الإجمالي والقيمة.';

  @override
  String get noPreference => 'بدون تفضيل';

  @override
  String get brandPreference => 'العلامة التجارية';

  @override
  String get marketPreferences => 'تفضيلات السوق المصري';

  @override
  String get smartBuildAssistant => 'مساعد التجميع الذكي';

  @override
  String get buildWithinBudget => 'جمّع جهازك\nبميزانيتك';

  @override
  String get buildHeroDescription =>
      'حدد ميزانيتك واستخدامك، وسنختار القطع المتوافقة بأفضل سعر في مصر.';

  @override
  String get laptopsForGamingBudget => 'بميزانية 65,000 ج.م واهتمامك بالألعاب';

  @override
  String get allLaptops => 'كل اللابتوبات';

  @override
  String get livePriceDisclaimer =>
      'لكل سعر مصدر ووقت تحديث موثق. لا نعرض سعراً قديماً كسعر حي.';

  @override
  String get activeStores => 'متاجر نشطة';

  @override
  String get trackedOffer => 'عرض متابع';

  @override
  String get lastUpdate => 'آخر تحديث';

  @override
  String get smartRecommendation => 'ترشيح ذكي';

  @override
  String availableInStores(String count) {
    return 'متوفر في $count متاجر';
  }

  @override
  String get sortResults => 'ترتيب النتائج';

  @override
  String get sort => 'ترتيب';

  @override
  String get sortRecommended => 'الأنسب لك';

  @override
  String get sortPriceLow => 'الأقل سعراً';

  @override
  String get sortPriceHigh => 'الأعلى سعراً';

  @override
  String get sortDiscount => 'أكبر خصم';

  @override
  String get popularSearchesThisWeek => 'الأكثر بحثاً هذا الأسبوع';

  @override
  String get browseByCategory => 'تصفح حسب القسم';

  @override
  String get trendingNow => 'الأكثر رواجاً الآن';

  @override
  String offersCount(String count) {
    return '$count عروض';
  }

  @override
  String get brandName => 'تجميعة';

  @override
  String get brandTagline => 'ابنِ بذكاء. وفّر أكثر.';

  @override
  String get alertsNotificationsInfo => 'تصل إليك كل التنبيهات عبر الإشعارات.';

  @override
  String get priceMonitoringDescription =>
      'نتابع الأسعار وفق جدول محدد وننبهك عند وصولها إلى السعر المستهدف.';

  @override
  String get priceMonitoringTitle => 'متابعة الأسعار والتنبيهات';

  @override
  String get allAlertsEnabledBadge => 'الكل مفعّل';

  @override
  String get someAlertsEnabledBadge => 'مفعّل جزئياً';

  @override
  String get activeAlert => 'تنبيه نشط';

  @override
  String get trackedProduct => 'منتج مرصود';

  @override
  String get allAlertsWorkingMessage =>
      'كل التنبيهات تعمل. سنبلغك فور انخفاض السعر.';

  @override
  String get someAlertsStoppedMessage =>
      'بعض التنبيهات متوقفة. فعّلها كي لا يفوتك العرض.';

  @override
  String get allAlertsEnabledNotice => 'تم تفعيل كل التنبيهات';

  @override
  String get allAlertsPausedNotice => 'تم إيقاف كل التنبيهات مؤقتاً';

  @override
  String get disableAllAlerts => 'إيقاف الكل';

  @override
  String get enableAllAlerts => 'تفعيل الكل';

  @override
  String get alertAtAnyPriceDrop => 'نبّهني عند أي انخفاض في السعر';

  @override
  String targetPriceAmount(String amount) {
    return 'الهدف: $amount';
  }

  @override
  String get targetReached => 'وصل السعر إلى هدفك 🎉';

  @override
  String amountRemainingToTarget(String amount) {
    return 'متبقي $amount للوصول إلى الهدف';
  }

  @override
  String discountPercent(String percent) {
    return 'انخفض $percent%';
  }

  @override
  String get viewProduct => 'عرض المنتج';

  @override
  String get productDetailsUnavailable => 'تفاصيل المنتج غير متاحة حالياً';

  @override
  String get laptopsPageTitle => 'اللابتوب المناسب لك';

  @override
  String get laptopsPageSubtitle => 'ترشيحات ذكية حسب استخدامك وميزانيتك';

  @override
  String get bestLaptopPicks => 'أفضل الاختيارات لك';

  @override
  String get rankedByMatch => 'مرتبة حسب التطابق';

  @override
  String get noLaptopMatch => 'لا يوجد لابتوب مطابق';

  @override
  String get adjustLaptopFilters =>
      'جرّب زيادة الميزانية أو اختيار استخدام آخر أو تضمين الموديلات المستوردة.';

  @override
  String get resetLaptopFilters => 'إعادة ضبط الفلاتر';

  @override
  String get laptopRecommendationDisclaimer =>
      'تعتمد الترشيحات على الأداء لاستخدامك والتوفر المحلي والقيمة مقابل السعر. الأسعار استرشادية.';

  @override
  String get laptopUseQuestion => 'ما استخدامك له؟';

  @override
  String get laptopUsePrompt => 'سنرتب لك أفضل الموديلات المناسبة';

  @override
  String get yourBudgetLabel => 'ميزانيتك';

  @override
  String get localStockOnly => 'المتاح محلياً فقط';

  @override
  String get noImportWait => 'دون انتظار الاستيراد';

  @override
  String get laptopLoadError => 'تعذر تحميل ترشيحات اللابتوبات.';

  @override
  String matchPercent(String percent) {
    return 'درجة الملاءمة $percent/100';
  }

  @override
  String finderSpecCoverage(String percent) {
    return 'المواصفات المحتسبة $percent%';
  }

  @override
  String get finderBuildStatus => 'حالة التجميعة';

  @override
  String get finderBuildComplete => 'مكتملة';

  @override
  String get finderBuildIncomplete => 'غير مكتملة';

  @override
  String get imported => 'مستورد';

  @override
  String get laptopDetailsTitle => 'اللابتوب المناسب';

  @override
  String get laptopDetailsSubtitle => 'مقارنة وتفاصيل قبل الشراء';

  @override
  String get share => 'مشاركة';

  @override
  String suitableForUse(String useCase) {
    return 'مناسب لاستخدام $useCase';
  }

  @override
  String get laptopScoringExplanation =>
      'درجة إرشادية مبنية على المواصفات المتاحة وليست احتمالاً لمدى الملاءمة. نقص المواصفات يقلل الثقة.';

  @override
  String get whyThisLaptop => 'لماذا هذا الاختيار؟';

  @override
  String get useCasePerformance => 'الأداء حسب الاستخدام';

  @override
  String get laptopMatchDisclaimer =>
      'تعتمد نسبة التطابق على المواصفات والاستخدام ولا تمثل ضماناً نهائياً. راجع المتجر قبل الشراء.';

  @override
  String addedLaptopToFavorites(String laptop) {
    return 'تمت إضافة $laptop إلى المفضلة';
  }

  @override
  String get bestChoice => 'الاختيار الأول';

  @override
  String get seeDetailsAndCompare => 'اعرف التفاصيل وقارن';

  @override
  String updatedMinutesAgo(String count) {
    return 'آخر تحديث منذ $count دقيقة';
  }

  @override
  String get bestOffer => 'أفضل عرض';

  @override
  String lastChecked(String time) {
    return 'آخر تحقق: $time';
  }

  @override
  String unavailableLastChecked(String time) {
    return 'غير متوفر حالياً · آخر تحقق: $time';
  }

  @override
  String get finderDesktopPicks => 'تجميعات مقترحة';

  @override
  String get finderLaptopPicks => 'أفضل اختيارات اللابتوب';

  @override
  String get requestSummary => 'ملخص طلبك';

  @override
  String marketPreferencesCount(String count) {
    return '$count تفضيل سوق';
  }

  @override
  String get finderLiveSource =>
      'الترشيحات مباشرة من خادم تجميعة وبأسعار المتاجر.';

  @override
  String get finderFallbackSource =>
      'تعذر الوصول للخادم — هذه ترشيحات محلية تقريبية.';

  @override
  String get finderLoadError => 'تعذر جلب الترشيحات. حاول مرة أخرى.';

  @override
  String get finderPreparingRecommendations => 'جارٍ تجهيز الترشيحات…';

  @override
  String get firstChoice => 'الاختيار الأول';

  @override
  String aboveBudgetBy(String amount) {
    return 'أعلى من الميزانية بـ $amount';
  }

  @override
  String get viewDetails => 'اعرف التفاصيل';

  @override
  String get copyBestOfferLink => 'انسخ رابط أفضل عرض';

  @override
  String get saveToFavorites => 'أعجبني واحفظ';

  @override
  String get saveNewBuild => 'تجميعة جديدة';

  @override
  String get saveBuildTitle => 'احفظ التجميعة';

  @override
  String get buildName => 'اسم التجميعة';

  @override
  String get buildNameExample => 'مثال: تجميعة الألعاب';

  @override
  String get saveLaptopTitle => 'احفظ اللابتوب';

  @override
  String get addLaptopToMyBuilds => 'أضف إلى تجميعاتي';

  @override
  String get laptopChoiceName => 'اسم الاختيار';

  @override
  String get laptopNameExample => 'مثال: لابتوب المونتاج';

  @override
  String get saveUnavailableNoProductIds =>
      'لا يمكن حفظ الترشيح لأنه لا يحتوي على معرّفات منتجات صريحة.';

  @override
  String savedToMyBuilds(String name) {
    return 'تم حفظ \"$name\" في تجميعاتي';
  }

  @override
  String saveBuildError(String error) {
    return 'تعذر حفظ التجميعة: $error';
  }

  @override
  String saveLaptopError(String error) {
    return 'تعذر حفظ اللابتوب: $error';
  }

  @override
  String get saveBuildFailed => 'تعذر حفظ التجميعة. حاول مرة أخرى.';

  @override
  String get saveLaptopFailed => 'تعذر حفظ اللابتوب. حاول مرة أخرى.';

  @override
  String get cancelAction => 'إلغاء';

  @override
  String get saveAction => 'احفظ';

  @override
  String get bestValue => 'أفضل قيمة';

  @override
  String get higherPerformance => 'أداء أعلى';

  @override
  String get alternativeBuild => 'تجميعة بديلة';

  @override
  String caseOptionsCount(String count) {
    return 'خيارات أخرى للصندوق ($count)';
  }

  @override
  String get originalCase => 'الصندوق الأصلي';

  @override
  String gpuOptionsCount(String count) {
    return 'خيارات أخرى لكارت الشاشة ($count)';
  }

  @override
  String get originalGpu => 'كارت الشاشة الأصلي';

  @override
  String get compatible => 'متوافقة';

  @override
  String get needsReview => 'تحتاج إلى مراجعة';

  @override
  String partsCount(String count) {
    return '$count قطع';
  }

  @override
  String closestBuildOverBudget(String amount) {
    return 'أقرب تجميعة أعلى من ميزانيتك بـ $amount';
  }

  @override
  String get powerConsumption => 'الاستهلاك';

  @override
  String get recommendedPsu => 'مزود الطاقة المقترح';

  @override
  String get copyOfferLinkSuccess => 'تم نسخ رابط العرض.';

  @override
  String get openBuildInBuilder => 'افتح التجميعة في المُجمّع';

  @override
  String get finderPriceDisclaimer =>
      'الأسعار استرشادية وتتغير حسب المتجر والتوفر. أكد السعر النهائي قبل الشراء.';

  @override
  String get newSearch => 'بحث جديد';

  @override
  String get bestAvailableOffer => 'أفضل سعر متاح';

  @override
  String get unknownCategory => 'غير محدد';

  @override
  String get currencyEgp => 'ج.م';

  @override
  String get showRecommendations => 'اعرض الترشيحات';

  @override
  String get accountTitle => 'حسابي';

  @override
  String minutesAgo(String count) {
    return 'منذ $count دقيقة';
  }

  @override
  String compareSelectedCount(String count, String total) {
    return '$count من $total منتجات';
  }

  @override
  String compareInstructions(String count) {
    return 'الأسعار والمواصفات محدثة من الكتالوج. أضف حتى $count منتجات وشوف الفروق قبل الشراء.';
  }

  @override
  String get compareEmptyMessage =>
      'افتح تفاصيل أي منتج أو لابتوب واضغط \"أضف للمقارنة\"، وتقدر تقارن لحد 4 منتجات جنب بعض.';

  @override
  String get specsSideBySide => 'المواصفات جنب بعض';

  @override
  String get product => 'المنتج';

  @override
  String get unavailable => 'غير متوفر';

  @override
  String maxCompareItems(String count) {
    return 'المقارنة وصلت للحد الأقصى ($count منتجات).';
  }

  @override
  String removedFromComparison(String product) {
    return 'تمت إزالة $product من المقارنة';
  }

  @override
  String addedToComparison(String product) {
    return 'تمت إضافة $product للمقارنة';
  }

  @override
  String get notificationsEnabled => 'تم تفعيل الإشعارات على هذا الجهاز.';

  @override
  String get notificationsPermissionDenied =>
      'فعّل صلاحية الإشعارات من إعدادات الجهاز لاستقبال تنبيهات الأسعار.';

  @override
  String get notificationsSetupFailed =>
      'تعذر تفعيل الإشعارات الآن. حاول مرة أخرى.';

  @override
  String get authUnavailable =>
      'تسجيل الدخول غير متاح على هذا الجهاز. يمكنك المتابعة كضيف أو المحاولة لاحقًا.';

  @override
  String get splashRealPrices => 'أسعار حقيقية من متاجر مصرية';

  @override
  String get googleSignInContinue => 'المتابعة باستخدام Google';

  @override
  String get googleSigningIn => 'جارٍ تسجيل الدخول…';

  @override
  String get homeLoadFailed => 'تعذر تحميل الصفحة الرئيسية. حاول مرة أخرى.';

  @override
  String get catalogLoadFailed => 'تعذر تحميل المنتجات. حاول مرة أخرى.';

  @override
  String get buildLoadFailed => 'تعذر تحميل التجميعة.';

  @override
  String get productLoadFailed => 'تعذر تحميل تفاصيل المنتج.';

  @override
  String get laptopLoadFailed => 'تعذر تحميل ترشيحات اللابتوبات.';

  @override
  String get finderChooseDevice => 'اختر نوع الجهاز أولاً.';

  @override
  String get finderChooseUsage => 'اختر استخداماً واحداً على الأقل.';

  @override
  String get finderLoadFailed => 'تعذر جلب الترشيحات. حاول مرة أخرى.';

  @override
  String get alertsUpdated => 'تم تحديث التنبيه.';

  @override
  String get alertsDeleted => 'تم حذف التنبيه.';

  @override
  String get alertsAllUpdated => 'تم تحديث جميع التنبيهات.';

  @override
  String get alertSaved => 'تم حفظ تنبيه السعر.';

  @override
  String get alertsUpdateFailed => 'تعذر تحديث التنبيه.';

  @override
  String get alertsDeleteFailed => 'تعذر حذف التنبيه.';

  @override
  String get alertsAllUpdateFailed => 'تعذر تحديث جميع التنبيهات.';

  @override
  String get alertCreateFailed => 'تعذر إنشاء التنبيه.';

  @override
  String get alertSavedNotificationUnavailable =>
      'تم حفظ التنبيه، لكن تعذر تفعيل إشعارات الجهاز.';

  @override
  String get alertSavedNotificationPermission =>
      'تم حفظ التنبيه؛ فعّل صلاحية الإشعارات لاستقبال التنبيهات فوراً.';

  @override
  String get alertSavedNotificationToken =>
      'تم حفظ التنبيه، لكن تعذر الحصول على رمز إشعارات الجهاز.';

  @override
  String get alertSavedNotificationRegistration =>
      'تم حفظ التنبيه، لكن تعذر تسجيل إشعارات الجهاز.';

  @override
  String get notificationDefaultTitle => 'انخفض سعر منتج تتابعه';

  @override
  String get notificationOpenAction => 'عرض';

  @override
  String get notificationOpenCheckFailed =>
      'تعذر فحص الإشعار الذي فتح التطبيق.';

  @override
  String get notificationRestoreFailed =>
      'تعذرت استعادة تسجيل إشعارات هذا الجهاز.';

  @override
  String get notificationRegistrationFailed => 'تعذر تسجيل إشعارات هذا الجهاز.';

  @override
  String get notificationProductUnavailable =>
      'رابط المنتج غير متاح في هذا الإشعار.';

  @override
  String get notificationProductOpenFailed => 'تعذر فتح المنتج من هذا الإشعار.';

  @override
  String get resetPasswordEmailSent =>
      'أرسلنا رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني.';

  @override
  String get genericError => 'حدث خطأ. حاول مرة أخرى.';

  @override
  String get authInvalidEmail => 'أدخل عنوان بريد إلكتروني صحيحاً.';

  @override
  String get authUserDisabled => 'هذا الحساب متوقف. تواصل مع الدعم.';

  @override
  String get authInvalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get authEmailAlreadyInUse =>
      'هذا البريد مسجل بالفعل. جرّب تسجيل الدخول.';

  @override
  String get authWeakPassword => 'يجب ألا تقل كلمة المرور عن 6 أحرف.';

  @override
  String get authTooManyRequests =>
      'محاولات كثيرة. انتظر قليلاً ثم حاول مرة أخرى.';

  @override
  String get authNetworkError => 'تعذر الاتصال بالإنترنت.';

  @override
  String get authMethodDisabled => 'طريقة تسجيل الدخول هذه غير مفعّلة.';

  @override
  String get authDifferentCredential =>
      'هذا البريد مسجل بطريقة أخرى. جرّب تسجيل الدخول بالبريد.';

  @override
  String get authRecentLoginRequired => 'سجّل الدخول مرة أخرى للمتابعة.';

  @override
  String get finderIntegratedGraphics => 'رسوميات مدمجة';

  @override
  String get finderLaptopScreen13to14 => '13–14 بوصة';

  @override
  String get finderLaptopScreen15to16 => '15–16 بوصة';

  @override
  String get finderLaptopScreen17plus => '17 بوصة أو أكثر';

  @override
  String get buildPsuWarningTitle => 'توصية من تجميعة';

  @override
  String buildPsuWarningMessage(String gpu, String watts) {
    return '$gpu يستهلك $watts واط ويحتاج مزود طاقة بقدرة 750 واط على الأقل. نوصي بقدرة 850 واط لهامش أمان أكبر.';
  }

  @override
  String get buildPsuUpgrade => 'الترقية إلى مزود طاقة 850 واط';

  @override
  String get buildMissingPsuTitle => 'أضف مزود طاقة';

  @override
  String get buildMissingPsuMessage =>
      'لم يتم اختيار مزود طاقة بعد. سيُحسب الاستهلاك التقديري بمجرد إضافته.';

  @override
  String laptopReasonGamingPerformance(String gpu) {
    return 'أداء قوي للألعاب مع $gpu';
  }

  @override
  String get laptopReasonHighRefresh => 'شاشة عالية التحديث مناسبة للألعاب';

  @override
  String laptopReasonEngineeringCpu(String processor) {
    return 'معالج $processor مناسب للبرامج الهندسية';
  }

  @override
  String laptopReasonLargeProjects(String ram) {
    return 'ذاكرة $ram لفتح المشاريع الكبيرة';
  }

  @override
  String laptopReasonEditingGpu(String gpu) {
    return 'مناسب للمونتاج مع $gpu';
  }

  @override
  String laptopReasonAccurateDisplay(String display) {
    return 'شاشة $display بألوان دقيقة';
  }

  @override
  String laptopReasonRenderingMemory(String ram) {
    return 'ذاكرة $ram لرندر المشاهد';
  }

  @override
  String laptopReason3dGpu(String gpu) {
    return 'بطاقة $gpu لتسريع التصميم ثلاثي الأبعاد';
  }

  @override
  String get laptopReasonStudentValue =>
      'قيمة مناسبة للدراسة والاستخدام اليومي';

  @override
  String get laptopReasonLightweight => 'خفيف ومتوازن في الأداء';

  @override
  String get laptopReasonLocalStock => 'متوفر محلياً دون انتظار الاستيراد';

  @override
  String get laptopReasonUnderBudget => 'أقل من ميزانيتك مع فرصة للتوفير';

  @override
  String get laptopReasonStrongValue => 'أداء قوي مقابل السعر';

  @override
  String finderOverBudgetWarning(String amount) {
    return 'يتجاوز ميزانيتك بمبلغ $amount ج.م';
  }

  @override
  String get finderUnavailableWarning => 'غير متوفر محلياً حالياً';

  @override
  String get finderPsuIssue => 'راجع توصية مزود الطاقة لهذه التجميعة.';

  @override
  String get finderIssueDuplicateCategory =>
      'تم اختيار أكثر من مكوّن واحد للفئة نفسها.';

  @override
  String get finderIssueUnsupportedCategory =>
      'لا يمكن استخدام هذه الفئة من المنتجات في تجميعة كمبيوتر.';

  @override
  String finderIssueMissingComponent(String component) {
    return 'مطلوب لإكمال التجميعة: $component.';
  }

  @override
  String get finderIssueCpuSocketMismatch =>
      'مقبس المعالج غير متوافق مع مقبس اللوحة الأم.';

  @override
  String get finderIssueCpuSocketUnknown =>
      'بيانات مقبس المعالج أو اللوحة الأم غير متوفرة، لذلك تعذّر التحقق من التوافق.';

  @override
  String get finderIssueRamCapacityFallback =>
      'سعة الذاكرة المطلوبة غير متوفرة؛ يتم استخدام أقرب سعة متاحة.';

  @override
  String get finderIssueRamTypeMismatch =>
      'نوع الذاكرة غير متوافق مع اللوحة الأم.';

  @override
  String get finderIssueCpuMemoryMismatch =>
      'نوع الذاكرة الذي يدعمه المعالج غير متوافق مع اللوحة الأم.';

  @override
  String get finderIssueRamTypeUnknown =>
      'بيانات نوع الذاكرة غير متوفرة، لذلك تعذّر التحقق من التوافق.';

  @override
  String get finderIssueMotherboardFormFactorUnknown =>
      'بيانات مقاس اللوحة الأم غير متوفرة، لذلك تعذّر التحقق من ملاءمتها للصندوق.';

  @override
  String get finderIssueCaseFormFactorMismatch =>
      'مقاس اللوحة الأم غير متوافق مع الصندوق المحدد.';

  @override
  String get finderIssueCaseFormFactorUnknown =>
      'بيانات المقاسات التي يدعمها الصندوق غير متوفرة، لذلك تعذّر التحقق من ملاءمة اللوحة الأم.';

  @override
  String get finderIssueGpuTooLong =>
      'طول بطاقة الرسوميات يتجاوز المساحة المتاحة في الصندوق.';

  @override
  String get finderIssueCoolerSocketMismatch => 'المبرّد لا يدعم مقبس المعالج.';

  @override
  String get finderIssueCoolerSocketUnknown =>
      'بيانات المقابس التي يدعمها المبرّد غير متوفرة، لذلك تعذّر التحقق من التوافق.';

  @override
  String get finderIssueCoolerTooTall =>
      'ارتفاع المبرّد يتجاوز المساحة المتاحة في الصندوق.';

  @override
  String get finderIssueCoolerUndersized =>
      'قدرة المبرّد أقل من متطلبات طاقة المعالج.';

  @override
  String get finderIssuePowerEstimateIncomplete =>
      'بيانات طاقة المعالج أو بطاقة الرسوميات غير متوفرة، لذلك تعذّر التحقق من قدرة مزود الطاقة.';

  @override
  String get finderIssueGpuPowerReference =>
      'يُستخدم استهلاك طاقة مرجعي لبطاقة الرسوميات لغياب بيانات البطاقة الدقيقة؛ وقد تختلف الطاقة الفعلية حسب الطراز.';

  @override
  String get finderIssuePsuWattageUnknown =>
      'قدرة مزود الطاقة غير معروفة، لذلك تعذّر التحقق من هامش الطاقة.';

  @override
  String get finderIssuePsuUndersized =>
      'مزود الطاقة المحدد لا يوفر هامش الطاقة الموصى به.';

  @override
  String get finderIssuePsuConnectors =>
      'مزود الطاقة لا يحتوي على موصلات الطاقة التي تحتاجها بطاقة الرسوميات.';

  @override
  String get viewCompatibilityDetails => 'عرض تفاصيل التوافق';

  @override
  String get finderIssueStorageNoM2 =>
      'وحدة التخزين NVMe تتطلب منفذ M.2، لكن اللوحة الأم لا تحتوي عليه.';

  @override
  String get finderIssueStorageNoSata =>
      'وحدة التخزين SATA تتطلب منفذ SATA، لكن اللوحة الأم لا تحتوي عليه.';

  @override
  String get finderIssueMissingCooler =>
      'تم اختيار معالج عالي الطاقة دون مبرّد إضافي. تأكد من إرفاق مبرّد مع المعالج.';

  @override
  String get finderIssueNoEligibleOffer =>
      'لا يوجد عرض مؤهل من المتاجر لهذا المكوّن.';

  @override
  String get finderIssueGeneric => 'راجع تفاصيل توافق التجميعة هذه قبل الشراء.';

  @override
  String finderApiGpuReason(String value, String usage) {
    return 'بطاقة $value عامل أساسي لأحمال $usage.';
  }

  @override
  String finderApiCpuReason(String value, String usage) {
    return 'يوفر $value قدرة المعالجة اللازمة لاستخدام $usage.';
  }

  @override
  String finderApiRamReason(String value, String usage) {
    return 'تدعم ذاكرة $value تعدد المهام في $usage.';
  }

  @override
  String finderApiStorageReason(String value) {
    return 'توفر مساحة $value مجالاً للملفات والمشاريع الكبيرة.';
  }

  @override
  String finderApiDisplayReason(String value, String usage) {
    return 'شاشة $value مناسبة لأحمال $usage.';
  }

  @override
  String finderApiPortabilityReason(String value) {
    return 'يسهل حمل هذا الجهاز بوزن $value.';
  }

  @override
  String finderApiBatteryReason(String value) {
    return 'تدعم بطارية $value الاستخدام لفترة أطول دون شاحن.';
  }

  @override
  String finderApiFitsBudgetReason(String budget, String remaining) {
    return 'يناسب ميزانيتك البالغة $budget ج.م ويتبقى منها $remaining ج.م.';
  }

  @override
  String finderApiOverBudgetReason(String amount) {
    return 'لم يناسب الميزانية جهاز مؤهل؛ يتجاوز هذا الخيار الميزانية بمبلغ $amount ج.م.';
  }

  @override
  String finderBudgetLowerOption(String amount) {
    return 'يتوفر خيار مناسب بسعر $amount إذا أردت إنفاق مبلغ أقل.';
  }

  @override
  String finderBudgetUpperOption(String amount) {
    return 'يتوفر خيار مناسب بسعر $amount إذا رفعت ميزانيتك.';
  }

  @override
  String finderBudgetMinimum(String amount) {
    return 'ارفع ميزانيتك: أقل ميزانية لخيار مناسب هي $amount.';
  }

  @override
  String finderApiMedianReason(String percent) {
    return 'سعره أقل بنسبة $percent% من متوسط الأجهزة المطابقة.';
  }

  @override
  String finderApiMissingSpecWarning(String label) {
    return 'مواصفة $label غير موجودة ضمن المواصفات المعتمدة، لذلك لم تدخل في التقييم.';
  }

  @override
  String finderApiUnknownSpecWarning(String label, String value) {
    return 'قيمة $label “$value” غير مدرجة في جدول التقييم، لذلك لم تدخل فيه.';
  }

  @override
  String finderApiSpecCoverageWarning(String percent) {
    return 'تغطية المواصفات $percent%. أضف مزيداً من التفاصيل لتحسين دقة التقييم.';
  }

  @override
  String get justNow => 'الآن';

  @override
  String get unknownTime => 'غير معروف';

  @override
  String hoursAgo(String count) {
    return 'منذ $count ساعة';
  }

  @override
  String daysAgo(String count) {
    return 'منذ $count يوم';
  }

  @override
  String monthsAgo(String count) {
    return 'منذ $count شهر';
  }

  @override
  String get openSavedBuild => 'فتح التجميعة';

  @override
  String get backendDebugTitle => 'اختبار الاتصال بالخادم';

  @override
  String get backendDebugHelp =>
      'للمحاكي استخدم 10.0.2.2، ولجهاز حقيقي استخدم عنوان IP لجهازك على الشبكة نفسها.';

  @override
  String get backendBaseUrl => 'عنوان الخادم الأساسي';

  @override
  String get copyIdToken => 'نسخ ID token';

  @override
  String get copyFcmToken => 'نسخ FCM token';

  @override
  String get testAuthMe => 'اختبار /auth/me';

  @override
  String get testAuthSync => 'اختبار /auth/sync';

  @override
  String get backendDebugReady => 'جاهز لاختبار الاتصال بالخادم.';

  @override
  String get backendUrlRequired => 'أدخل عنوان الخادم أولاً.';

  @override
  String get backendDebugRunning => 'جارٍ التنفيذ…';

  @override
  String backendDebugFailed(String error) {
    return 'فشل: $error';
  }

  @override
  String get firebaseIdTokenCopied => 'تم نسخ Firebase ID token إلى الحافظة.';

  @override
  String get requestFcmTokenInProgress =>
      'جارٍ طلب صلاحية الإشعارات وجلب FCM token…';

  @override
  String get fcmTokenNotReturned => 'لم يتم إرجاع رمز.';

  @override
  String fcmTokenUnavailable(String status, String error) {
    return 'FCM token غير متاح\nالصلاحية=$status\n$error';
  }

  @override
  String fcmTokenCopied(String status, String apns, String token) {
    return 'تم نسخ FCM token\nالصلاحية=$status\nAPNs=$apns\n$token';
  }

  @override
  String fcmTokenCopiedAndRegistered(String status, String apns, String token) {
    return 'تم نسخ FCM token وتسجيل الجهاز\nالصلاحية=$status\nAPNs=$apns\n$token';
  }

  @override
  String fcmTokenFailed(String error) {
    return 'تعذر جلب FCM token: $error';
  }

  @override
  String get unknownMerchant => 'متجر';

  @override
  String get reviewRequestFailed => 'تعذر إكمال الطلب. حاول مرة أخرى.';

  @override
  String get reviewLoadFailed => 'تعذر تحميل قائمة المراجعة. حاول مرة أخرى.';

  @override
  String get savedBuildDeleteFailed => 'تعذر حذف التجميعة المحفوظة.';

  @override
  String productPriceCoverage(String count, String category) {
    return 'مقارنة أسعار من $count متاجر · $category';
  }

  @override
  String productAvailableDescription(String name, String brand, String count) {
    return '$name من $brand، متوفر لدى $count متاجر مصرية مع أسعار محدثة.';
  }

  @override
  String productDescriptionFallback(String name, String brand) {
    return '$name من $brand.';
  }

  @override
  String get productBadgeVerifiedPrice => 'سعر موثّق';

  @override
  String get productBadgeBestCoverage => 'تغطية واسعة للمتاجر';

  @override
  String get specYes => 'نعم';

  @override
  String get specNo => 'لا';

  @override
  String priceDropTitle(String product) {
    return 'انخفض سعر $product';
  }

  @override
  String priceDropNotificationBody(
    String current,
    String previous,
    String percent,
  ) {
    return 'السعر الآن $current بدلاً من $previous (انخفاض $percent٪).';
  }

  @override
  String priceTargetNotificationBody(String current) {
    return 'السعر الآن $current ووصل إلى هدفك.';
  }

  @override
  String priceUpdateNotificationBody(String current) {
    return 'السعر الآن $current.';
  }

  @override
  String get notCheckedYet => 'لم يتم التحقق بعد';

  @override
  String get checkedRecently => 'تم التحقق حديثاً';

  @override
  String get unknownProduct => 'منتج';

  @override
  String get unknownUser => 'مستخدم تجميعة';

  @override
  String get recommendationExplanation => 'لماذا نرشح هذا الاختيار؟';

  @override
  String get merchantOffer => 'عرض المتجر';

  @override
  String get builderExplanationFallback =>
      'بناءً على الاستخدام والميزانية وفحوصات التوافق.';
}

/// The translations for Arabic, as used in Egypt (`ar_EG`).
class AppLocalizationsArEg extends AppLocalizationsAr {
  AppLocalizationsArEg() : super('ar_EG');

  @override
  String get appTitle => 'تجميعة';

  @override
  String get language => 'اللغة';

  @override
  String get languageSubtitle => 'اختر لغة التطبيق';

  @override
  String get english => 'English';

  @override
  String get arabicEgypt => 'العربية (مصر)';

  @override
  String get languageSaveError => 'تعذر حفظ إعداد اللغة. حاول مرة أخرى.';

  @override
  String get cancel => 'إلغاء';

  @override
  String get save => 'حفظ';

  @override
  String get skip => 'تخطي';

  @override
  String get next => 'التالي';

  @override
  String get startNow => 'ابدأ الآن';

  @override
  String get quickAccess => 'وصول سريع';

  @override
  String get settings => 'الإعدادات';

  @override
  String get priceAlerts => 'تنبيهات الأسعار';

  @override
  String get favorites => 'المفضلة';

  @override
  String get comparisons => 'المقارنات';

  @override
  String get priceHistory => 'سجل الأسعار';

  @override
  String get accountDetails => 'بيانات الحساب';

  @override
  String get accountDetailsHint => 'الاسم، البريد، رقم الموبايل';

  @override
  String get notifications => 'الإشعارات';

  @override
  String get priceAndOfferNotifications => 'تنبيهات الأسعار والعروض';

  @override
  String get enabled => 'مفعّلة';

  @override
  String get reviewListings => 'مراجعة الإعلانات';

  @override
  String get reviewerTools => 'أدوات المراجعين والمشرفين';

  @override
  String get helpAndSupport => 'المساعدة والدعم';

  @override
  String get faqContact => 'أسئلة شائعة وتواصل معنا';

  @override
  String get aboutTagme3a => 'عن تجميعة';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountTitle => 'تحب تحذف حسابك؟';

  @override
  String get deleteAccountMessage =>
      'هيتم حذف حسابك وتجميعاتك المحفوظة وتنبيهاتك ومفضلاتك وبيانات ملفك الشخصي نهائيًا. مش هتقدر تتراجع عن الخطوة دي.';

  @override
  String get accountDeleted => 'تم حذف حسابك.';

  @override
  String get accountDeletionFailed => 'ما قدرناش نحذف حسابك. حاول تاني.';

  @override
  String get accountDeletionLocalCleanupFailed =>
      'تم حذف حسابك، لكن ما قدرناش نمسح بعض البيانات من الجهاز.';

  @override
  String get helpPrompt => 'إزاي نساعدك؟';

  @override
  String get helpDescription =>
      'مساعدة مبنية على بيانات المنتجات والأسعار المتاحة في تجميعة.';

  @override
  String get done => 'تمام';

  @override
  String get languageChanged => 'تم تغيير اللغة';

  @override
  String get home => 'الرئيسية';

  @override
  String get store => 'المتجر';

  @override
  String get myBuilds => 'تجميعاتي';

  @override
  String get myAccount => 'حسابي';

  @override
  String get buildYourPc => 'جمّع جهازك';

  @override
  String get startBuildingNow => 'ابدأ التجميعة الآن';

  @override
  String get search => 'البحث';

  @override
  String get alerts => 'التنبيهات';

  @override
  String get searchPartsPrompt => 'ابحث عن معالج، كارت شاشة، لابتوب أو متجر';

  @override
  String get goodMorning => 'صباح الخير';

  @override
  String get readyToBuild => 'جاهز تبني جهاز أحلامك بأفضل سعر؟';

  @override
  String get categoriesAndDevices => 'أقسام القطع والأجهزة';

  @override
  String get choosePartStartBuild => 'اختار القطعة وابدأ تجميعتك';

  @override
  String get viewAll => 'عرض الكل';

  @override
  String get todaysTopDeals => 'أفضل العروض الحصرية اليوم';

  @override
  String updatedPricesFromStores(String count) {
    return 'أسعار محدثة من $count متاجر موثوقة';
  }

  @override
  String get selectedLaptops => 'لابتوبات مختارة لك';

  @override
  String get errorLoadingPrices => 'تعذر الوصول للأسعار';

  @override
  String get checkConnectionRetry =>
      'تأكد من الاتصال وحاول تحميل الصفحة مرة أخرى.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get onboardingCompareTitle => 'قارن الأسعار في مكان واحد';

  @override
  String get onboardingCompareBody =>
      'اعثر على أفضل العروض من المتاجر المحلية الموثوقة.';

  @override
  String get onboardingCompatibilityTitle => 'ابنِ جهازاً بقطع متوافقة';

  @override
  String get onboardingCompatibilityBody => 'تحقق من توافق القطع قبل اختيارها.';

  @override
  String get onboardingBestPriceTitle => 'ما تفوّتش أفضل سعر';

  @override
  String get onboardingBestPriceBody => 'تابع الأسعار واعرف أول ما تنزل.';

  @override
  String onboardingStep(String current, String total) {
    return '$current من $total';
  }

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة السر';

  @override
  String get name => 'الاسم';

  @override
  String get forgotPassword => 'نسيت كلمة السر؟';

  @override
  String get continueAsGuest => 'متابعة كزائر';

  @override
  String get signIn => 'دخول';

  @override
  String get createAccount => 'حساب جديد';

  @override
  String get back => 'رجوع';

  @override
  String get welcomeTagme3a => 'أهلاً بيك في تجميعة';

  @override
  String get createYourAccount => 'اعمل حسابك في دقيقة';

  @override
  String get saveBuildsAlerts => 'سجّل دخولك عشان تحفظ تجميعاتك.';

  @override
  String get signUpSaveBuilds => 'خطوة واحدة وتقدر تحفظ تجميعاتك.';

  @override
  String get fullName => 'اسمك الكامل';

  @override
  String get passwordHint => '٦ حروف على الأقل';

  @override
  String get showPassword => 'إظهار كلمة السر';

  @override
  String get hidePassword => 'إخفاء كلمة السر';

  @override
  String get createAccountAction => 'إنشاء الحساب';

  @override
  String get signInAction => 'تسجيل الدخول';

  @override
  String get or => 'أو';

  @override
  String get termsNotice =>
      'بإنشاء حسابك، أنت موافق على شروط الاستخدام وسياسة الخصوصية.';

  @override
  String get enterEmailFirst => 'اكتب بريدك الإلكتروني الأول.';

  @override
  String get resetPassword => 'استعادة كلمة السر';

  @override
  String resetPasswordLink(String email) {
    return 'هنبعت لينك إعادة التعيين على $email';
  }

  @override
  String get sendLink => 'ابعت اللينك';

  @override
  String get enterName => 'اكتب اسمك.';

  @override
  String get enterEmail => 'اكتب البريد الإلكتروني.';

  @override
  String get invalidEmail => 'البريد الإلكتروني مش صحيح.';

  @override
  String get enterPassword => 'اكتب كلمة السر.';

  @override
  String get passwordTooShort => 'كلمة السر لازم تكون ٦ حروف على الأقل.';

  @override
  String get signInAgain => 'هتقدر تسجل دخولك تاني في أي وقت.';

  @override
  String get logoutConfirmation => 'تسجيل الخروج؟';

  @override
  String get catalogTitle => 'المتجر';

  @override
  String get catalogSubtitle => 'أسعار حية من أفضل متاجر مصر';

  @override
  String get catalogSearchHint => 'ابحث بالاسم أو البراند أو القسم...';

  @override
  String productsCount(String count) {
    return '$count منتجات';
  }

  @override
  String get clearFilters => 'مسح الفلاتر';

  @override
  String get catalogLoadError => 'تعذر تحميل المتجر';

  @override
  String get noProductsFound => 'ما لقيناش نتائج';

  @override
  String get tryDifferentSearch =>
      'جرّب اسمًا مختلفًا أو امسح الفلاتر وابدأ من كل المنتجات.';

  @override
  String get priceAlertsTitle => 'تنبيهات الأسعار';

  @override
  String get priceAlertsSubtitle => 'هنقولك أول ما السعر ينزل لهدفك';

  @override
  String get alertsLoadError => 'تعذر تحميل التنبيهات';

  @override
  String get noAlerts => 'مفيش تنبيهات لسه';

  @override
  String get alertsEmptyMessage =>
      'افتح أي منتج واضغط على جرس التنبيه، وإحنا هنرصد السعر ونبلغك أول ما ينزل.';

  @override
  String get browseProducts => 'تصفح المنتجات';

  @override
  String get yourAlerts => 'تنبيهاتك';

  @override
  String activeAlertsCount(String count) {
    return '$count مفعّل';
  }

  @override
  String alertsCount(String count) {
    return 'إجمالي $count';
  }

  @override
  String get noComparisonItems => 'ما فيش منتجات للمقارنة';

  @override
  String get comparisonTitle => 'المقارنة';

  @override
  String get selectProductsToCompare => 'اختَر منتجين أو أكثر للمقارنة';

  @override
  String get clearComparison => 'مسح المقارنة';

  @override
  String get savedBuildsTitle => 'تجميعاتي';

  @override
  String get savedBuildLoadError => 'تعذر تحميل التجميعات المحفوظة.';

  @override
  String get noSavedBuilds => 'لا توجد تجميعات محفوظة بعد.';

  @override
  String get savedLaptop => 'لابتوب محفوظ';

  @override
  String get desktopBuild => 'تجميعة مكتبية';

  @override
  String get delete => 'حذف';

  @override
  String deleteSavedBuildError(String error) {
    return 'تعذر حذف التجميعة: $error';
  }

  @override
  String get adminReviewTitle => 'مراجعة الإعلانات';

  @override
  String get refresh => 'تحديث';

  @override
  String get adminRestricted => 'هذه الصفحة مخصصة للمراجعين والمشرفين.';

  @override
  String reviewRequestError(String error) {
    return 'تعذر تنفيذ الطلب: $error';
  }

  @override
  String reviewLoadError(String error) {
    return 'تعذر تحميل قائمة المراجعة: $error';
  }

  @override
  String get noPendingListings => 'لا توجد إعلانات بانتظار المراجعة.';

  @override
  String unmatchedListingsCount(String count) {
    return 'غير المطابق: $count';
  }

  @override
  String pageNumber(String page) {
    return 'صفحة $page';
  }

  @override
  String get previous => 'السابق';

  @override
  String get approveSuggestion => 'اعتماد الاقتراح';

  @override
  String get findMatchingProduct => 'بحث عن منتج';

  @override
  String get rejectListing => 'رفض الإعلان';

  @override
  String get reject => 'رفض';

  @override
  String get builderTitle => 'جمّع جهازك';

  @override
  String get builderSubtitle => 'قطع متوافقة وأفضل سعر من متاجر موثوقة';

  @override
  String get choiceAssistant => 'مساعد الاختيار';

  @override
  String get autoOptimize => 'تحسين تلقائي';

  @override
  String get buildOptimized => 'تم تحسين التجميعة تلقائياً وملء القطع الناقصة';

  @override
  String get shareBuild => 'مشاركة';

  @override
  String get buildShareReady => 'تم إنشاء رابط لمشاركة تجميعتك';

  @override
  String get buildLoadError => 'تعذر تحميل التجميعة';

  @override
  String get newBuildPrompt => 'تجميعة جديدة؟';

  @override
  String get newBuildDescription =>
      'سنرجع التجميعة إلى الاقتراح الافتراضي المتوافق. أي قطع اخترتها بنفسك سيتم استبدالها.';

  @override
  String get startOver => 'ابدأ من جديد';

  @override
  String get clearPartsPrompt => 'مسح جميع القطع؟';

  @override
  String get clearPartsDescription =>
      'سيتم إزالة كل القطع من التجميعة وتصبح جميع الخانات فارغة. يمكنك بعد ذلك اختيار القطع يدوياً واحدة تلو الأخرى.';

  @override
  String get clearAll => 'مسح الكل';

  @override
  String get buildParts => 'قطع التجميعة';

  @override
  String get buildPartsHint => 'اضغط على أي قطعة لتغييرها أو ترقيتها';

  @override
  String get noCompatibleOptions => 'لا توجد خيارات';

  @override
  String get noAvailableParts => 'لم نجد قطعاً متاحة لهذا القسم حالياً.';

  @override
  String get recommended => 'موصى به';

  @override
  String get builderOptions => 'خيارات التجميعة';

  @override
  String get tryAgain => 'حاول مرة أخرى.';

  @override
  String get finderTitle => 'مساعد الاختيار';

  @override
  String get finderSubtitle => 'خطوتين ونجهّز لك أنسب ترشيحات';

  @override
  String get budgetAndDevice => 'الميزانية والجهاز';

  @override
  String get chooseDeviceTitle => 'اختار جهازك المناسب';

  @override
  String get chooseDeviceDescription =>
      'ابدأ بميزانيتك، بعدها اختار نوع الجهاز والاستخدام.';

  @override
  String get yourBudget => 'ميزانيتك';

  @override
  String get required => 'مطلوب';

  @override
  String get deviceType => 'نوع الجهاز';

  @override
  String get usage => 'الاستخدام';

  @override
  String get chooseLaptopOrDesktop => 'اختار لابتوب أو كمبيوتر مكتبي الأول.';

  @override
  String get chooseAtLeastOneUse => 'اختار استخدام واحد على الأقل.';

  @override
  String get requirementsTitle => 'متطلباتك';

  @override
  String get stepTwoOfTwo => 'الخطوة 2 من 2';

  @override
  String get preferences => 'التفضيلات';

  @override
  String get recommendationsTitle => 'ترشيحاتك';

  @override
  String get preparingRecommendations => 'بنجهّز لك أفضل الخيارات';

  @override
  String get editRequirements => 'تعديل المتطلبات';

  @override
  String get noRecommendations => 'مفيش ترشيحات مناسبة حالياً';

  @override
  String get noRecommendationsMessage =>
      'ملقيناش منتجات متاحة تطابق كل اختياراتك وميزانيتك. جرّب تغيّر فلتر أو تختار أولوية تانية.';

  @override
  String get finderPriorityDataUnavailable =>
      'ملقيناش لابتوبات تطابق كل اختياراتك. ممكن بيانات الوزن أو البطارية مش متوفرة للأولوية دي.';

  @override
  String get searchItemHint => 'ابحث عن قطعة أو لابتوب...';

  @override
  String noResultsForQuery(String query) {
    return 'ما لقيناش نتائج لـ \"$query\"';
  }

  @override
  String get searchNoResultsMessage =>
      'جرّب اسم موديل مختلف، أو ابحث باسم البراند أو القسم.';

  @override
  String get clearSearch => 'مسح البحث';

  @override
  String get searchResults => 'نتائج البحث';

  @override
  String buildCompletion(String done, String total) {
    return '$done من $total';
  }

  @override
  String get buildPriceDisclaimer =>
      'الأسعار والاستهلاك تقديرية وقد تتغير بين المتاجر. راجع المقبس والقدرة والمساحة والمنافذ قبل الشراء.';

  @override
  String chooseBuildSlot(String slot) {
    return 'اختر $slot';
  }

  @override
  String get compatiblePartsUpdated => 'قطع متوافقة مع تجميعتك · أسعار محدثة';

  @override
  String removeBuildSlot(String slot) {
    return 'إزالة $slot من التجميعة';
  }

  @override
  String get noBuildYet => 'لا توجد تجميعة حالياً';

  @override
  String get emptyBuildGuidance =>
      'اختر القطعة الأولى من الخانات بالأسفل، أو ابدأ بتجميعة متوافقة مقترحة.';

  @override
  String get startNewBuild => 'ابدأ تجميعة جديدة';

  @override
  String get currentBuild => 'تجميعتك الحالية';

  @override
  String completedSlots(String count) {
    return '$count مكتملة';
  }

  @override
  String get totalParts => 'إجمالي القطع';

  @override
  String get compatibility => 'التوافق';

  @override
  String get estimatedPower => 'الاستهلاك المتوقع';

  @override
  String get powerSupply => 'مزود الطاقة';

  @override
  String get reviewBuild => 'راجع التجميعة';

  @override
  String get completeMissingParts => 'أكمل القطع الناقصة';

  @override
  String get buildReady => 'تجميعتك مكتملة ومتوافقة. جاهز للشراء!';

  @override
  String get psuUpgraded => 'تمت ترقية مزود الطاقة وحل التنبيه';

  @override
  String get balancedBuild => 'تجميعة متوازنة — لا توجد تعارضات أو تنبيهات.';

  @override
  String addSlotPart(String slot) {
    return 'أضف $slot';
  }

  @override
  String get chooseCompatibleParts => 'اختر من القطع المتوافقة';

  @override
  String storesCount(String count) {
    return '$count متاجر';
  }

  @override
  String get powerAndUsage => 'الطاقة والاستهلاك';

  @override
  String get nearLimit => 'قريب من الحد';

  @override
  String get safe => 'آمن';

  @override
  String get estimatedConsumption => 'استهلاك تقديري';

  @override
  String get withoutPsu => 'بدون مزود';

  @override
  String powerSupplyWatts(String watts) {
    return 'مزود $watts';
  }

  @override
  String get addPsuForMargin => 'أضف مزود طاقة لحساب هامش الأمان.';

  @override
  String remainingPowerMargin(String remaining, String total) {
    return 'هامش الأمان المتاح ${remaining}W من أصل ${total}W.';
  }

  @override
  String get partsCompatibility => 'توافق القطع';

  @override
  String get recommendedReplacement => 'بديل متوافق مقترح';

  @override
  String get replacePart => 'استبدال القطعة المحددة';

  @override
  String get replacementApplied => 'تم استبدال القطعة ببديل متوافق.';

  @override
  String get allPartsCompatible =>
      'كل القطع المختارة تعمل مع بعضها بدون تعارضات.';

  @override
  String warningsNeedReview(String count) {
    return 'يوجد $count تنبيه يحتاج مراجعة قبل الشراء.';
  }

  @override
  String get browseParts => 'تصفح القطع';

  @override
  String get componentCpu => 'المعالج';

  @override
  String get componentMotherboard => 'اللوحة الأم';

  @override
  String get componentGpu => 'كارت الشاشة';

  @override
  String get componentRam => 'الرامات';

  @override
  String get componentPsu => 'مزود الطاقة';

  @override
  String get componentCase => 'الصندوق';

  @override
  String get componentCooler => 'التبريد';

  @override
  String get componentStorage => 'التخزين';

  @override
  String trackedProducts(String count) {
    return '$count منتجات مرصودة';
  }

  @override
  String savedItemsCount(String count) {
    return '$count قطع محفوظة';
  }

  @override
  String get favoritesUnavailable => 'المفضلة هتتوفر في النسخة الكاملة';

  @override
  String get favoritesEmptyTitle => 'لسه مفيش منتجات محفوظة';

  @override
  String get favoritesEmptyDescription =>
      'اضغط على القلب في أي منتج عشان تحفظه هنا.';

  @override
  String get favoritesLoadFailed => 'تعذر تحميل المفضلة. حاول مرة تانية.';

  @override
  String get favoritesSaveFailed =>
      'تعذر حفظ المنتج في المفضلة. حاول مرة تانية.';

  @override
  String get addToFavorites => 'أضف للمفضلة';

  @override
  String get removeFromFavorites => 'إزالة من المفضلة';

  @override
  String get startComparingProducts => 'ابدأ مقارنة منتجين';

  @override
  String selectedProductsCount(String count) {
    return '$count منتجات مختارة';
  }

  @override
  String get trackLast30Days => 'تتبع آخر 30 يوم';

  @override
  String get accountEditUnavailable => 'تعديل البيانات متاح في النسخة الكاملة';

  @override
  String get profileNameUpdated => 'تم تحديث اسمك.';

  @override
  String get profileNameRequired => 'اكتب اسمك للمتابعة.';

  @override
  String get appLegalese => 'تجميعة · سوق قطع ومقارنة أسعار في مصر';

  @override
  String get aboutDescription =>
      'تجميعة بتساعدك تقارن أسعار قطع الكمبيوتر واللابتوبات في مصر، وتخطط لتجميعة متوافقة، وتحفظ اختياراتك في مكان واحد.';

  @override
  String get aboutCompareFeature => 'قارن أحدث العروض من المتاجر المحلية';

  @override
  String get aboutBuildFeature => 'خطط لتجميعة كمبيوتر مع مراعاة توافق القطع';

  @override
  String get aboutLaptopFeature => 'اختار لابتوب مناسب لميزانيتك واحتياجاتك';

  @override
  String get aboutPriceDisclaimer =>
      'الأسعار والتوافر ممكن يتغيروا، فتأكد من أحدث التفاصيل لدى المتجر.';

  @override
  String get guestMode => 'وضع الزائر';

  @override
  String get googleAccount => 'حساب Google';

  @override
  String get emailAccount => 'حساب بالبريد';

  @override
  String get guest => 'زائر';

  @override
  String get signInToSaveWork => 'سجّل دخولك عشان تحفظ شغلك';

  @override
  String get myBuildsLabel => 'تجميعاتي';

  @override
  String get activeAlertsLabel => 'تنبيهات نشطة';

  @override
  String get savedFavoritesLabel => 'مفضلة';

  @override
  String get saveWorkTitle => 'احفظ شغلك على حسابك';

  @override
  String get saveWorkDescription =>
      'سجّل دخولك عشان تجميعاتك وتنبيهاتك تفضل معاك.';

  @override
  String get openBuild => 'فتح التجميعة';

  @override
  String get categoryCpu => 'المعالجات';

  @override
  String get all => 'الكل';

  @override
  String get categoryGpu => 'كروت الشاشة';

  @override
  String get categoryMotherboard => 'اللوحات الأم';

  @override
  String get categoryRam => 'الرامات';

  @override
  String get categoryStorage => 'التخزين';

  @override
  String get categoryPsu => 'مزودات الطاقة';

  @override
  String get categoryCooler => 'التبريد';

  @override
  String get categoryCase => 'الصناديق';

  @override
  String get categoryLaptop => 'اللابتوبات';

  @override
  String get categoryPrebuilt => 'أجهزة كمبيوتر جاهزة';

  @override
  String get finderLaptop => 'لابتوب';

  @override
  String get finderDesktop => 'كمبيوتر مكتبي';

  @override
  String get finderLaptopDescription => 'خفيف وسهل التنقل';

  @override
  String get finderDesktopDescription => 'أداء أعلى وإمكانية ترقية';

  @override
  String get usageGaming => 'الألعاب';

  @override
  String get usageProgramming => 'البرمجة';

  @override
  String get usageDesign => 'التصميم الجرافيكي';

  @override
  String get usageVideoEditing => 'المونتاج';

  @override
  String get usage3d => 'التصميم ثلاثي الأبعاد';

  @override
  String get usageOffice => 'الدراسة والمكتب';

  @override
  String get usageDaily => 'الاستخدام اليومي';

  @override
  String get usageAi => 'الذكاء الاصطناعي';

  @override
  String get priorityPerformance => 'أقصى أداء';

  @override
  String get priorityValue => 'أفضل قيمة مقابل السعر';

  @override
  String get priorityUpgradeability => 'قابلية الترقية';

  @override
  String get priorityPortability => 'سهولة التنقل';

  @override
  String get priorityBattery => 'عمر البطارية';

  @override
  String get priorityQuiet => 'تشغيل هادئ';

  @override
  String get priorityBalanced => 'أداء متوازن';

  @override
  String get marketBestValue => 'أفضل قيمة مقابل السعر';

  @override
  String get marketBestValueDescription => 'نفضّل السعر الإجمالي والقيمة.';

  @override
  String get laptopUseGaming => 'الألعاب';

  @override
  String get laptopUseEngineering => 'الهندسة';

  @override
  String get laptopUseEditing => 'المونتاج';

  @override
  String get laptopUse3d => 'التصميم 3D';

  @override
  String get laptopUseStudent => 'الدراسة';

  @override
  String get specSocket => 'المقبس';

  @override
  String get specSockets => 'المقابس المدعومة';

  @override
  String get specCores => 'الأنوية';

  @override
  String get specTdp => 'الاستهلاك';

  @override
  String get specGpuReferencePower => 'قدرة كارت الشاشة المرجعية';

  @override
  String get specMinimumPsu => 'الحد الأدنى الموصى به لمزود الطاقة';

  @override
  String get specCooling => 'قدرة التبريد';

  @override
  String get specMemory => 'الذاكرة';

  @override
  String get specVram => 'ذاكرة كارت الشاشة';

  @override
  String get specLength => 'الطول';

  @override
  String get specHeight => 'الارتفاع';

  @override
  String get specType => 'النوع';

  @override
  String get specCapacity => 'السعة';

  @override
  String get specSpeed => 'السرعة';

  @override
  String get specWattage => 'القدرة';

  @override
  String get specEfficiency => 'الكفاءة';

  @override
  String get specFormFactor => 'الحجم';

  @override
  String get specInterface => 'الواجهة';

  @override
  String get specCpu => 'المعالج';

  @override
  String get specGpu => 'كارت الشاشة';

  @override
  String get specRam => 'الرام';

  @override
  String get specStorage => 'التخزين';

  @override
  String get specScreen => 'الشاشة';

  @override
  String get specWeight => 'الوزن';

  @override
  String get specBattery => 'البطارية';

  @override
  String get specMaxGpu => 'أقصى طول لكارت الشاشة';

  @override
  String get specMaxCooler => 'أقصى ارتفاع للمبرد';

  @override
  String get budgetRange5to15 => '٥ – ١٥ ألف';

  @override
  String get budgetRange15to30 => '١٥ – ٣٠ ألف';

  @override
  String get budgetRange30to50 => '٣٠ – ٥٠ ألف';

  @override
  String get budgetRange50to75 => '٥٠ – ٧٥ ألف';

  @override
  String get budgetRange75to100 => '٧٥ – ١٠٠ ألف';

  @override
  String get budgetRange100to150 => '١٠٠ – ١٥٠ ألف';

  @override
  String get budgetOver150 => 'أكثر من ١٥٠ ألف';

  @override
  String get budgetEconomic => 'اقتصادي';

  @override
  String get budgetMedium => 'متوسط';

  @override
  String get budgetMidHigh => 'متوسط – عالي';

  @override
  String get budgetHigh => 'عالي';

  @override
  String get budgetPremium => 'بريميوم';

  @override
  String get chooseApplicableUses =>
      'هتستخدم الجهاز في إيه؟ اختار كل اللي ينطبق عليك.';

  @override
  String get productDetailsTitle => 'تفاصيل المنتج';

  @override
  String get removeFromComparison => 'إزالة من المقارنة';

  @override
  String get addToComparison => 'أضف للمقارنة';

  @override
  String copiedProductLink(String product) {
    return 'تم نسخ رابط $product';
  }

  @override
  String addedProductToFavorites(String product) {
    return 'تمت إضافة $product للمفضلة';
  }

  @override
  String removedProductFromFavorites(String product) {
    return 'تمت إزالة $product من المفضلة';
  }

  @override
  String get keySpecifications => 'أهم المواصفات';

  @override
  String get quickSummaryBeforeBuying => 'الملخص السريع قبل ما تشتري';

  @override
  String get availableOffers => 'العروض المتاحة';

  @override
  String trustedStorePriceSpread(String count, String spread) {
    return '$count متاجر موثوقة · فرق الأسعار حتى $spread';
  }

  @override
  String trustedStoresUpdated(String count) {
    return '$count متاجر موثوقة · الأسعار محدثة';
  }

  @override
  String bestPriceAmount(String price) {
    return 'أفضل سعر $price';
  }

  @override
  String get priceHistoryTitle => 'تاريخ السعر';

  @override
  String get last30DaysDaily => 'آخر 30 يوم · نتابع التغير يومياً';

  @override
  String get stable => 'مستقر';

  @override
  String below30DayAverage(String percent) {
    return 'أقل من متوسط 30 يوم بنسبة $percent%';
  }

  @override
  String get lowestPrice => 'أقل سعر';

  @override
  String get highestPrice => 'أعلى سعر';

  @override
  String get currentPrice => 'السعر الحالي';

  @override
  String get aboutProduct => 'عن المنتج';

  @override
  String get priceVerificationDisclaimer =>
      'كل سعر معروض له مصدر ووقت تحقق. الأسعار استرشادية وقابلة للتغير من المتجر.';

  @override
  String monthlyChange(String percent) {
    return '$percent% هذا الشهر';
  }

  @override
  String get bestAvailablePrice => 'أفضل سعر متاح';

  @override
  String bestPriceFromMerchant(String merchant) {
    return 'أفضل سعر من $merchant';
  }

  @override
  String lastUpdatedWarranty(String time) {
    return 'آخر تحديث $time · شامل الضمان';
  }

  @override
  String get inStock => 'متوفر';

  @override
  String get outOfStock => 'غير متوفر';

  @override
  String addingAlertFor(String product) {
    return 'جاري تسجيل تنبيه $product...';
  }

  @override
  String get addLaptopToCompare => 'أضف اللابتوب للمقارنة';

  @override
  String addToBuildPrice(String price) {
    return 'أضف إلى التجميعة · $price';
  }

  @override
  String get addToBuildFlowTitle => 'أضف لتجميعة';

  @override
  String addToBuildFlowSubtitle(String product) {
    return 'اختار مكان $product.';
  }

  @override
  String get addToBuildNewAction => 'ابدأ تجميعة جديدة';

  @override
  String addToBuildNewHint(String product, String slot) {
    return 'ابدأ من الأول مع $product في خانة $slot.';
  }

  @override
  String get addToBuildExistingHeader => 'تجميعات الكمبيوتر';

  @override
  String get addToBuildNoExisting =>
      'لسه مفيش تجميعات محفوظة. ابدأ تجميعة جديدة بالقطعة دي.';

  @override
  String addToBuildActionAdd(String slot) {
    return 'أضف لـ $slot';
  }

  @override
  String addToBuildActionReplace(String slot) {
    return 'بدّل $slot';
  }

  @override
  String addToBuildActionUpdate(String slot) {
    return 'حدّث $slot';
  }

  @override
  String get addToBuildActionOpen => 'افتح التجميعة';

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
    return 'تبدّل $component بـ $product في تجميعة \"$build\"؟';
  }

  @override
  String get addToBuildAlreadyPresent => 'القطعة دي موجودة فعلًا في التجميعة.';

  @override
  String addToBuildAlreadyInOtherBuild(String builds) {
    return 'المكوّن ده موجود بالفعل في $builds، والتجميعات دي مش هتظهر هنا.';
  }

  @override
  String get addToBuildNoEligibleBuilds =>
      'مفيش تجميعات محفوظة تانية ينفع تضيف لها المكوّن ده.';

  @override
  String get addToBuildUpdateFailed => 'مقدرناش نحدّث التجميعة. جرّب تاني.';

  @override
  String get addToBuildUnsupported =>
      'المنتج ده مش مكوّن كمبيوتر ينفع إضافته للتجميعة.';

  @override
  String get addToBuildUpdating => 'بنحدّث التجميعة…';

  @override
  String addToBuildUpdateDone(String product) {
    return 'اتحدّثت التجميعة واتضاف $product';
  }

  @override
  String addToBuildNewDone(String product) {
    return 'بدأنا تجميعة جديدة بـ $product';
  }

  @override
  String productAddedToBuild(String product) {
    return 'تمت إضافة $product إلى تجميعتك';
  }

  @override
  String merchantLinkUnavailable(String merchant) {
    return 'رابط $merchant غير متاح حالياً.';
  }

  @override
  String couldNotOpenMerchant(String merchant) {
    return 'تعذر فتح متجر $merchant.';
  }

  @override
  String rejectListingPrompt(String title) {
    return 'هل تريد استبعاد \"$title\" من المطابقة؟';
  }

  @override
  String get productSearchTitle => 'اختيار المنتج المطابق';

  @override
  String get productNameOrModel => 'اسم المنتج أو الموديل';

  @override
  String productSearchError(String error) {
    return 'تعذر البحث: $error';
  }

  @override
  String get noResults => 'لا توجد نتائج.';

  @override
  String get listingMatchedSuccess => 'تم ربط المنتج وإعادة احتساب عروضه.';

  @override
  String get listingRejectedSuccess => 'تم استبعاد الإعلان.';

  @override
  String get noProductsToCompare => 'ما فيش منتجات للمقارنة';

  @override
  String get comparison => 'المقارنة';

  @override
  String get bestPrice => 'الأفضل سعراً';

  @override
  String get noAlertsYet => 'مفيش تنبيهات لسه';

  @override
  String get managePriceAlerts => 'هنقولك أول ما السعر ينزل لهدفك';

  @override
  String get optional => 'اختياري';

  @override
  String get requirementsHeroTitle => 'قولنا احتياجاتك';

  @override
  String get requirementsHeroDescription =>
      'اختار الأولوية والتفضيلات، وإحنا نرشّح الأنسب لميزانيتك من المتاجر المصرية.';

  @override
  String get priorityHeading => 'أهم أولوية';

  @override
  String get chooseOne => 'اختر واحدة';

  @override
  String get desktopBuildExplanation =>
      'التجميعة المكتبية بتتكوّن من قطع منفصلة، فبنختار كل قطعة على حدة حسب الميزانية.';

  @override
  String get finderExactStorageHint =>
      'سعة التخزين لازم تطابق اختيارك بالضبط؛ مش هنستبدلها بوحدة أكبر.';

  @override
  String get marketPreferencesDescription =>
      'اختار لو تفضّل السعر الإجمالي والقيمة.';

  @override
  String get noPreference => 'بدون تفضيل';

  @override
  String get brandPreference => 'العلامة التجارية';

  @override
  String get marketPreferences => 'تفضيلات السوق المصري';

  @override
  String get smartBuildAssistant => 'مساعد التجميع الذكي';

  @override
  String get buildWithinBudget => 'جمّع جهازك\nبميزانيتك';

  @override
  String get buildHeroDescription =>
      'حدد ميزانيتك واستخدامك، وإحنا نختار القطع المتوافقة بأفضل سعر في مصر.';

  @override
  String get laptopsForGamingBudget => 'بميزانية 65,000 ج.م واهتمامك بالألعاب';

  @override
  String get allLaptops => 'كل اللابتوبات';

  @override
  String get livePriceDisclaimer =>
      'كل سعر له مصدر ووقت تحديث موثق. لا نعرض سعرًا قديمًا كسعر حي.';

  @override
  String get activeStores => 'متاجر نشطة';

  @override
  String get trackedOffer => 'عرض متابع';

  @override
  String get lastUpdate => 'آخر تحديث';

  @override
  String get smartRecommendation => 'ترشيح ذكي';

  @override
  String availableInStores(String count) {
    return 'متوفر في $count متاجر';
  }

  @override
  String get sortResults => 'ترتيب النتائج';

  @override
  String get sort => 'ترتيب';

  @override
  String get sortRecommended => 'الأنسب لك';

  @override
  String get sortPriceLow => 'الأقل سعراً';

  @override
  String get sortPriceHigh => 'الأعلى سعراً';

  @override
  String get sortDiscount => 'أكبر خصم';

  @override
  String get popularSearchesThisWeek => 'الأكثر بحثاً هذا الأسبوع';

  @override
  String get browseByCategory => 'تصفح حسب القسم';

  @override
  String get trendingNow => 'الأكثر رواجاً الآن';

  @override
  String offersCount(String count) {
    return '$count عروض';
  }

  @override
  String get brandName => 'تجميعة';

  @override
  String get brandTagline => 'ابنِ أذكى. اشتري أوفر.';

  @override
  String get alertsNotificationsInfo => 'كل التنبيهات بتوصلك على الإشعارات.';

  @override
  String get priceMonitoringDescription =>
      'بنتابع الأسعار وفق جدول محدد وننبهك لما توصل للسعر المستهدف.';

  @override
  String get priceMonitoringTitle => 'متابعة الأسعار والتنبيهات';

  @override
  String get allAlertsEnabledBadge => 'الكل مفعّل';

  @override
  String get someAlertsEnabledBadge => 'مفعّل جزئياً';

  @override
  String get activeAlert => 'تنبيه نشط';

  @override
  String get trackedProduct => 'منتج مرصود';

  @override
  String get allAlertsWorkingMessage =>
      'كل التنبيهات شغالة. هنبلغك فور نزول السعر.';

  @override
  String get someAlertsStoppedMessage =>
      'في تنبيهات متوقفة. شغّلها عشان متفوّتش العرض.';

  @override
  String get allAlertsEnabledNotice => 'تم تفعيل كل التنبيهات';

  @override
  String get allAlertsPausedNotice => 'تم إيقاف كل التنبيهات مؤقتاً';

  @override
  String get disableAllAlerts => 'إيقاف الكل';

  @override
  String get enableAllAlerts => 'تفعيل الكل';

  @override
  String get alertAtAnyPriceDrop => 'تنبيه عند أي انخفاض';

  @override
  String targetPriceAmount(String amount) {
    return 'هدفك: $amount';
  }

  @override
  String get targetReached => 'السعر وصل لهدفك 🎉';

  @override
  String amountRemainingToTarget(String amount) {
    return 'فاضل $amount للهدف';
  }

  @override
  String discountPercent(String percent) {
    return 'انخفض $percent%';
  }

  @override
  String get viewProduct => 'عرض المنتج';

  @override
  String get productDetailsUnavailable => 'تفاصيل المنتج غير متاحة حالياً';

  @override
  String get laptopsPageTitle => 'اللابتوب المناسب ليك';

  @override
  String get laptopsPageSubtitle => 'ترشيحات ذكية حسب استخدامك وميزانيتك';

  @override
  String get bestLaptopPicks => 'أفضل اختيارات ليك';

  @override
  String get rankedByMatch => 'مرتبة حسب التطابق';

  @override
  String get noLaptopMatch => 'مافيش لابتوب مطابق';

  @override
  String get adjustLaptopFilters =>
      'جرّب تزود الميزانية أو تختار استخدام مختلف أو تضمّن موديلات الاستيراد.';

  @override
  String get resetLaptopFilters => 'إعادة ضبط الفلاتر';

  @override
  String get laptopRecommendationDisclaimer =>
      'الترشيحات مبنية على الأداء لاستخدامك والتوفر المحلي والقيمة مقابل السعر. الأسعار استرشادية.';

  @override
  String get laptopUseQuestion => 'هتستخدمه في إيه؟';

  @override
  String get laptopUsePrompt => 'هنرتب لك أفضل الموديلات المناسبة';

  @override
  String get yourBudgetLabel => 'ميزانيتك';

  @override
  String get localStockOnly => 'المتوفر محلياً فقط';

  @override
  String get noImportWait => 'بدون انتظار الاستيراد';

  @override
  String get laptopLoadError => 'تعذر تحميل ترشيحات اللابتوبات.';

  @override
  String matchPercent(String percent) {
    return 'درجة الملاءمة $percent/100';
  }

  @override
  String finderSpecCoverage(String percent) {
    return 'المواصفات المحتسبة $percent%';
  }

  @override
  String get finderBuildStatus => 'حالة التجميعة';

  @override
  String get finderBuildComplete => 'مكتملة';

  @override
  String get finderBuildIncomplete => 'مش مكتملة';

  @override
  String get imported => 'استيراد';

  @override
  String get laptopDetailsTitle => 'اللابتوب المناسب';

  @override
  String get laptopDetailsSubtitle => 'مقارنة وتفاصيل قبل الشراء';

  @override
  String get share => 'مشاركة';

  @override
  String suitableForUse(String useCase) {
    return 'مناسب لاستخدام $useCase';
  }

  @override
  String get laptopScoringExplanation =>
      'درجة إرشادية مبنية على المواصفات المتاحة وليست احتمالاً لمدى الملاءمة. نقص المواصفات يقلل الثقة.';

  @override
  String get whyThisLaptop => 'ليه الاختيار ده؟';

  @override
  String get useCasePerformance => 'أداء الاستخدامات';

  @override
  String get laptopMatchDisclaimer =>
      'نسبة التطابق مبنية على المواصفات والاستخدام، وليست ضماناً نهائياً. راجع المتجر قبل الشراء.';

  @override
  String addedLaptopToFavorites(String laptop) {
    return 'تمت إضافة $laptop للمفضلة';
  }

  @override
  String get bestChoice => 'الاختيار الأول';

  @override
  String get seeDetailsAndCompare => 'شوف التفاصيل والمقارنة';

  @override
  String updatedMinutesAgo(String count) {
    return 'آخر تحديث منذ $count دقيقة';
  }

  @override
  String get bestOffer => 'أفضل عرض';

  @override
  String lastChecked(String time) {
    return 'آخر تحقق: $time';
  }

  @override
  String unavailableLastChecked(String time) {
    return 'غير متوفر حالياً · آخر تحقق: $time';
  }

  @override
  String get finderDesktopPicks => 'تجميعات مقترحة';

  @override
  String get finderLaptopPicks => 'أفضل اختيارات اللابتوب';

  @override
  String get requestSummary => 'ملخص طلبك';

  @override
  String marketPreferencesCount(String count) {
    return '$count تفضيل سوق';
  }

  @override
  String get finderLiveSource =>
      'الترشيحات مباشرة من خادم تجميعة وبأسعار المتاجر.';

  @override
  String get finderFallbackSource =>
      'تعذر الوصول للخادم — دي ترشيحات محلية تقريبية.';

  @override
  String get finderLoadError => 'تعذر جلب الترشيحات. حاول مرة أخرى.';

  @override
  String get finderPreparingRecommendations => 'بنجهّز الترشيحات…';

  @override
  String get firstChoice => 'الاختيار الأول';

  @override
  String aboveBudgetBy(String amount) {
    return 'أعلى من الميزانية بـ $amount';
  }

  @override
  String get viewDetails => 'اعرف التفاصيل';

  @override
  String get copyBestOfferLink => 'انسخ رابط أفضل عرض';

  @override
  String get saveToFavorites => 'اعجبني واحفظ';

  @override
  String get saveNewBuild => 'تجميعة جديدة';

  @override
  String get saveBuildTitle => 'احفظ التجميعة';

  @override
  String get buildName => 'اسم التجميعة';

  @override
  String get buildNameExample => 'مثال: تجميعة الألعاب';

  @override
  String get saveLaptopTitle => 'احفظ اللابتوب';

  @override
  String get addLaptopToMyBuilds => 'أضف لتجميعاتي';

  @override
  String get laptopChoiceName => 'اسم الاختيار';

  @override
  String get laptopNameExample => 'مثال: لابتوب المونتاج';

  @override
  String get saveUnavailableNoProductIds =>
      'الحفظ غير متاح لأن النتيجة لا تحتوي على معرفات منتجات صريحة.';

  @override
  String savedToMyBuilds(String name) {
    return 'تم حفظ \"$name\" في تجميعاتي';
  }

  @override
  String saveBuildError(String error) {
    return 'تعذر حفظ التجميعة: $error';
  }

  @override
  String saveLaptopError(String error) {
    return 'تعذر حفظ اللابتوب: $error';
  }

  @override
  String get saveBuildFailed => 'تعذر حفظ التجميعة. حاول مرة أخرى.';

  @override
  String get saveLaptopFailed => 'تعذر حفظ اللابتوب. حاول مرة أخرى.';

  @override
  String get cancelAction => 'إلغاء';

  @override
  String get saveAction => 'احفظ';

  @override
  String get bestValue => 'أفضل قيمة';

  @override
  String get higherPerformance => 'أداء أعلى';

  @override
  String get compatible => 'متوافقة';

  @override
  String get needsReview => 'تحتاج مراجعة';

  @override
  String partsCount(String count) {
    return '$count قطع';
  }

  @override
  String closestBuildOverBudget(String amount) {
    return 'أقرب تجميعة أعلى من ميزانيتك بـ $amount';
  }

  @override
  String get powerConsumption => 'الاستهلاك';

  @override
  String get recommendedPsu => 'المزود المقترح';

  @override
  String get copyOfferLinkSuccess => 'تم نسخ رابط العرض.';

  @override
  String get openBuildInBuilder => 'افتح التجميعة في المُجمّع';

  @override
  String get finderPriceDisclaimer =>
      'الأسعار استرشادية وبتتغير حسب المتجر والتوفر. أكّد السعر النهائي قبل الشراء.';

  @override
  String get newSearch => 'بحث جديد';

  @override
  String get bestAvailableOffer => 'أفضل سعر متاح';

  @override
  String get unknownCategory => 'غير محدد';

  @override
  String get currencyEgp => 'ج.م';

  @override
  String get showRecommendations => 'اعرض الترشيحات';

  @override
  String get accountTitle => 'حسابي';

  @override
  String minutesAgo(String count) {
    return 'منذ $count دقيقة';
  }

  @override
  String compareSelectedCount(String count, String total) {
    return '$count من $total منتجات';
  }

  @override
  String compareInstructions(String count) {
    return 'الأسعار والمواصفات محدثة من الكتالوج. أضف حتى $count منتجات وشوف الفروق قبل الشراء.';
  }

  @override
  String get compareEmptyMessage =>
      'افتح تفاصيل أي منتج أو لابتوب واضغط \"أضف للمقارنة\"، وتقدر تقارن لحد 4 منتجات جنب بعض.';

  @override
  String get specsSideBySide => 'المواصفات جنب بعض';

  @override
  String get product => 'المنتج';

  @override
  String get unavailable => 'غير متوفر';

  @override
  String maxCompareItems(String count) {
    return 'المقارنة وصلت للحد الأقصى ($count منتجات).';
  }

  @override
  String removedFromComparison(String product) {
    return 'تمت إزالة $product من المقارنة';
  }

  @override
  String addedToComparison(String product) {
    return 'تمت إضافة $product للمقارنة';
  }

  @override
  String get notificationsEnabled => 'تم تفعيل الإشعارات على الجهاز ده.';

  @override
  String get notificationsPermissionDenied =>
      'فعّل الإشعارات من إعدادات جهازك عشان توصلك تنبيهات الأسعار.';

  @override
  String get notificationsSetupFailed =>
      'ماقدرناش نفعّل الإشعارات دلوقتي. حاول تاني.';

  @override
  String get authUnavailable =>
      'تسجيل الدخول مش متاح على الجهاز ده. ممكن تكمل كضيف أو تحاول تاني بعدين.';

  @override
  String get finderIssueRamCapacityFallback =>
      'سعة الرام المطلوبة غير متوفرة؛ هنستخدم أقرب سعة متاحة.';

  @override
  String get finderIssueGpuPowerReference =>
      'استخدمنا استهلاك طاقة مرجعي لكارت الشاشة لعدم توفر بيانات دقيقة؛ وقد تختلف الطاقة الفعلية حسب الموديل.';

  @override
  String get finderIssuePsuConnectors =>
      'مزود الطاقة لا يحتوي على موصلات الطاقة التي تحتاجها بطاقة الرسوميات.';

  @override
  String get viewCompatibilityDetails => 'عرض تفاصيل التوافق';

  @override
  String finderBudgetLowerOption(String amount) {
    return 'يتوفر خيار مناسب بسعر $amount إذا أردت إنفاق مبلغ أقل.';
  }

  @override
  String finderBudgetUpperOption(String amount) {
    return 'يتوفر خيار مناسب بسعر $amount إذا رفعت ميزانيتك.';
  }

  @override
  String finderBudgetMinimum(String amount) {
    return 'ارفع ميزانيتك: أقل ميزانية لخيار مناسب هي $amount.';
  }

  @override
  String get recommendationExplanation => 'ليه بنرشح الاختيار ده؟';

  @override
  String get merchantOffer => 'عرض المتجر';

  @override
  String get builderExplanationFallback =>
      'حسب الاستخدام والميزانية وفحوصات التوافق.';
}
