import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/network/backend_auth_client.dart';
import '../../../../core/notifications/fcm_token_service.dart';
import '../../../../core/presentation/widgets/app_buttons.dart';
import '../../../../core/presentation/widgets/app_snack.dart';
import '../../../../core/presentation/widgets/brand_wordmark.dart';
import '../../../../core/presentation/widgets/tag_pill.dart';
import '../../../../core/storage/app_preferences.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency.dart';
import '../../../alerts/presentation/bloc/alerts_bloc.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../compare/presentation/bloc/compare_bloc.dart';
import '../../../navigation/presentation/cubit/navigation_cubit.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final alertsState = context.watch<AlertsBloc>().state;
    final compareState = context.watch<CompareBloc>().state;
    final user = context.watch<AuthBloc>().state.user;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 26),
          children: [
            _ProfileHeader(alertsCount: alertsState.enabledCount, user: user),
            if (user == null) ...[
              const SizedBox(height: 12),
              _GuestSignInCard(
                onSignIn: () => Navigator.of(context).push(AppRoutes.auth()),
              ),
            ],
            const SizedBox(height: 16),
            _SavedBuildCard(
              onOpen: () => context.read<NavigationCubit>().select(
                NavigationCubit.buildsTab,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'وصول سريع',
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.85,
              children: [
                _QuickCard(
                  icon: Icons.notifications_active_outlined,
                  title: 'تنبيهات الأسعار',
                  subtitle: '${alertsState.alerts.length} منتجات مرصودة',
                  color: AppColors.primary,
                  background: AppColors.softBlue,
                  onTap: () => Navigator.of(context).push(AppRoutes.alerts()),
                ),
                _QuickCard(
                  icon: Icons.favorite_border_rounded,
                  title: 'المفضلة',
                  subtitle: '7 قطع محفوظة',
                  color: AppColors.danger,
                  background: AppColors.dangerSoft,
                  onTap: () => AppSnack.show(
                    context,
                    'المفضلة هتتوفر في النسخة الكاملة',
                    icon: Icons.favorite_rounded,
                  ),
                ),
                _QuickCard(
                  icon: Icons.compare_arrows_rounded,
                  title: 'المقارنات',
                  subtitle: compareState.isEmpty
                      ? 'ابدأ مقارنة منتجين'
                      : '${compareState.items.length} منتجات مختارة',
                  color: AppColors.success,
                  background: AppColors.successSoft,
                  onTap: () => Navigator.of(context).push(AppRoutes.compare()),
                ),
                _QuickCard(
                  icon: Icons.show_chart_rounded,
                  title: 'سجل الأسعار',
                  subtitle: 'تتبع آخر 30 يوم',
                  color: AppColors.warning,
                  background: AppColors.warningSoft,
                  onTap: () => AppSnack.show(
                    context,
                    'سجل الأسعار متاح من صفحة أي منتج',
                    icon: Icons.show_chart_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'الإعدادات',
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  _MenuTile(
                    icon: Icons.person_outline_rounded,
                    title: 'بيانات الحساب',
                    subtitle: user?.email ?? 'الاسم، البريد، رقم الموبايل',
                    onTap: () {
                      if (user == null) {
                        Navigator.of(context).push(AppRoutes.auth());
                        return;
                      }
                      AppSnack.show(
                        context,
                        'تعديل البيانات متاح في النسخة الكاملة',
                        icon: Icons.person_rounded,
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 52, endIndent: 14),
                  _MenuTile(
                    icon: Icons.language_rounded,
                    title: 'اللغة',
                    subtitle: 'العربية (مصر)',
                    onTap: () => AppSnack.show(
                      context,
                      'الواجهة عربية بالكامل — RTL',
                      icon: Icons.language_rounded,
                    ),
                  ),
                  const Divider(height: 1, indent: 52, endIndent: 14),
                  _MenuTile(
                    icon: Icons.notifications_none_rounded,
                    title: 'الإشعارات',
                    subtitle: 'تنبيهات الأسعار والعروض',
                    trailing: TagPill(
                      label: 'مفعّلة',
                      background: AppColors.successSoft,
                      foreground: AppColors.success,
                      fontSize: 8.5,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                    ),
                    onTap: () => Navigator.of(context).push(AppRoutes.alerts()),
                  ),
                  const Divider(height: 1, indent: 52, endIndent: 14),
                  _MenuTile(
                    icon: Icons.help_outline_rounded,
                    title: 'المساعدة والدعم',
                    subtitle: 'أسئلة شائعة وتواصل معنا',
                    onTap: () => showModalBottomSheet<void>(
                      context: context,
                      backgroundColor: Colors.transparent,
                      builder: (sheetContext) => Container(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                        decoration: const BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(26),
                          ),
                        ),
                        child: SafeArea(
                          top: false,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 40,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: AppColors.lineStrong,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              const SizedBox(height: 18),
                              const Icon(
                                Icons.support_agent_rounded,
                                size: 42,
                                color: AppColors.primary,
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'إزاي نساعدك؟',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'إشعارات الأسعار والمساعدة المبنية على بيانات '
                                'المنتجات والأسعار المتاحة في تجميعة.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 11,
                                  height: 1.7,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.muted,
                                ),
                              ),
                              const SizedBox(height: 16),
                              LimeButton(
                                label: 'تمام',
                                icon: null,
                                expand: true,
                                onPressed: () =>
                                    Navigator.of(sheetContext).pop(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Divider(height: 1, indent: 52, endIndent: 14),
                  _MenuTile(
                    icon: Icons.info_outline_rounded,
                    title: 'عن تجميعة',
                    subtitle: 'إصدار MVP 1.0.0',
                    onTap: () => showAboutDialog(
                      context: context,
                      applicationName: 'تجميعة',
                      applicationVersion: '1.0.0',
                      applicationLegalese:
                          'تجميعة · سوق قطع ومقارنة أسعار في مصر',
                    ),
                  ),
                ],
              ),
            ),
            if (user != null) ...[
              const SizedBox(height: 18),
              const _BackendDebugCard(),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                key: const Key('account-sign-out'),
                onPressed: () => _confirmSignOut(context),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('تسجيل الخروج'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: BorderSide(
                    color: AppColors.danger.withValues(alpha: 0.25),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            const Center(
              child: BrandWordmark(
                size: 17,
                tagline: false,
                color: AppColors.muted,
                alignment: CrossAxisAlignment.center,
              ),
            ),
            const SizedBox(height: 5),
            const Center(
              child: Text(
                'تطبيق MVP · بيانات ومتاجر مباشرة عند التوفر',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'تسجيل الخروج؟',
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        content: const Text(
          'هتقدر تسجل دخولك تاني في أي وقت.',
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 12.5,
            height: 1.7,
            fontWeight: FontWeight.w500,
            color: AppColors.muted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<AuthBloc>().add(const AuthSignOutRequested());
    }
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.alertsCount, required this.user});

  final int alertsCount;
  final AppUser? user;

  @override
  Widget build(BuildContext context) {
    final photoUrl = user?.photoUrl;
    final providerLabel = user == null
        ? 'وضع الزائر'
        : user!.isGoogle
        ? 'حساب Google'
        : 'حساب بالبريد';
    final providerIcon = user == null
        ? Icons.person_outline_rounded
        : user!.isGoogle
        ? Icons.public_rounded
        : Icons.verified_rounded;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.26),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'حسابي',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              CircleIconButton(
                icon: Icons.settings_outlined,
                size: 38,
                iconSize: 18,
                background: Colors.white.withValues(alpha: 0.14),
                foreground: Colors.white,
                border: false,
                tooltip: 'الإعدادات',
                onTap: () => AppSnack.show(
                  context,
                  'الإعدادات متاحة في النسخة الكاملة',
                  icon: Icons.settings_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 66,
                    height: 66,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.4),
                        width: 2,
                      ),
                    ),
                    child: photoUrl == null
                        ? const Icon(
                            Icons.person_rounded,
                            size: 34,
                            color: Colors.white,
                          )
                        : Image.network(
                            photoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.person_rounded,
                                size: 34,
                                color: Colors.white,
                              );
                            },
                          ),
                  ),
                  if (user != null)
                    PositionedDirectional(
                      bottom: -1,
                      end: -1,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 12,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.name ?? 'زائر',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user?.email ?? 'سجّل دخولك عشان تحفظ شغلك',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                    ),
                    const SizedBox(height: 5),
                    TagPill(
                      label: providerLabel,
                      icon: providerIcon,
                      background: Colors.white.withValues(alpha: 0.14),
                      foreground: AppColors.accent,
                      fontSize: 8,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _HeaderStat(value: '2', label: 'تجميعاتي'),
              _HeaderDivider(),
              _HeaderStat(value: '$alertsCount', label: 'تنبيهات نشطة'),
              _HeaderDivider(),
              const _HeaderStat(value: '7', label: 'مفضلة'),
            ],
          ),
        ],
      ),
    );
  }
}

class _GuestSignInCard extends StatelessWidget {
  const _GuestSignInCard({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.login_rounded,
                  size: 19,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'احفظ شغلك على حسابك',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'سجّل دخولك عشان تجميعاتك وتنبيهاتك تفضل معاك.',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 9,
                        height: 1.6,
                        fontWeight: FontWeight.w500,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SoftButton(
            label: 'تسجيل الدخول',
            icon: Icons.login_rounded,
            onPressed: onSignIn,
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 8.5,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderDivider extends StatelessWidget {
  const _HeaderDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 26,
      color: Colors.white.withValues(alpha: 0.14),
    );
  }
}

class _SavedBuildCard extends StatelessWidget {
  const _SavedBuildCard({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.memory_rounded,
                  size: 19,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تجميعة الجيمنج المحفوظة',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: 1),
                    Text(
                      'آخر تعديل أمس · 6 من 8 قطع',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                formatEgp(88000),
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  children: [
                    TagPill(
                      label: 'i7-14700K',
                      background: AppColors.background,
                      foreground: AppColors.inkSoft,
                      fontSize: 8,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                    ),
                    TagPill(
                      label: 'RTX 4070 Ti Super',
                      background: AppColors.background,
                      foreground: AppColors.inkSoft,
                      fontSize: 8,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: onOpen,
                child: Row(
                  children: [
                    const Text(
                      'فتح التجميعة',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.arrow_back_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickCard extends StatelessWidget {
  const _QuickCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.background,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackendDebugCard extends StatefulWidget {
  const _BackendDebugCard();

  @override
  State<_BackendDebugCard> createState() => _BackendDebugCardState();
}

class _BackendDebugCardState extends State<_BackendDebugCard> {
  final _baseUrl = TextEditingController(text: 'http://10.0.2.2:8000');
  String _status = 'جاهز لاختبار الاتصال بالباك إند.';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadBaseUrl();
  }

  @override
  void dispose() {
    _baseUrl.dispose();
    super.dispose();
  }

  Future<void> _loadBaseUrl() async {
    final prefs = context.read<AppPreferences>();
    final saved = await prefs.getBackendBaseUrl();
    if (!mounted || saved == null || saved.isEmpty) return;
    setState(() => _baseUrl.text = saved);
  }

  Future<void> _run(
    Future<String> Function(String token, String baseUrl) action,
  ) async {
    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;
    final baseUrl = _baseUrl.text.trim();
    if (baseUrl.isEmpty) {
      setState(() => _status = 'اكتب عنوان الباك إند الأول.');
      return;
    }
    setState(() {
      _busy = true;
      _status = 'جاري التنفيذ...';
    });
    try {
      final prefs = context.read<AppPreferences>();
      await prefs.setBackendBaseUrl(baseUrl);
      final token = await user.getIdToken();
      final message = await action(token, baseUrl);
      if (!mounted) return;
      setState(() => _status = message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = 'فشل: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyToken() => _run((token, _) async {
    await Clipboard.setData(ClipboardData(text: token));
    return 'تم نسخ Firebase ID token إلى الحافظة.';
  });

  Future<void> _copyFcmToken() async {
    setState(() {
      _busy = true;
      _status = 'جاري طلب صلاحية الإشعارات وجلب FCM token...';
    });
    try {
      final service = FcmTokenService();
      final result = await service.getToken(requestPermission: true);
      final status = result.permission?.authorizationStatus.name ?? 'unknown';
      final token = result.token;
      if (token == null || token.isEmpty) {
        final err = result.error ?? 'لم يتم إرجاع token.';
        if (!mounted) return;
        setState(
          () => _status = 'FCM token غير متاح\npermission=$status\n$err',
        );
        return;
      }
      await Clipboard.setData(ClipboardData(text: token));
      if (!mounted) return;
      setState(() {
        _status =
            'تم نسخ FCM token\npermission=$status\napns=${result.apnsToken ?? '-'}\n$token';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = 'فشل جلب FCM token: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _callMe() => _run((token, baseUrl) async {
    final client = BackendAuthClient();
    try {
      final result = await client.me(baseUrl: baseUrl, idToken: token);
      return 'GET /auth/me ${result.statusCode}\n${result.body}';
    } finally {
      client.close();
    }
  });

  Future<void> _callSync() => _run((token, baseUrl) async {
    final client = BackendAuthClient();
    try {
      final result = await client.sync(baseUrl: baseUrl, idToken: token);
      return 'POST /auth/sync ${result.statusCode}\n${result.body}';
    } finally {
      client.close();
    }
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'اختبار ربط الباك إند',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'للمحاكي استخدم 10.0.2.2، ولجهاز حقيقي استخدم IP جهازك على نفس الشبكة.',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 11,
              height: 1.6,
              fontWeight: FontWeight.w500,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _baseUrl,
            decoration: const InputDecoration(
              labelText: 'Backend base URL',
              hintText: 'http://10.0.2.2:8000',
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: _busy ? null : _copyToken,
                child: const Text('نسخ ID token'),
              ),
              OutlinedButton(
                onPressed: _busy ? null : _copyFcmToken,
                child: const Text('نسخ FCM token'),
              ),
              OutlinedButton(
                onPressed: _busy ? null : _callMe,
                child: const Text('اختبار /auth/me'),
              ),
              FilledButton(
                onPressed: _busy ? null : _callSync,
                child: const Text('اختبار /auth/sync'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SelectableText(
            _status,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 11,
              height: 1.6,
              fontWeight: FontWeight.w500,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          child: Row(
            children: [
              Icon(icon, size: 19, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_left_rounded,
                size: 18,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
