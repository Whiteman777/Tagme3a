import 'package:flutter/material.dart';

import '../../../../core/domain/entities/product.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_extensions.dart';
import '../../data/admin_review_repository.dart';

class AdminReviewPage extends StatefulWidget {
  const AdminReviewPage({super.key});

  @override
  State<AdminReviewPage> createState() => _AdminReviewPageState();
}

class _AdminReviewPageState extends State<AdminReviewPage> {
  final _repository = AdminReviewRepository();
  int _page = 1;
  late Future<ReviewListingPage> _listings = _repository.listUnmatched();

  Future<void> _reload({int? page}) async {
    if (page != null) _page = page;
    final future = _repository.listUnmatched(page: _page);
    setState(() {
      _listings = future;
    });
    try {
      await future;
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _match(ReviewListing listing, int productId) async {
    try {
      await _repository.match(listing.id, productId);
      if (!mounted) return;
      _showMessage(AppLocalizations.of(context)!.listingMatchedSuccess);
      _reload();
    } catch (error) {
      if (!mounted) return;
      _showError(error);
    }
  }

  Future<void> _reject(ReviewListing listing) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.rejectListing),
        content: Text(l10n.rejectListingPrompt(listing.rawTitle)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.reject),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _repository.reject(listing.id);
      if (!mounted) return;
      _showMessage(l10n.listingRejectedSuccess);
      _reload();
    } catch (error) {
      if (!mounted) return;
      _showError(error);
    }
  }

  Future<void> _searchAndMatch(ReviewListing listing) async {
    final product = await showDialog<Product>(
      context: context,
      builder: (context) => _ProductSearchDialog(repository: _repository),
    );
    final productId = product?.backendId;
    if (productId != null && mounted) await _match(listing, productId);
  }

  void _showError(Object error) {
    final l10n = AppLocalizations.of(context)!;
    final message = error is AdminReviewException && error.statusCode == 403
        ? l10n.adminRestricted
        : l10n.reviewRequestFailed;
    _showMessage(message);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(l10n.adminReviewTitle)),
      body: FutureBuilder<ReviewListingPage>(
        future: _listings,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error!;
            final message =
                error is AdminReviewException && error.statusCode == 403
                ? l10n.adminRestricted
                : l10n.reviewLoadFailed;
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(message, textAlign: TextAlign.center),
                    TextButton(onPressed: _reload, child: Text(l10n.retry)),
                  ],
                ),
              ),
            );
          }

          final page = snapshot.data!;
          if (page.items.isEmpty) {
            return RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.6,
                    child: Center(child: Text(l10n.noPendingListings)),
                  ),
                ],
              ),
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
                child: Row(
                  children: [
                    Text(l10n.unmatchedListingsCount('${page.total}')),
                    const Spacer(),
                    Text(l10n.pageNumber('${page.page}')),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    itemCount: page.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final listing = page.items[index];
                      return _ReviewCard(
                        listing: listing,
                        onSuggestedMatch: listing.suggestedProductId == null
                            ? null
                            : () =>
                                  _match(listing, listing.suggestedProductId!),
                        onSearch: () => _searchAndMatch(listing),
                        onReject: () => _reject(listing),
                      );
                    },
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: page.page > 1
                            ? () => _reload(page: page.page - 1)
                            : null,
                        child: Text(l10n.previous),
                      ),
                      TextButton(
                        onPressed: page.page * page.pageSize < page.total
                            ? () => _reload(page: page.page + 1)
                            : null,
                        child: Text(l10n.next),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.listing,
    required this.onSuggestedMatch,
    required this.onSearch,
    required this.onReject,
  });

  final ReviewListing listing;
  final VoidCallback? onSuggestedMatch;
  final VoidCallback onSearch;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              listing.rawTitle,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 7),
            Text(
              '${listing.merchantKey} · ${listing.category ?? l10n.unknownCategory} · '
              '${listing.priceEgp} ${l10n.currencyEgp}',
            ),
            if (listing.suggestionReason case final reason?
                when reason.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(reason, style: TextStyle(color: AppColors.muted)),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (onSuggestedMatch != null)
                  FilledButton.tonal(
                    onPressed: onSuggestedMatch,
                    child: Text(l10n.approveSuggestion),
                  ),
                OutlinedButton(
                  onPressed: onSearch,
                  child: Text(l10n.findMatchingProduct),
                ),
                TextButton(
                  onPressed: onReject,
                  child: Text(l10n.rejectListing),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductSearchDialog extends StatefulWidget {
  const _ProductSearchDialog({required this.repository});

  final AdminReviewRepository repository;

  @override
  State<_ProductSearchDialog> createState() => _ProductSearchDialogState();
}

class _ProductSearchDialogState extends State<_ProductSearchDialog> {
  final _controller = TextEditingController();
  Future<List<Product>>? _results;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search() {
    final query = _controller.text.trim();
    if (query.isEmpty) return;
    setState(() => _results = widget.repository.searchProducts(query));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.productSearchTitle),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: l10n.productNameOrModel,
                suffixIcon: IconButton(
                  onPressed: _search,
                  icon: const Icon(Icons.search_rounded),
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (_results != null)
              SizedBox(
                height: 280,
                child: FutureBuilder<List<Product>>(
                  future: _results,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          l10n.productSearchError('${snapshot.error}'),
                        ),
                      );
                    }
                    final products = snapshot.data ?? const <Product>[];
                    if (products.isEmpty) {
                      return Center(child: Text(l10n.noResults));
                    }
                    return ListView.builder(
                      itemCount: products.length,
                      itemBuilder: (context, index) {
                        final product = products[index];
                        return ListTile(
                          title: Text(product.name),
                          subtitle: Text(
                            '${l10n.categoryName(product.category)} · ${product.brand}',
                          ),
                          onTap: product.backendId == null
                              ? null
                              : () => Navigator.pop(context, product),
                        );
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}
