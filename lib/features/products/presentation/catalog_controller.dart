import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/dummy_json_catalog.dart';
import '../domain/product_catalog.dart';

final productCatalogProvider = Provider<ProductCatalog>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://dummyjson.com',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  ref.onDispose(() => dio.close(force: true));
  return DummyJsonCatalog(dio);
});

final catalogCategoriesProvider =
    FutureProvider.autoDispose<List<ProductCategory>>(
      (ref) => ref.watch(productCatalogProvider).fetchCategories(),
    );

final catalogControllerProvider =
    StateNotifierProvider.autoDispose<CatalogController, CatalogState>(
      (ref) => CatalogController(ref.watch(productCatalogProvider)),
    );

typedef CatalogFilter = ({String query, String? category});
//added enum operator //Add Sort state, method, and keep it applied on loadMore()
enum CatalogSort {
  none,
  priceLowToHigh,
  priceHighToLow,
  ratingHighToLow,
}

const CatalogFilter _allProducts = (query: '', category: null);

class CatalogState {
  const CatalogState(
      this.filter,
      this.results, {
        this.sort = CatalogSort.none, //sorting catalog
      });

  final CatalogFilter filter;
  final AsyncValue<CatalogResults> results;
  final CatalogSort sort;
}


class CatalogResults {
  CatalogResults({
    required Iterable<Product> products,
    required this.nextOffset,
    this.append = const AsyncData(null),
  }) : products = List.unmodifiable(products);

  final List<Product> products;
  final int? nextOffset;
  final AsyncValue<void> append;

  CatalogResults withAppend(AsyncValue<void> status) => CatalogResults(
    products: products,
    nextOffset: nextOffset,
    append: status,
  );
}

class CatalogController extends StateNotifier<CatalogState> {
  CatalogController(this._catalog)
    : super(const CatalogState(_allProducts, AsyncLoading())) {
    unawaited(_replace(_allProducts, _generation));
  }

  static const _pageSize = 10;
  static const _searchDelay = Duration(milliseconds: 400);

  final ProductCatalog _catalog;
  Timer? _debounce;
  int _generation = 0;

  void updateSearch(String input) {
    final CatalogFilter filter = (query: input.trim(), category: null);
    if (filter == state.filter) return;
    final generation = _begin(filter);
    if (filter.query.isEmpty) {
      unawaited(_replace(filter, generation));
      return;
    }
    _debounce = Timer(_searchDelay, () {
      unawaited(_replace(filter, generation));
    });
  }

  void selectCategory(String? slug) {
    final filter = (query: '', category: slug);
    if (filter == state.filter) return;
    unawaited(_replace(filter, _begin(filter)));
  }

  //added sleect sort algorthm
  void selectSort(CatalogSort sort) {
    if (sort == state.sort) return;
    final current = state.results.asData?.value;
    if (current == null) {
      state = CatalogState(state.filter, state.results, sort: sort);
      return;
    }
    state = CatalogState(
      state.filter,
      AsyncData(
        CatalogResults(
          products: _sortProducts(current.products, sort),
          nextOffset: current.nextOffset,
          append: current.append,
        ),
      ),
      sort: sort,
    );
  }

  //added helper sort product
  List<Product> _sortProducts(Iterable<Product> products, CatalogSort sort) {
    final sorted = products.toList();
    switch (sort) {
      case CatalogSort.none:
        return sorted;
      case CatalogSort.priceLowToHigh:
        sorted.sort((a, b) {
          final cmp = a.unitPriceCents.compareTo(b.unitPriceCents);
          return cmp != 0 ? cmp : a.id.compareTo(b.id);
        });
      case CatalogSort.priceHighToLow:
        sorted.sort((a, b) {
          final cmp = b.unitPriceCents.compareTo(a.unitPriceCents);
          return cmp != 0 ? cmp : a.id.compareTo(b.id);
        });
      case CatalogSort.ratingHighToLow:
        sorted.sort((a, b) {
          final cmp = b.rating.compareTo(a.rating);
          return cmp != 0 ? cmp : a.id.compareTo(b.id);
        });
    }
    return sorted;
  }
  
  Future<void> refresh() async {
    if (_debounce?.isActive ?? false) return;
    final filter = state.filter;
    await _replace(filter, _begin(filter));
  }

  Future<void> loadMore({bool retry = false}) async {
    final current = state.results.asData?.value;
    final offset = current?.nextOffset;
    if (current == null || offset == null || current.append.isLoading) return;
    if (current.append.hasError && !retry) return;

    final filter = state.filter;
    final generation = _generation;
    state = CatalogState(
      filter,
      AsyncData(current.withAppend(const AsyncLoading())),
    );
    try {
      final page = await _fetch(filter, offset);
      if (!_isCurrent(generation)) return;
      state = CatalogState(filter, AsyncData(_combine(current.products, page)));
    } catch (error, stack) {
      if (!_isCurrent(generation)) return;
      state = CatalogState(
        filter,
        AsyncData(current.withAppend(AsyncError(error, stack))),
      );
    }
  }

  int _begin(CatalogFilter filter) {
    _debounce?.cancel();
    // Invalidate in-flight requests immediately, including during the debounce.
    final generation = ++_generation;
    state = CatalogState(filter, const AsyncLoading());
    return generation;
  }

  Future<void> _replace(CatalogFilter filter, int generation) async {
    try {
      final page = await _fetch(filter, 0);
      if (!_isCurrent(generation)) return;
      state = CatalogState(filter, AsyncData(_combine(const [], page)));
    } catch (error, stack) {
      if (!_isCurrent(generation)) return;
      state = CatalogState(filter, AsyncError(error, stack));
    }
  }

  Future<ProductPage> _fetch(CatalogFilter filter, int offset) =>
      _catalog.fetchProducts(
        offset: offset,
        limit: _pageSize,
        query: filter.query,
        category: filter.category,
      );

  CatalogResults _combine(List<Product> existing, ProductPage page) {
    final unique = <int, Product>{
      for (final product in existing) product.id: product,
    };
    for (final product in page.products) {
      unique.putIfAbsent(product.id, () => product);
    }
    // The server counts every row even when duplicate IDs are omitted from the grid.
    final consumed = page.offset + page.products.length;
    final hasMore = page.products.isNotEmpty && consumed < page.total;
    return CatalogResults(
      products: unique.values,
      nextOffset: hasMore ? consumed : null,
    );
  }

  bool _isCurrent(int generation) => mounted && generation == _generation;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
