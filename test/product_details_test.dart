import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:minishop/app/mini_shop_app.dart';
import 'package:minishop/features/products/data/dummy_json_catalog.dart';
import 'package:minishop/features/products/domain/product_catalog.dart';
import 'package:minishop/features/products/presentation/catalog_controller.dart';
import 'package:minishop/features/products/presentation/product_image.dart';

import 'support/controlled_catalog.dart';
import 'support/test_image_provider.dart';

void main() {
  test(
    'Parses the selected product, discount and fallback thumbnail',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://dummyjson.com'));
      addTearDown(dio.close);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            expect(request.path, '/products/42');
            handler.resolve(
              Response(
                requestOptions: request,
                data: {
                  'id': 42,
                  'title': 'Travel mug',
                  'description': 'Insulated mug.',
                  'price': 19.99,
                  'discountPercentage': 50,
                  'stock': 5,
                  'rating': 4.25,
                  'images': [null, ' '],
                  'thumbnail': 'https://example.test/mug.png',
                },
              ),
            );
          },
        ),
      );
      final details = await DummyJsonCatalog(dio).fetchProductDetails(42);

      expect(details.brand, isNull);
      expect(details.stock, 5);
      expect(details.images, ['https://example.test/mug.png']);
      expect(details.product.originalPriceCents, 1999);
      expect(details.product.unitPriceCents, 1000);
    },
  );

  testWidgets(
    'Opens details, retries, swipes the gallery and returns to the grid',
    (tester) async {
      const product = Product(
        id: 42,
        title: 'Travel mug',
        price: 19.99,
        rating: 4.25,
        discountPercentage: 50,
        thumbnail: 'https://example.test/thumbnail.png',
      );
      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final api = ControlledCatalog();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            productCatalogProvider.overrideWithValue(api),
            productImageProvider.overrideWith(
              (ref, url) => TestImageProvider(failImmediately: true),
            ),
          ],
          child: const MiniShopApp(),
        ),
      );
      api.requests.single.result.complete(
        const ProductPage(products: [product], total: 1, offset: 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('\$10.00'), findsOneWidget);
      await tester.tap(find.text('Travel mug'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(api.detailRequests.single.id, 42);
      final hero = find.byWidgetPredicate(
        (widget) => widget is Hero && widget.tag == 'product-image-42',
        skipOffstage: false,
      );
      expect(hero, findsNWidgets(2));
      expect(find.bySemanticsLabel('Loading product details'), findsOneWidget);
      api.detailRequests.single.result.completeError(CatalogFailure.offline);
      await tester.pumpAndSettle();
      expect(find.textContaining('No internet connection'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
      await tester.pump();

      expect(api.detailRequests.map((request) => request.id), [42, 42]);
      expect(find.bySemanticsLabel('Loading product details'), findsOneWidget);
      api.detailRequests.last.result.complete(
        ProductDetails(
          product: product,
          description: 'Insulated mug.',
          stock: 5,
          images: [
            'https://example.test/first-broken.png',
            'https://example.test/second-broken.png',
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Travel mug'), findsOneWidget);
      expect(find.text('Brand unavailable'), findsOneWidget);
      expect(find.text('In stock: 5'), findsOneWidget);
      expect(find.text('Insulated mug.'), findsOneWidget);
      expect(find.text('\$10.00'), findsOneWidget);
      final original = tester.widget<Text>(find.text('\$19.99'));
      expect(original.style?.decoration, TextDecoration.lineThrough);
      expect(find.text('Image 1 of 2'), findsOneWidget);
      expect(find.byIcon(Icons.image_outlined), findsWidgets);

      await tester.drag(find.byType(PageView), const Offset(-280, 0));
      await tester.pumpAndSettle();
      expect(find.text('Image 2 of 2'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Travel mug'), findsOneWidget);
      expect(api.requests, hasLength(1));
    },
  );
}
