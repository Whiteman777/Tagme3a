import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../account/presentation/pages/account_page.dart';

import '../../../catalog/presentation/pages/catalog_page.dart';
import '../../../home/presentation/pages/home_page.dart';
import '../../../saved_builds/data/saved_build_repository.dart';
import '../../../saved_builds/domain/saved_build.dart';

import '../cubit/navigation_cubit.dart';
import '../widgets/app_bottom_nav.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NavigationCubit, int>(
      builder: (context, index) {
        return Scaffold(
          body: IndexedStack(
            index: index,
            children: const [
              HomePage(),
              CatalogPage(),
              const _SavedBuildsPlaceholder(),
              AccountPage(),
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

class _SavedBuildsPlaceholder extends StatefulWidget {
  const _SavedBuildsPlaceholder();

  @override
  State<_SavedBuildsPlaceholder> createState() =>
      _SavedBuildsPlaceholderState();
}

class _SavedBuildsPlaceholderState extends State<_SavedBuildsPlaceholder> {
  final _repository = SavedBuildRepository();
  Future<List<SavedRecommendation>>? _items;

  @override
  void initState() {
    super.initState();
    _items = _repository.getAll();
  }

  void _reload() {
    setState(() => _items = _repository.getAll());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                'تجميعاتي',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<SavedRecommendation>>(
                future: _items,
                builder: (context, snapshot) {
                  final items = snapshot.data ?? const <SavedRecommendation>[];
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (items.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'لا توجد تجميعات محفوظة بعد.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final isLaptop = item.kind == 'laptop';
                      final price =
                          item.payload['price_egp'] ??
                          item.payload['total_egp'];
                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: ListTile(
                          leading: Icon(
                            isLaptop
                                ? Icons.laptop_mac_rounded
                                : Icons.desktop_windows_rounded,
                          ),
                          title: Text(item.name),
                          subtitle: Text(
                            price == null
                                ? (isLaptop ? 'لابتوب محفوظ' : 'تجميعة مكتبية')
                                : '$price ج.م',
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (action) async {
                              if (action == 'delete') {
                                await _repository.delete(item.id);
                                _reload();
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('حذف'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
