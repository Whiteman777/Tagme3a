import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/network/backend_auth_client.dart';
import '../../../../core/notifications/fcm_token_service.dart';
import '../../../../core/presentation/app_locale_controller.dart';
import '../../../../core/presentation/widgets/app_buttons.dart';
import '../../../../core/presentation/widgets/app_snack.dart';
import '../../../../core/presentation/widgets/brand_wordmark.dart';
import '../../../../core/presentation/widgets/tag_pill.dart';
import '../../../../core/storage/app_preferences.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency.dart';
import '../../../alerts/presentation/bloc/alerts_bloc.dart';
import '../../../alerts/presentation/bloc/alerts_event.dart';
import '../../../alerts/domain/repositories/alerts_repository.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../compare/presentation/bloc/compare_bloc.dart';
import '../../../favorites/presentation/bloc/favorites_cubit.dart';
import '../../../navigation/presentation/cubit/navigation_cubit.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_extensions.dart';

Future<void> _editProfile(BuildContext context, AppUser user) async {
  final l10n = AppLocalizations.of(context)!;
  final name = await showDialog<String>(
    context: context,
    builder: (_) => _ProfileNameDialog(user: user),
  );
  if (name == null || !context.mounted) return;
  if (name.trim().isEmpty) {
    AppSnack.show(
      context,
      l10n.profileNameRequired,
      icon: Icons.error_outline_rounded,
    );
    return;
  }
  final authBloc = context.read<AuthBloc>();
  final update = authBloc.stream.firstWhere(
    (state) =>
        state.action != AuthAction.updateProfile &&
        (state.noticeMessage == 'profileNameUpdated' ||
            state.errorMessage != null),
  );
  authBloc.add(AuthDisplayNameUpdateRequested(name));
  final state = await update;
  if (!context.mounted) return;
  final rawMessage = state.errorMessage ?? state.noticeMessage;
  if (rawMessage == null) return;
  final message = switch (rawMessage) {
    'profileNameUpdated' => l10n.profileNameUpdated,
    'profileNameRequired' => l10n.profileNameRequired,
    'requires-recent-login' => l10n.authRecentLoginRequired,
    'auth-unavailable' => l10n.authUnavailable,
    'network-request-failed' => l10n.authNetworkError,
    _ => l10n.genericError,
  };
  AppSnack.show(
    context,
    message,
    icon: state.errorMessage == null
        ? Icons.check_circle_outline_rounded
        : Icons.error_outline_rounded,
  );
}

class _ProfileNameDialog extends StatefulWidget {
  const _ProfileNameDialog({required this.user});

  final AppUser user;

  @override
  State<_ProfileNameDialog> createState() => _ProfileNameDialogState();
}

