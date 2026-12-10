import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/domain/entities/laptop.dart';
import '../../../../core/domain/entities/pc_build.dart';
import '../../../../core/presentation/widgets/app_snack.dart';
import '../../../../core/presentation/widgets/profile_avatar.dart';
import '../../../../core/presentation/widgets/product_artwork.dart';
import '../../../../core/presentation/widgets/tag_pill.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../catalog/presentation/pages/catalog_page.dart';
import '../../../builder/presentation/bloc/builder_bloc.dart';
import '../../../builder/presentation/bloc/builder_event.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_extensions.dart';
import '../../../home/presentation/pages/home_page.dart';
import '../../../laptops/presentation/bloc/laptops_bloc.dart';
import '../../../laptops/presentation/pages/laptop_details_screen.dart';
import '../../../laptops/presentation/widgets/laptop_artwork.dart';
import '../../../saved_builds/data/saved_build_repository.dart';
import '../../../saved_builds/domain/saved_build.dart';
import '../../../saved_builds/domain/saved_build_mapper.dart';

import '../cubit/navigation_cubit.dart';
import '../widgets/app_bottom_nav.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NavigationCubit, int>(
      builder: (context, index) {
        final savedBuildRepository = context.read<SavedBuildRepository>();
        return Scaffold(
          extendBody: true,
          body: IndexedStack(
            index: index,
            children: [
              HomePage(),
              CatalogPage(),
              SavedBuildsPage(repository: savedBuildRepository),
              AccountPage(savedBuildRepository: savedBuildRepository),
            ],
          ),
          bottomNavigationBar: AppBottomNav(
            selectedIndex: index,
            onSelected: (next) => context.read<NavigationCubit>().select(next),
          ),
        );
      },
    );
  }
}

class SavedBuildsPage extends StatefulWidget {
  const SavedBuildsPage({super.key, this.repository});

  final SavedBuildRepository? repository;

  @override
  State<SavedBuildsPage> createState() => _SavedBuildsPageState();
}

class _SavedBuildsPageState extends State<SavedBuildsPage> {
  late final _repository = widget.repository ?? SavedBuildRepository();
  final _scrollController = ScrollController();
  StreamSubscription<int>? _reselectionSubscription;
  Future<List<SavedRecommendation>>? _items;

