import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/presentation/app_locale_controller.dart';
import '../../../../core/presentation/widgets/app_buttons.dart';
import '../../../../core/presentation/widgets/app_snack.dart';
import '../../../../core/presentation/widgets/brand_wordmark.dart';
import '../../../../core/presentation/widgets/profile_avatar.dart';
import '../../../../core/presentation/widgets/tag_pill.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../favorites/presentation/bloc/favorites_cubit.dart';
import '../../../navigation/presentation/cubit/navigation_cubit.dart';
import '../../../saved_builds/data/saved_build_repository.dart';
import '../../../saved_builds/domain/saved_build.dart';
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
  const AccountPage({super.key, this.savedBuildRepository});

  final SavedBuildRepository? savedBuildRepository;
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _scrollController = ScrollController();
  StreamSubscription<int>? _reselectionSubscription;
  StreamSubscription<int>? _navigationSubscription;
  late final _savedBuildRepository =
      widget.savedBuildRepository ?? SavedBuildRepository();
  late Future<List<SavedRecommendation>> _savedBuildsFuture;

  @override
  void initState() {
    super.initState();
    _savedBuildsFuture = _savedBuildRepository.getAll();
    _reselectionSubscription = context
        .read<NavigationCubit>()
        .reselectedTabs
        .listen(_onTabReselected);
    _navigationSubscription = context.read<NavigationCubit>().stream.listen((
      index,
    ) {
      if (index == NavigationCubit.accountTab) _reloadSavedBuilds();
    });
  }

  @override
  void dispose() {
    _reselectionSubscription?.cancel();
    _navigationSubscription?.cancel();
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
    await _refreshAccountData();
  }

  Future<void> _refreshAccountData() async {
    if (!mounted) return;
    final savedBuilds = _savedBuildRepository.getAll();
    setState(() {
      _savedBuildsFuture = savedBuilds;
    });
    context.read<AuthBloc>().add(const AuthStarted());
    try {
      await savedBuilds;
    } catch (_) {
      if (!mounted) return;
      AppSnack.show(
        context,
        AppLocalizations.of(context)!.savedBuildLoadError,
        icon: Icons.error_outline_rounded,
      );
    }
  }

  void _reloadSavedBuilds() {
    final savedBuilds = _savedBuildRepository.getAll();
    if (!mounted) return;
    setState(() {
      _savedBuildsFuture = savedBuilds;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localeController = AppLocaleScope.of(context);
    final favoritesState = context.watch<FavoritesCubit>().state;
    final user = context.watch<AuthBloc>().state.user;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refreshAccountData,
          child: ListView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 26),
            children: [
              _ProfileHeader(
                favoritesCount: favoritesState.favoriteIds.length,
                buildCount: _savedBuildsFuture,
                user: user,
              ),
              if (user == null) ...[
                const SizedBox(height: 12),
                _GuestSignInCard(
                  onSignIn: () => Navigator.of(context).push(AppRoutes.auth()),
                ),
              ],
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
              SizedBox(
                key: const Key('account-quick-access-grid'),
                height: 64,
                child: _QuickCard(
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
              ),
              const SizedBox(height: 12),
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
                      key: const Key('account-language'),
                      icon: Icons.language_rounded,
                      title: l10n.language,
                      subtitle: localeController.isArabic
                          ? l10n.arabicEgypt
                          : l10n.english,
                      onTap: () => _showLanguageSelector(
                        context,
                        localeController,
                        l10n,
                      ),
                    ),
                    const Divider(height: 1, indent: 52, endIndent: 14),
                    _MenuTile(
                      key: const Key('account-about'),
                      icon: Icons.info_outline_rounded,
                      title: l10n.aboutTagme3a,
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (_) => _AboutTagme3aDialog(l10n: l10n),
                      ),
                    ),
                  ],
                ),
              ),
              if (user != null) ...[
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
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const Key('account-delete'),
                  onPressed: () => _confirmDeleteAccount(context),
                  icon: const Icon(Icons.delete_forever_rounded, size: 18),
                  label: Text(l10n.deleteAccount),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: BorderSide(
                      color: AppColors.danger.withValues(alpha: 0.25),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Center(
                child: BrandWordmark(
                  size: 17,
                  tagline: false,
                  color: AppColors.muted,
                  alignment: CrossAxisAlignment.center,
                ),
              ),
            ],
          ),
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

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          l10n.deleteAccountTitle,
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.danger,
          ),
        ),
        content: Text(
          l10n.deleteAccountMessage,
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
            key: const Key('account-delete-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('account-delete-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.deleteAccount),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final authBloc = context.read<AuthBloc>();
    final completion = authBloc.stream.firstWhere(
      (state) =>
          state.action != AuthAction.deleteAccount &&
          (state.status == AuthStatus.unauthenticated ||
              state.errorMessage != null),
    );
    authBloc.add(const AuthDeleteAccountRequested());
    final state = await completion;
    if (!context.mounted) return;

    if (state.errorMessage != null) {
      AppSnack.show(
        context,
        state.errorCode == 'account-local-cleanup-failed'
            ? l10n.accountDeletionLocalCleanupFailed
            : l10n.accountDeletionFailed,
        icon: Icons.error_outline_rounded,
      );
      return;
    }
    AppSnack.show(
      context,
      l10n.accountDeleted,
      icon: Icons.check_circle_outline_rounded,
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.favoritesCount,
    required this.buildCount,
    required this.user,
  });

  final int favoritesCount;
  final Future<List<SavedRecommendation>> buildCount;
  final AppUser? user;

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
          Text(
            l10n.accountTitle,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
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
                    ),
                    child: CircularProfileImage(
                      photoUrl: photoUrl,
                      size: 66,
                      fallbackColor: Colors.white,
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
                        child: Icon(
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
              FutureBuilder<List<SavedRecommendation>>(
                future: buildCount,
                builder: (context, snapshot) => _HeaderStat(
                  value: snapshot.data?.length.toString() ?? '—',
                  label: l10n.myBuildsLabel,
                  valueKey: const Key('account-my-builds-count'),
                ),
              ),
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
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      l10n.saveWorkDescription,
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
  const _HeaderStat({required this.value, required this.label, this.valueKey});

  final String value;
  final String label;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            key: valueKey,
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
                      style: TextStyle(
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
                      style: TextStyle(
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

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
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
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                isRtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                textDirection: TextDirection.ltr,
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

class _AboutTagme3aDialog extends StatelessWidget {
  const _AboutTagme3aDialog({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: const Key('about-tagme3a-dialog'),
      backgroundColor: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
              decoration: const BoxDecoration(gradient: AppColors.heroGradient),
              child: Column(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                    child: const Icon(
                      Icons.memory_rounded,
                      size: 31,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.appTitle,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.aboutDescription,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 11.5,
                      height: 1.7,
                      fontWeight: FontWeight.w500,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _AboutFeatureRow(
                    icon: Icons.price_check_rounded,
                    label: l10n.aboutCompareFeature,
                  ),
                  const SizedBox(height: 11),
                  _AboutFeatureRow(
                    icon: Icons.checklist_rounded,
                    label: l10n.aboutBuildFeature,
                  ),
                  const SizedBox(height: 11),
                  _AboutFeatureRow(
                    icon: Icons.laptop_mac_rounded,
                    label: l10n.aboutLaptopFeature,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: AppColors.softBlue,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.aboutPriceDisclaimer,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 9.5,
                              height: 1.6,
                              fontWeight: FontWeight.w500,
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      l10n.appLegalese,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 8,
                        fontWeight: FontWeight.w500,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.done),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutFeatureRow extends StatelessWidget {
  const _AboutFeatureRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.accentSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 18, color: AppColors.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 10,
              height: 1.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
