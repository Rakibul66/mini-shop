import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:minishop/app/mini_shop_app.dart';
import 'package:minishop/features/products/domain/product_catalog.dart';
import 'package:minishop/features/products/presentation/catalog_controller.dart';
import 'package:minishop/features/products/presentation/product_card.dart';

import 'support/controlled_catalog.dart';

void main() {
  testWidgets('Shows loading, grid, paging, retry, refresh and empty results', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 620));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = ControlledCatalog();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [productCatalogProvider.overrideWithValue(api)],
        child: const MiniShopApp(),
      ),
    );
    expect(find.bySemanticsLabel('Loading products'), findsOneWidget);
    api.requests.single.complete(
      List.generate(10, (index) => index + 1),
      total: 11,
    );
    await tester.pumpAndSettle();

    expect(find.text('Product 1'), findsOneWidget);
    expect(find.text('\$12.50'), findsWidgets);
    final rating = tester.widget<Text>(find.text('★ 4.5').first);
    expect(rating.semanticsLabel, 'Rating 4.5 out of 5');
    expect(
      tester.getTopLeft(find.byType(ProductCard).at(0)).dy,
      tester.getTopLeft(find.byType(ProductCard).at(1)).dy,
    );

    final list = find.byType(CustomScrollView);
    await tester.drag(list, const Offset(0, -1100));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(api.requests.last.offset, 10);
    api.requests.last.result.completeError(CatalogFailure.offline);
    await tester.pump();
    await tester.pump();
    final retry = find.widgetWithText(FilledButton, 'Retry');
    await tester.scrollUntilVisible(
      retry,
      180,
      scrollable: find
          .descendant(of: list, matching: find.byType(Scrollable))
          .first,
    );
    await tester.tap(retry);
    expect(api.requests.last.offset, 10);
    api.requests.last.complete([11]);
    await tester.pumpAndSettle();
    expect(api.requests, hasLength(3));

    final scrollable = tester.state<ScrollableState>(
      find.descendant(of: list, matching: find.byType(Scrollable)).first,
    );
    scrollable.position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.drag(list, const Offset(0, 380));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(api.requests, hasLength(4));
    expect(api.requests.last.offset, 0);
    api.requests.last.complete([]);
    await tester.pumpAndSettle();
    expect(find.text('No products found.'), findsOneWidget);
  });

  testWidgets(
    'Category chips clear search and recover from an offline first page',
    (tester) async {
      final api = ControlledCatalog();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [productCatalogProvider.overrideWithValue(api)],
          child: const MiniShopApp(),
        ),
      );
      api.requests.single.result.completeError(CatalogFailure.offline);
      await tester.pumpAndSettle();
      expect(find.textContaining('No internet connection'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
      api.requests.last.complete([1]);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'lipstick');
      await tester.pump(const Duration(milliseconds: 400));
      expect(api.requests.last.query, 'lipstick');

      await tester.tap(find.widgetWithText(ChoiceChip, 'Beauty'));
      expect(api.requests.last.category, 'beauty');
      expect(api.requests.last.query, isEmpty);
      api.requests.last.complete([2]);
      api.requests[2].complete([3]);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Beauty'))
            .selected,
        isTrue,
      );
      expect(find.text('Product 2'), findsOneWidget);
      expect(find.text('Product 3'), findsNothing);
    },
  );
}