class _ProfileNameDialogState extends State<_ProfileNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.user.name);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.accountDetails),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.email),
            const SizedBox(height: 3),
            Text(widget.user.email ?? l10n.guest),
            const SizedBox(height: 14),
            TextField(
              key: const Key('account-profile-name'),
              controller: _controller,
              autofocus: true,
              textDirection: Directionality.of(context),
              decoration: InputDecoration(labelText: l10n.name),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _scrollController = ScrollController();
  StreamSubscription<int>? _reselectionSubscription;

  @override
  void initState() {
    super.initState();
    _reselectionSubscription = context
        .read<NavigationCubit>()
        .reselectedTabs
        .listen(_onTabReselected);
  }

  @override
  void dispose() {
    _reselectionSubscription?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _onTabReselected(int index) async {
    if (index != NavigationCubit.accountTab) return;
    if (_scrollController.hasClients) {
      await _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
    if (!mounted) return;
    context.read<AlertsBloc>().add(const AlertsStarted());
    context.read<AuthBloc>().add(const AuthStarted());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localeController = AppLocaleScope.of(context);
    final alertsState = context.watch<AlertsBloc>().state;
    final compareState = context.watch<CompareBloc>().state;
    final favoritesState = context.watch<FavoritesCubit>().state;
    final user = context.watch<AuthBloc>().state.user;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 26),
          children: [
            _ProfileHeader(
              alertsCount: alertsState.enabledCount,
              favoritesCount: favoritesState.favoriteIds.length,
              user: user,
              onRefresh: () => _onTabReselected(NavigationCubit.accountTab),
            ),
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
            Text(
              l10n.quickAccess,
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
                  title: l10n.priceAlerts,
                  subtitle: l10n.trackedProducts(
                    '${alertsState.alerts.length}',
                  ),
                  color: AppColors.primary,
                  background: AppColors.softBlue,
                  onTap: () => Navigator.of(context).push(AppRoutes.alerts()),
                ),
                _QuickCard(
                  icon: Icons.favorite_border_rounded,
                  title: l10n.favorites,
                  subtitle: l10n.savedItemsCount(
                    favoritesState.favoriteIds.length.toString(),
                  ),
                  color: AppColors.danger,
                  background: AppColors.dangerSoft,
                  onTap: () =>
                      Navigator.of(context).push(AppRoutes.favorites()),
                ),
                _QuickCard(
                  icon: Icons.compare_arrows_rounded,
                  title: l10n.comparisons,
                  subtitle: compareState.isEmpty
                      ? l10n.startComparingProducts
                      : l10n.selectedProductsCount(
                          '${compareState.items.length}',
                        ),
                  color: AppColors.success,
                  background: AppColors.successSoft,
                  onTap: () => Navigator.of(context).push(AppRoutes.compare()),
                ),
                _QuickCard(
                  icon: Icons.show_chart_rounded,
                  title: l10n.priceHistory,
                  subtitle: l10n.trackLast30Days,
                  color: AppColors.warning,
                  background: AppColors.warningSoft,
                  onTap: () => AppSnack.show(
                    context,
                    l10n.priceHistoryOnProduct,
                    icon: Icons.show_chart_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              l10n.settings,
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
                    key: const Key('account-details'),
                    icon: Icons.person_outline_rounded,
                    title: l10n.accountDetails,
                    subtitle: user?.email ?? l10n.accountDetailsHint,
                    onTap: () {
                      if (user == null) {
                        Navigator.of(context).push(AppRoutes.auth());
                        return;
                      }
                      _editProfile(context, user);
                    },
                  ),
                  const Divider(height: 1, indent: 52, endIndent: 14),
                  _MenuTile(
                    icon: Icons.language_rounded,
                    title: l10n.language,
                    subtitle: localeController.isArabic
                        ? l10n.arabicEgypt
                        : l10n.english,
                    onTap: () =>
                        _showLanguageSelector(context, localeController, l10n),
                  ),
                  const Divider(height: 1, indent: 52, endIndent: 14),
                  _MenuTile(
                    icon: Icons.notifications_none_rounded,
                    title: l10n.notifications,
                    subtitle: l10n.priceAndOfferNotifications,
                    trailing: TagPill(
                      label: l10n.enabled,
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
                    icon: Icons.fact_check_outlined,
                    title: l10n.reviewListings,
                    subtitle: l10n.reviewerTools,
                    onTap: () =>
                        Navigator.of(context).push(AppRoutes.reviewQueue()),
                  ),
                  const Divider(height: 1, indent: 52, endIndent: 14),
                  _MenuTile(
                    icon: Icons.help_outline_rounded,
                    title: l10n.helpAndSupport,
                    subtitle: l10n.faqContact,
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
                              Text(
                                l10n.helpPrompt,
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.helpDescription,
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
                                label: l10n.done,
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
                    title: l10n.aboutTagme3a,
                    subtitle: l10n.appVersion,
                    onTap: () => showAboutDialog(
                      context: context,
                      applicationName: l10n.appTitle,
                      applicationVersion: '1.0.0',
                      applicationLegalese: l10n.appLegalese,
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
                label: Text(l10n.signOut),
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
            Center(
              child: Text(
                l10n.appDisclaimer,
                style: const TextStyle(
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

  Future<void> _showLanguageSelector(
    BuildContext context,
    AppLocaleController controller,
    AppLocalizations l10n,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.language),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.english),
              trailing: controller.locale.languageCode == 'en'
                  ? const Icon(Icons.check_circle, color: AppColors.primary)
                  : null,
              onTap: () => _selectLocale(
                context,
                dialogContext,
                controller,
                l10n,
                const Locale('en'),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.arabicEgypt),
              trailing: controller.isArabic
                  ? const Icon(Icons.check_circle, color: AppColors.primary)
                  : null,
              onTap: () => _selectLocale(
                context,
                dialogContext,
                controller,
                l10n,
                const Locale('ar', 'EG'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
        ],
      ),
    );
  }

  Future<void> _selectLocale(
    BuildContext context,
    BuildContext dialogContext,
    AppLocaleController controller,
    AppLocalizations l10n,
    Locale locale,
  ) async {
    try {
      await controller.setLocale(locale);
    } catch (error) {
      if (!context.mounted) return;
      AppSnack.show(
        context,
        l10n.languageSaveError,
        icon: Icons.error_outline_rounded,
      );
      return;
    }
    if (dialogContext.mounted) Navigator.of(dialogContext).pop();
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          '${l10n.signOut}?',
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        content: Text(
          l10n.signInAgain,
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
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.signOut),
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
  const _ProfileHeader({
    required this.alertsCount,
    required this.favoritesCount,
    required this.user,
    required this.onRefresh,
  });

  final int alertsCount;
  final int favoritesCount;
  final AppUser? user;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final photoUrl = user?.photoUrl;
    final currentUserName = user?.name;
    final providerLabel = user == null
        ? l10n.guestMode
        : user!.isGoogle
        ? l10n.googleAccount
        : l10n.emailAccount;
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
              Text(
                l10n.accountTitle,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              CircleIconButton(
                icon: Icons.refresh_rounded,
                size: 38,
                iconSize: 18,
                background: Colors.white.withValues(alpha: 0.14),
                foreground: Colors.white,
                border: false,
                tooltip: l10n.refresh,
                onTap: onRefresh,
              ),
              const SizedBox(width: 8),
              CircleIconButton(
                icon: Icons.settings_outlined,
                size: 38,
                iconSize: 18,
                background: Colors.white.withValues(alpha: 0.14),
                foreground: Colors.white,
                border: false,
                tooltip: l10n.settings,
                onTap: () => AppSnack.show(
                  context,
                  l10n.settingsUnavailable,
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
                      currentUserName == null
                          ? l10n.guest
                          : l10n.localizedUserName(currentUserName),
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
                      user?.email ?? l10n.signInToSaveWork,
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
              _HeaderStat(value: '2', label: l10n.myBuildsLabel),
              _HeaderDivider(),
              _HeaderStat(value: '$alertsCount', label: l10n.activeAlertsLabel),
              _HeaderDivider(),
              _HeaderStat(
                value: '$favoritesCount',
                label: l10n.savedFavoritesLabel,
              ),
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
    final l10n = AppLocalizations.of(context)!;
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.saveWorkTitle,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      l10n.saveWorkDescription,
                      style: const TextStyle(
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
            label: l10n.signInAction,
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
    final l10n = AppLocalizations.of(context)!;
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.savedBuildSampleTitle,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: 1),
                    Text(
                      l10n.savedBuildSampleDetails,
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
                    Text(
                      l10n.openSavedBuild,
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
  String _status = 'backendDebugReady';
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
      setState(() => _status = 'backendUrlRequired');
      return;
    }
    setState(() {
      _busy = true;
      _status = 'backendDebugRunning';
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
      setState(() => _status = 'backendDebugFailed|$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyToken() => _run((token, _) async {
    await Clipboard.setData(ClipboardData(text: token));
    return 'firebaseIdTokenCopied';
  });

  Future<void> _copyFcmToken() async {
    setState(() {
      _busy = true;
      _status = 'requestFcmTokenInProgress';
    });
    try {
      final service = FcmTokenService();
      final result = await service.getToken(requestPermission: true);
      final status = result.permission?.authorizationStatus.name ?? 'unknown';
      final token = result.token;
      if (token == null || token.isEmpty) {
        final err =
            result.error ?? AppLocalizations.of(context)!.fcmTokenNotReturned;
        if (!mounted) return;
        setState(
          () =>
              _status = AppLocalizations.of(context)!
                  .fcmTokenUnavailable(status, err),
        );
        return;
      }
      if (result.authorized) {
        await context.read<AlertsRepository>().registerDeviceToken(
          token,
          fcmPlatformLabel(),
        );
      }
      await Clipboard.setData(ClipboardData(text: token));
      if (!mounted) return;
      setState(() {
        final l10n = AppLocalizations.of(context)!;
        _status = result.authorized
            ? l10n.fcmTokenCopiedAndRegistered(
                status,
                result.apnsToken ?? '-',
                token,
              )
            : l10n.fcmTokenCopied(status, result.apnsToken ?? '-', token);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = 'fcmTokenFailed|$e');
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
    final l10n = AppLocalizations.of(context)!;
    final status = switch (_status) {
      'backendDebugReady' => l10n.backendDebugReady,
      'backendUrlRequired' => l10n.backendUrlRequired,
      'backendDebugRunning' => l10n.backendDebugRunning,
      'firebaseIdTokenCopied' => l10n.firebaseIdTokenCopied,
      'requestFcmTokenInProgress' => l10n.requestFcmTokenInProgress,
      _ when _status.startsWith('backendDebugFailed|') =>
        l10n.backendDebugFailed(
          _status.substring('backendDebugFailed|'.length),
        ),
      _ when _status.startsWith('fcmTokenFailed|') => l10n.fcmTokenFailed(
        _status.substring('fcmTokenFailed|'.length),
      ),
      _ => _status,
    };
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
          Text(
            l10n.backendDebugTitle,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.backendDebugHelp,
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
            decoration: InputDecoration(
              labelText: l10n.backendBaseUrl,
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
                child: Text(l10n.copyIdToken),
              ),
              OutlinedButton(
                onPressed: _busy ? null : _copyFcmToken,
                child: Text(l10n.copyFcmToken),
              ),
              OutlinedButton(
                onPressed: _busy ? null : _callMe,
                child: Text(l10n.testAuthMe),
              ),
              FilledButton(
                onPressed: _busy ? null : _callSync,
                child: Text(l10n.testAuthSync),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SelectableText(
            status,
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
    super.key,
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
