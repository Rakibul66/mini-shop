import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minishop/features/products/data/dummy_json_catalog.dart';
import 'package:minishop/features/products/domain/product_catalog.dart';

void main() {
  test(
    'Requests the correct endpoints and parses the page and categories',
    () async {
      final requests = <RequestOptions>[];
      final dio = Dio(BaseOptions(baseUrl: 'https://dummyjson.com'));
      addTearDown(dio.close);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            requests.add(request);
            final body = request.path.endsWith('/categories')
                ? [
                    {
                      'slug': 'mobile-accessories',
                      'name': 'Mobile Accessories',
                    },
                    'skin-care',
                    null,
                  ]
                : {
                    'products': [
                      {'id': 42, 'title': 'Phone', 'price': 399, 'rating': 4.5},
                    ],
                    'total': 21,
                    'skip': request.queryParameters['skip'],
                  };
            handler.resolve(Response(requestOptions: request, data: body));
          },
        ),
      );
      final catalog = DummyJsonCatalog(dio);

      final page = await catalog.fetchProducts(offset: 10, limit: 10);
      await catalog.fetchProducts(
        offset: 10,
        limit: 10,
        query: 'phone & cable',
      );
      await catalog.fetchProducts(offset: 0, limit: 10, category: 'groceries');
      final categories = await catalog.fetchCategories();

      expect(requests.map((request) => request.path), [
        '/products',
        '/products/search',
        '/products/category/groceries',
        '/products/categories',
      ]);
      expect(requests[1].uri.queryParameters, {
        'q': 'phone & cable',
        'limit': '10',
        'skip': '10',
      });
      expect(page.offset, 10);
      expect(page.total, 21);
      expect(page.products.single.price, 399.0);
      expect(page.products.single.thumbnail, isNull);
      expect(categories.map((category) => category.name), [
        'Mobile Accessories',
        'Skin Care',
      ]);
    },
  );

  test('Maps a failed connection to the offline state', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://dummyjson.com'));
    addTearDown(dio.close);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) => handler.reject(
          DioException.connectionError(requestOptions: request, reason: 'test'),
        ),
      ),
    );
    await expectLater(
      DummyJsonCatalog(dio).fetchProducts(offset: 0, limit: 10),
      throwsA(CatalogFailure.offline),
    );
  });
}
