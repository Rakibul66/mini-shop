import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/shop_theme.dart';
import '../../cart/presentation/cart_button.dart';
import '../../settings/presentation/theme_button.dart';
import '../domain/product_catalog.dart';
import 'catalog_controller.dart';
import 'product_card.dart';
import 'product_details_screen.dart';
import 'product_load_error.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _scroll = ScrollController();
  final _search = TextEditingController();

  CatalogController get _catalog =>
      ref.read(catalogControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_loadNearEnd);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _loadNearEnd() {
    if (!_scroll.hasClients || !_scroll.position.hasContentDimensions) return;
    if (_scroll.position.extentAfter < 240) unawaited(_catalog.loadMore());
  }

  void _checkAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadNearEnd();
    });
  }

  void _selectCategory(String? slug) {
    _search.clear();
    FocusScope.of(context).unfocus();
    _catalog.selectCategory(slug);
  }

  Future<void> _refresh() {
    if (ref.read(catalogCategoriesProvider).hasError) {
      ref.invalidate(catalogCategoriesProvider);
    }
    return _catalog.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(catalogControllerProvider);
    final categories = ref.watch(catalogCategoriesProvider);
    ref.listen(catalogControllerProvider, (previous, next) {
      if (previous?.filter != next.filter && _scroll.hasClients) {
        _scroll.jumpTo(0);
      }

      if (next.results.hasValue) _checkAfterLayout();

      //jump to top on filter change
      if ((previous?.filter != next.filter || previous?.sort != next.sort) &&
          _scroll.hasClients) {
        _scroll.jumpTo(0);
      }
    });

    return Scaffold(

        appBar: AppBar(
          title: const Text('Mini Shop'),
          actions: [
            PopupMenuButton<CatalogSort>(
              tooltip: 'Sort products',
              icon: const Icon(Icons.sort),
              initialValue: state.sort == CatalogSort.none ? null : state.sort,
              onSelected: _catalog.selectSort,
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: CatalogSort.priceLowToHigh,
                  child: Text('Price low → high'),
                ),
                PopupMenuItem(
                  value: CatalogSort.priceHighToLow,
                  child: Text('Price high → low'),
                ),
                PopupMenuItem(
                  value: CatalogSort.ratingHighToLow,
                  child: Text('Rating high → low'),
                ),
              ],
            ),
            const ThemeButton(),
            const CartButton(),
            const SizedBox(width: ShopSpacing.small),
          ],
        ),

      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: (_) {
              _checkAfterLayout();
              return false;
            },
            child: CustomScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(
                  child: ListenableBuilder(
                    listenable: _search,
                    builder: (context, child) => Padding(
                      padding: const EdgeInsets.all(ShopSpacing.medium),
                      child: TextField(
                        controller: _search,
                        onChanged: _catalog.updateSearch,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          labelText: 'Search products',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _search.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  icon: const Icon(Icons.close),
                                  onPressed: () {
                                    _search.clear();
                                    _catalog.updateSearch('');
                                  },
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _CategoryBar(
                    categories: categories,
                    selected: state.filter.category,
                    onSelected: _selectCategory,
                    onRetry: () => ref.invalidate(catalogCategoriesProvider),
                  ),
                ),
                ..._resultSlivers(context, state.results),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _resultSlivers(
    BuildContext context,
    AsyncValue<CatalogResults> results,
  ) => results.when(
    loading: () => [
      const _CatalogMessage(
        child: CircularProgressIndicator(semanticsLabel: 'Loading products'),
      ),
    ],
    error: (error, stack) => [
      _CatalogMessage(
        child: ProductLoadError(error: error, onRetry: _refresh),
      ),
    ],
    data: (data) {
      if (data.products.isEmpty) {
        return const [_CatalogMessage(child: Text('No products found.'))];
      }

      final textScale = MediaQuery.textScalerOf(context);
      final tileHeight =
          124 + textScale.scale(14) * 3.2 + textScale.scale(16) * 1.5;
      return [
        SliverPadding(
          padding: const EdgeInsets.all(ShopSpacing.medium),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: ShopSpacing.small,
              mainAxisSpacing: ShopSpacing.small,
              mainAxisExtent: tileHeight,
            ),
            itemCount: data.products.length,
            itemBuilder: (context, index) {
              final product = data.products[index];
              return ProductCard(
                key: ValueKey(product.id),
                product: product,
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (context) =>
                        ProductDetailsScreen(preview: product),
                  ),
                ),
              );
            },
          ),
        ),
        if (data.append.isLoading)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(ShopSpacing.medium),
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading more products',
                ),
              ),
            ),
          ),
        if (data.append.hasError)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(ShopSpacing.medium),
              child: ProductLoadError(
                error: data.append.error,
                onRetry: () => _catalog.loadMore(retry: true),
              ),
            ),
          ),
      ];
    },
  );
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.categories,
    required this.selected,
    required this.onSelected,
    required this.onRetry,
  });

  final AsyncValue<List<ProductCategory>> categories;
  final String? selected;
  final ValueChanged<String?> onSelected;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final available = categories.valueOrNull ?? const <ProductCategory>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(14) + 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: ShopSpacing.medium),
            itemCount: available.length + 1,
            separatorBuilder: (context, index) =>
                const SizedBox(width: ShopSpacing.small),
            itemBuilder: (context, index) {
              final category = index == 0 ? null : available[index - 1];
              return Center(
                child: ChoiceChip(
                  label: Text(category?.name ?? 'All'),
                  selected: selected == category?.slug,
                  onSelected: (_) => onSelected(category?.slug),
                ),
              );
            },
          ),
        ),
        if (categories.isLoading)
          const LinearProgressIndicator(semanticsLabel: 'Loading categories'),
        if (categories.hasError)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: ShopSpacing.medium),
            child: Row(
              children: [
                const Expanded(child: Text('Categories unavailable')),
                TextButton(
                  onPressed: onRetry,
                  child: const Text('Retry categories'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CatalogMessage extends StatelessWidget {
  const _CatalogMessage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SliverFillRemaining(
    hasScrollBody: false,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(ShopSpacing.medium),
        child: child,
      ),
    ),
  );
}
