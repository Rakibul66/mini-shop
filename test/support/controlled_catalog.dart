import 'dart:async';

import 'package:minishop/features/products/domain/product_catalog.dart';

class ProductRequest {
  ProductRequest({
    required this.offset,
    required this.limit,
    required this.query,
    required this.category,
  });

  final int offset;
  final int limit;
  final String query;
  final String? category;
  final result = Completer<ProductPage>();

  void complete(Iterable<int> ids, {int? total}) {
    final products = [
      for (final id in ids)
        Product(id: id, title: 'Product $id', price: 12.5, rating: 4.5),
    ];
    result.complete(
      ProductPage(
        products: products,
        total: total ?? offset + products.length,
        offset: offset,
      ),
    );
  }
}

class ControlledCatalog implements ProductCatalog {
  final requests = <ProductRequest>[];
  final detailRequests = <({int id, Completer<ProductDetails> result})>[];

  @override
  Future<ProductDetails> fetchProductDetails(int id) {
    final result = Completer<ProductDetails>();
    detailRequests.add((id: id, result: result));
    return result.future;
  }

  @override
  Future<ProductPage> fetchProducts({
    required int offset,
    required int limit,
    String query = '',
    String? category,
  }) {
    final request = ProductRequest(
      offset: offset,
      limit: limit,
      query: query,
      category: category,
    );
    requests.add(request);
    return request.result.future;
  }

  @override
  Future<List<ProductCategory>> fetchCategories() async {
    return const [ProductCategory(slug: 'beauty', name: 'Beauty')];
  }
}
