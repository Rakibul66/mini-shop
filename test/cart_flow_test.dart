import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:minishop/app/mini_shop_app.dart';
import 'package:minishop/features/cart/presentation/cart_controller.dart';
import 'package:minishop/features/products/domain/product_catalog.dart';
import 'package:minishop/features/products/presentation/catalog_controller.dart';

import 'support/controlled_catalog.dart';
import 'support/memory_cart_store.dart';

void main() {
  testWidgets(
    'Adds items, updates the badge, and waits for persisted checkout',
    (tester) async {
      final api = ControlledCatalog();
      final store = MemoryCartStore();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            productCatalogProvider.overrideWithValue(api),
            cartStoreProvider.overrideWithValue(store),
          ],
          child: const MiniShopApp(),
        ),
      );
      api.requests.single.complete([42]);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Product 42'));
      await tester.pump();
      api.detailRequests.single.result.complete(
        ProductDetails(
          product: const Product(
            id: 42,
            title: 'Travel mug',
            price: 10,
            rating: 4,
            discountPercentage: 15,
          ),
          description: 'Insulated mug.',
          stock: 2,
          images: const [],
        ),
      );
      await tester.pumpAndSettle();

      Future<void> pressButton(String label) async {
        final button = find.widgetWithText(FilledButton, label);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      await pressButton('Add to cart');
      expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isTrue);
      expect(find.text('1'), findsOneWidget);
      expect(find.bySemanticsLabel('View cart, 1 item'), findsOneWidget);

      await tester.tap(find.byTooltip('View cart'));
      await tester.pumpAndSettle();
      expect(find.text('\$8.50 each'), findsOneWidget);
      final decrease = find.widgetWithIcon(IconButton, Icons.remove);
      final increase = find.widgetWithIcon(IconButton, Icons.add);
      expect(tester.widget<IconButton>(decrease).onPressed, isNull);
      await tester.tap(increase);
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(increase).onPressed, isNull);
      expect(find.text('\$17.00'), findsNWidgets(2));

      await tester.tap(decrease);
      await tester.pumpAndSettle();
      expect(find.text('\$8.50'), findsNWidgets(2));

      await pressButton('Checkout');
      expect(find.text('\$8.50'), findsOneWidget);
      expect(find.text('\$5.00'), findsOneWidget);
      expect(find.text('\$13.50'), findsOneWidget);

      final failure = Completer<void>();
      store.nextSave = failure;
      final placeOrder = find.widgetWithText(FilledButton, 'Place Order');
      await tester.tap(placeOrder);
      await tester.pump();
      expect(find.text('Order placed'), findsNothing);
      expect(tester.widget<FilledButton>(placeOrder).onPressed, isNull);
      expect(store.saved.totalQuantity, 1);
      failure.completeError(StateError('Storage unavailable'));
      await tester.pumpAndSettle();
      expect(find.text('Could not save your cart. Try again.'), findsOneWidget);

      await pressButton('Place Order');
      expect(find.text('Order placed'), findsOneWidget);
      expect(store.saved.isEmpty, isTrue);

      await pressButton('Back to shop');
      expect(find.text('Mini Shop'), findsOneWidget);
      expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);

      await tester.tap(find.byTooltip('View cart'));
      await tester.pumpAndSettle();
      expect(find.text('Your cart is empty.'), findsOneWidget);
    },
  );
}
