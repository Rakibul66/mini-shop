import 'package:dio/dio.dart';

import '../domain/product_catalog.dart';

class DummyJsonCatalog implements ProductCatalog {
  DummyJsonCatalog(this._dio);

  final Dio _dio;

  @override
  Future<ProductDetails> fetchProductDetails(int id) async {
    final json = await _get('/products/$id');
    if (json
        case {
          'id': final int responseId,
          'description': final String description,
          'stock': final int stock,
        }
        when responseId == id && stock >= 0) {
      final fields = json as Map;
      final product = _parseProduct(json);
      final images = switch (fields['images']) {
        final List items =>
          items
              .whereType<String>()
              .map((image) => image.trim())
              .where((image) => image.isNotEmpty)
              .toSet()
              .toList(),
        _ => <String>[],
      };
      final brand = fields['brand'];
      return ProductDetails(
        product: product,
        description: description,
        stock: stock,
        brand: brand is String && brand.trim().isNotEmpty ? brand.trim() : null,
        images: images.isEmpty && product.thumbnail != null
            ? [product.thumbnail!]
            : images,
      );
    }
    throw CatalogFailure.unavailable;
  }

  @override
  Future<ProductPage> fetchProducts({
    required int offset,
    required int limit,
    String query = '',
    String? category,
  }) async {
    final path = switch ((query, category)) { //search for products by category if category is provided, otherwise search by query or fetch all products
      ('', final String slug) =>
        '/products/category/${Uri.encodeComponent(slug)}',
      ('', null) => '/products',
      ('', final String slug) =>
        '/products/category/${Uri.encodeComponent(slug)}',
      ('', null) => '/products',
      _ => '/products/search',
    };
    final json = await _get(path, {
      'limit': limit,
      'skip': offset,
      if (query.isNotEmpty) 'q': query,
    });

    if (json
        case {
          'products': final List<dynamic> items,
          'total': final int total,
          'skip': final int skip,
        }
        when total >= 0 && skip == offset && items.length <= limit) {
      return ProductPage(
        products: items.map(_parseProduct).toList(growable: false),
        total: total,
        offset: skip,
      );
    }
    throw CatalogFailure.unavailable;
  }

  @override
  Future<List<ProductCategory>> fetchCategories() async {
    final json = await _get('/products/categories');
    if (json is! List) throw CatalogFailure.unavailable;

    final categories = <String, ProductCategory>{};
    for (final item in json) {
      final category = switch (item) {
        {'slug': final String slug, 'name': final String name}
            when slug.isNotEmpty && name.isNotEmpty =>
          ProductCategory(slug: slug, name: name),
        final String slug when slug.isNotEmpty => ProductCategory(
          slug: slug,
          name: slug
              .split('-')
              .where((word) => word.isNotEmpty)
              .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
              .join(' '),
        ),
        _ => null,
      };
      if (category != null && category.name.isNotEmpty) {
        categories[category.slug] = category;
      }
    }
    if (json.isNotEmpty && categories.isEmpty) throw CatalogFailure.unavailable;
    return categories.values.toList(growable: false);
  }

  Future<Object?> _get(String path, [Map<String, Object>? params]) async {
    try {
      final response = await _dio.get<Object?>(path, queryParameters: params);
      return response.data;
    } on DioException catch (error) {
      throw switch (error.type) {
        DioExceptionType.connectionError => CatalogFailure.offline,
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => CatalogFailure.timeout,
        _ => CatalogFailure.unavailable,
      };
    }
  }
}


Product _parseProduct(Object? json) {
  if (json
      case {
        'id': final int id,
        'title': final String title,
        'price': final num price,
        'rating': final num rating,
      }
      when price.isFinite &&
          price >= 0 &&
          rating.isFinite &&
          rating >= 0 &&
          rating <= 5 &&
          title.trim().isNotEmpty) {
    final fields = json as Map;
    final thumbnail = fields['thumbnail'];
    final discount = fields['discountPercentage'];
    final stock = fields['stock']; //added stock field
    return Product(
      id: id,
      title: title,
      price: price.toDouble(),
      rating: rating.toDouble(),
      discountPercentage: discount is num && discount >= 0 && discount <= 100
          ? discount.toDouble()
          : 0,
      thumbnail: thumbnail is String && thumbnail.isNotEmpty ? thumbnail : null,
      stock: stock is int && stock >= 0 ? stock : null,//stock assign
    );
  }
  throw CatalogFailure.unavailable;
}