  @override
  void initState() {
    super.initState();
    _items = _repository.getAll();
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

  Future<void> _reload() async {
    final future = _repository.getAll();
    if (!mounted) return;
    setState(() {
      _items = future;
    });
    try {
      await future;
    } catch (_) {
      if (!mounted) return;
      AppSnack.show(
        context,
        AppLocalizations.of(context)!.savedBuildLoadError,
        icon: Icons.error_outline_rounded,
      );
    }
  }

  Future<void> _onTabReselected(int index) async {
    if (index != NavigationCubit.buildsTab) return;
    if (_scrollController.hasClients) {
      await _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
    if (mounted) await _reload();
  }

  void _openSavedRecommendation(
    BuildContext context,
    SavedRecommendation item,
  ) {
    if (item.kind == 'laptop') {
      _openSavedLaptop(context, item);
      return;
    }

    final builderBloc = context.read<BuilderBloc>();
    final parts = restoreSavedDesktopBuild(item, builderBloc.state.options);
    if (parts.isEmpty) {
      AppSnack.show(
        context,
        AppLocalizations.of(context)!.savedBuildUnavailable,
        icon: Icons.error_outline_rounded,
      );
      return;
    }
    builderBloc.add(BuilderBuildLoaded(parts));
    Navigator.of(context).push(AppRoutes.builder());
  }

  void _openSavedLaptop(BuildContext context, SavedRecommendation item) {
    final state = context.read<LaptopsBloc>().state;
    final laptopId = item.payload['laptop_id']?.toString();
    Laptop? laptop;
    for (final candidate in state.allLaptops) {
      if (candidate.id == laptopId) {
        laptop = candidate;
        break;
      }
    }

    if (laptop == null) {
      _showSavedLaptopDetails(context, item);
      return;
    }
    final reasons = item.payload['reasons'];
    final recommendation = LaptopRecommendation(
      laptop: laptop,
      matchPercent: _asInt(item.payload['match_percent']) ?? 0,
      reasons: reasons is List
          ? reasons.map((reason) => reason.toString()).toList()
          : const [],
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => LaptopDetailsScreen(
          recommendation: recommendation,
          useCase: state.useCase,
        ),
      ),
    );
  }

  void _showSavedLaptopDetails(BuildContext context, SavedRecommendation item) {
    final l10n = AppLocalizations.of(context)!;
    final specs = item.payload['specs'];
    final specifications = specs is List
        ? specs.map((spec) => spec.toString()).toList()
        : const <String>[];
    final reasons = item.payload['reasons'];
    final recommendationReasons = reasons is List
        ? reasons.map((reason) => reason.toString()).toList()
        : const <String>[];
    final price = _asInt(item.payload['price_egp']);
    final brand = item.payload['brand']?.toString();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.82,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: AppColors.brandGradient,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        Icons.laptop_mac_rounded,
                        color: AppColors.accent,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TagPill(
                            label: l10n.savedLaptop,
                            icon: Icons.bookmark_rounded,
                            background: Colors.white.withValues(alpha: 0.16),
                            foreground: Colors.white,
                            fontSize: 9,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            item.name,
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 17,
                              height: 1.35,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          if (brand != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              brand,
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.76),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (price != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.accentDeep.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          Icons.payments_outlined,
                          color: AppColors.ink,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          formatEgp(price),
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (specifications.isNotEmpty) ...[
                const SizedBox(height: 22),
                _SavedLaptopSectionTitle(
                  icon: Icons.tune_rounded,
                  title: l10n.savedLaptopSpecifications,
                ),
                const SizedBox(height: 10),
                for (final spec in specifications) ...[
                  _SavedLaptopDetailRow(
                    icon: Icons.check_circle_outline_rounded,
                    text: spec,
                    iconColor: AppColors.primary,
                    background: AppColors.softBlue,
                  ),
                  const SizedBox(height: 8),
                ],
              ],
              if (recommendationReasons.isNotEmpty) ...[
                const SizedBox(height: 14),
                _SavedLaptopSectionTitle(
                  icon: Icons.auto_awesome_rounded,
                  title: l10n.savedLaptopReasons,
                ),
                const SizedBox(height: 10),
                for (final reason in recommendationReasons) ...[
                  _SavedLaptopDetailRow(
                    icon: Icons.bolt_rounded,
                    text: l10n.localizedLaptopReason(reason),
                    iconColor: AppColors.success,
                    background: AppColors.successSoft,
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final photoUrl = context.select(
      (AuthBloc bloc) => bloc.state.user?.photoUrl,
    );
    return BlocListener<NavigationCubit, int>(
      listenWhen: (previous, current) =>
          previous != current && current == NavigationCubit.buildsTab,
      listener: (_, _) => _reload(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.savedBuildsTitle,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    ProfileAvatarButton(
                      key: const ValueKey('builds-profile-avatar'),
                      photoUrl: photoUrl,
                      tooltip: l10n.accountTitle,
                      onTap: () => context.read<NavigationCubit>().select(
                        NavigationCubit.accountTab,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<List<SavedRecommendation>>(
                  future: _items,
                  builder: (context, snapshot) {
                    final items =
                        snapshot.data ?? const <SavedRecommendation>[];
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                l10n.savedBuildLoadError,
                                textAlign: TextAlign.center,
                              ),
                              TextButton(
                                onPressed: _reload,
                                child: Text(l10n.retry),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    if (items.isEmpty) {
                      return RefreshIndicator(
                        onRefresh: _reload,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            SizedBox(
                              height: MediaQuery.sizeOf(context).height * 0.55,
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(32),
                                  child: Text(
                                    l10n.noSavedBuilds,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return RefreshIndicator(
                      onRefresh: _reload,
                      child: ListView.separated(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final isLaptop = item.kind == 'laptop';
                          final price = _asInt(
                            item.payload['price_egp'] ??
                                item.payload['total_egp'],
                          );
                          return Material(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(22),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () =>
                                  _openSavedRecommendation(context, item),
                              borderRadius: BorderRadius.circular(22),
                              child: Container(
                                padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(color: AppColors.line),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 52,
                                          height: 52,
                                          decoration: BoxDecoration(
                                            color: isLaptop
                                                ? AppColors.softBlue
                                                : AppColors.accentSoft,
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                          clipBehavior: Clip.antiAlias,
                                          child: _SavedBuildArtwork(
                                            item: item,
                                            isLaptop: isLaptop,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.name,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontFamily:
                                                      AppTheme.fontFamily,
                                                  fontSize: 14,
                                                  height: 1.35,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.ink,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              TagPill(
                                                label: isLaptop
                                                    ? l10n.savedLaptop
                                                    : l10n.desktopBuild,
                                                icon: isLaptop
                                                    ? Icons.laptop_mac_rounded
                                                    : Icons.memory_rounded,
                                                background: isLaptop
                                                    ? AppColors.softBlue
                                                    : AppColors.accentSoft,
                                                foreground: isLaptop
                                                    ? AppColors.primary
                                                    : AppColors.ink,
                                                fontSize: 8.5,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 4,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        PopupMenuButton<String>(
                                          icon: Icon(
                                            Icons.more_vert_rounded,
                                            color: AppColors.muted,
                                          ),
                                          onSelected: (action) async {
                                            if (action != 'delete') return;
                                            try {
                                              await _repository.delete(item.id);
                                              await _reload();
                                            } catch (_) {
                                              if (!context.mounted) return;
                                              AppSnack.show(
                                                context,
                                                l10n.savedBuildDeleteFailed,
                                                icon:
                                                    Icons.error_outline_rounded,
                                              );
                                            }
                                          },
                                          itemBuilder: (_) => [
                                            PopupMenuItem(
                                              value: 'delete',
                                              child: Text(l10n.delete),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    if (price != null) ...[
                                      const SizedBox(height: 14),
                                      Divider(height: 1, color: AppColors.line),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.payments_outlined,
                                            size: 18,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 7),
                                          Expanded(
                                            child: Text(
                                              formatEgp(price),
                                              style: TextStyle(
                                                fontFamily: AppTheme.fontFamily,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.ink,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            width: 32,
                                            height: 32,
                                            decoration: BoxDecoration(
                                              color: AppColors.accent,
                                              borderRadius:
                                                  BorderRadius.circular(11),
                                            ),
                                            child: Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 18,
                                              color: AppColors.ink,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SavedBuildArtwork extends StatelessWidget {
  const _SavedBuildArtwork({required this.item, required this.isLaptop});

  final SavedRecommendation item;
  final bool isLaptop;

  @override
  Widget build(BuildContext context) {
    final laptops = context.watch<LaptopsBloc>().state.allLaptops;
    if (isLaptop) {
      final laptopId = item.payload['laptop_id']?.toString();
      final modelName = item.payload['model_name']?.toString().trim();
      Laptop? laptop;
      for (final candidate in laptops) {
        if (candidate.id == laptopId) {
          laptop = candidate;
          break;
        }
      }
      if (laptop == null && modelName != null && modelName.isNotEmpty) {
        final normalizedModelName = modelName.toLowerCase();
        for (final candidate in laptops) {
          if (candidate.name.trim().toLowerCase() == normalizedModelName) {
            laptop = candidate;
            break;
          }
        }
      }

      final imageUrl = item.payload['image_url']?.toString().trim();
      if (imageUrl != null && imageUrl.isNotEmpty) {
        return Image.network(
          imageUrl,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => laptop == null
              ? const Icon(Icons.laptop_mac_rounded, color: AppColors.primary)
              : LaptopArtwork(laptop: laptop),
        );
      }
      if (laptop != null) return LaptopArtwork(laptop: laptop);
      return const Icon(Icons.laptop_mac_rounded, color: AppColors.primary);
    }

    final parts = restoreSavedDesktopBuild(
      item,
      context.watch<BuilderBloc>().state.options,
    );
    final casePart = parts[ComponentSlot.pcCase];
    if (casePart == null) {
      return const Icon(
        Icons.desktop_windows_rounded,
        color: AppColors.ink,
        size: 25,
      );
    }
    return PartArtwork(
      imageAsset: casePart.imageAsset,
      imageUrl: casePart.imageUrl,
      fallbackIcon: Icons.desktop_windows_rounded,
      size: 52,
    );
  }
}

class _SavedLaptopSectionTitle extends StatelessWidget {
  const _SavedLaptopSectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 7),
        Text(
          title,
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }
}

class _SavedLaptopDetailRow extends StatelessWidget {
  const _SavedLaptopDetailRow({
    required this.icon,
    required this.text,
    required this.iconColor,
    required this.background,
  });

  final IconData icon;
  final String text;
  final Color iconColor;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: iconColor),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 11,
                height: 1.5,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
