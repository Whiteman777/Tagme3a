import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/l10n/app_localizations_ar.dart';
import 'package:tagme3a/l10n/app_localizations_en.dart';
import 'package:tagme3a/l10n/app_localizations_extensions.dart';

void main() {
  final english = AppLocalizationsEn();
  final arabic = AppLocalizationsAr();

  test('localized alert messages use the active language', () {
    expect(english.localizedAlertsMessage('alertsUpdated'), 'Alert updated.');
    expect(arabic.localizedAlertsMessage('alertsUpdated'), 'تم تحديث التنبيه.');
    expect(
      english.localizedAlertsMessage('alertSavedNotificationPermission'),
      contains('Allow notifications'),
    );
    expect(
      arabic.localizedAlertsMessage('alertSavedNotificationPermission'),
      contains('فعّل صلاحية الإشعارات'),
    );
  });

  test('local and API Finder recommendation reasons are localized', () {
    const localReason = 'gamingPerformance|RTX 4070';
    const apiReason =
        'RTX 4070 graphics carries the heaviest weight for gaming workloads.';

    expect(
      english.localizedLaptopReason(localReason),
      'Strong gaming performance with RTX 4070',
    );
    expect(
      arabic.localizedLaptopReason(localReason),
      'أداء قوي للألعاب مع RTX 4070',
    );
    expect(
      english.localizedLaptopReason(apiReason),
      'RTX 4070 graphics is a key factor for Gaming workloads.',
    );
    expect(
      arabic.localizedLaptopReason(apiReason),
      'بطاقة RTX 4070 عامل أساسي لأحمال الألعاب.',
    );
    const overBudgetReason =
        'A close alternative exceeds your requested budget by EGP 800.';
    expect(
      english.localizedLaptopReason(overBudgetReason),
      english.finderApiOverBudgetReason('800'),
    );
    expect(
      arabic.localizedLaptopReason(overBudgetReason),
      arabic.finderApiOverBudgetReason('800'),
    );
  });

  test('recommendation fit scores are labeled as heuristic scores', () {
    expect(english.matchPercent('88'), 'Fit score 88/100');
    expect(english.finderSpecCoverage('82'), 'Scored specs 82%');
    expect(arabic.finderSpecCoverage('82'), 'المواصفات المحتسبة 82%');
    expect(
      english.laptopScoringExplanation,
      contains('not a probability of suitability'),
    );
    expect(arabic.laptopScoringExplanation, contains('ليست احتمالاً'));
  });

  test('Finder warnings and build issues use localized app copy', () {
    expect(
      english.localizedFinderWarning('overBudget|1,500'),
      '1,500 EGP over your budget',
    );
    expect(
      arabic.localizedFinderWarning('overBudget|1,500'),
      'يتجاوز ميزانيتك بمبلغ 1,500 ج.م',
    );
    expect(
      english.localizedBuildIssue('psu-headroom'),
      'Review the power supply recommendation for this build.',
    );
    expect(
      arabic.localizedBuildIssue('psu-headroom'),
      'راجع توصية مزود الطاقة لهذه التجميعة.',
    );
    expect(
      english.localizedBuildIssue('MISSING_COMPONENT|gpu'),
      'Required to complete the build: Graphics cards.',
    );
    expect(
      arabic.localizedBuildIssue('MISSING_COMPONENT|gpu'),
      'مطلوب لإكمال التجميعة: كروت الشاشة.',
    );
    expect(
      arabic.localizedBuildIssue('CPU_SOCKET_MISMATCH'),
      'مقبس المعالج غير متوافق مع مقبس اللوحة الأم.',
    );
    expect(
      english.localizedBuildIssue('PSU_CONNECTOR_MISMATCH'),
      "The power supply does not provide the graphics card's required power connectors.",
    );
    expect(
      arabic.localizedBuildIssue('PSU_CONNECTOR_MISMATCH'),
      'مزود الطاقة لا يحتوي على موصلات الطاقة التي تحتاجها بطاقة الرسوميات.',
    );
    expect(
      english.localizedBuildIssue('NO_ELIGIBLE_OFFER'),
      'No eligible merchant offer is available for this component.',
    );
    expect(
      arabic.localizedBuildIssue('FUTURE_COMPATIBILITY_CODE'),
      'راجع تفاصيل توافق التجميعة هذه قبل الشراء.',
    );
  });

  test('catalog fallbacks and relative timestamps follow the selected locale', () {
    expect(
      english.localizedProductTagline('priceCoverage|gpu|3'),
      'Price comparison from 3 stores · Graphics cards',
    );
    expect(
      arabic.localizedProductTagline('priceCoverage|gpu|3'),
      'مقارنة أسعار من 3 متاجر · كروت الشاشة',
    );
    expect(
      english.localizedProductDescription('productDescription|GPU|NVIDIA|2'),
      'GPU by NVIDIA is available from 2 Egyptian stores with updated prices.',
    );
    expect(
      arabic.localizedProductDescription('productDescription|GPU|NVIDIA|2'),
      'GPU من NVIDIA، متوفر لدى 2 متاجر مصرية مع أسعار محدثة.',
    );
    expect(english.localizedRelativeTime('منذ 12 دقيقة'), '12 minutes ago');
    expect(arabic.localizedRelativeTime('منذ 12 دقيقة'), 'منذ 12 دقيقة');
    expect(english.localizedSpecValue('specYes'), 'Yes');
    expect(arabic.localizedSpecValue('specYes'), 'نعم');
  });
}
