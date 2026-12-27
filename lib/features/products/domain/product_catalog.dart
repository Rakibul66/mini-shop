class Product {
  const Product({
    required this.id,
    required this.title,
    required this.price,
    required this.rating,
    this.discountPercentage = 0,
    this.thumbnail,
    this.stock,
  });

  final int id;
  final String title;
  final double price;
  final double rating;
  final double discountPercentage;
  final String? thumbnail;
  final int? stock; //added stock


  int get originalPriceCents => (price * 100).round();

  // Round the discounted unit price once so the cart can multiply exact cents.
  int get unitPriceCents =>
      (originalPriceCents * (100 - discountPercentage) / 100).round();
}

class ProductDetails {
  ProductDetails({
    required this.product,
    required this.description,
    required this.stock,
    required Iterable<String> images,
    this.brand,
  }) : images = List.unmodifiable(images);

  final Product product;
  final String? brand;
  final String description;
  final int stock;
  final List<String> images;
}

class ProductCategory {
  const ProductCategory({required this.slug, required this.name});

  final String slug;
  final String name;
}

class ProductPage {
  const ProductPage({
    required this.products,
    required this.total,
    required this.offset,
  });

  final List<Product> products;
  final int total;
  final int offset;
}

enum CatalogFailure implements Exception { offline, timeout, unavailable }

abstract interface class ProductCatalog {
  Future<ProductPage> fetchProducts({
    required int offset,
    required int limit,
    String query = '',
    String? category,
  });

  Future<List<ProductCategory>> fetchCategories();

  Future<ProductDetails> fetchProductDetails(int id);
}
