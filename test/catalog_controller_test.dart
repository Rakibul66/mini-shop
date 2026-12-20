import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minishop/features/products/domain/product_catalog.dart';
import 'package:minishop/features/products/presentation/catalog_controller.dart';

import 'support/controlled_catalog.dart';

void main() {
  testWidgets(
    'Search waits 400 ms after the last edit and ignores old results',
    (tester) async {
      final api = ControlledCatalog();
      final controller = CatalogController(api);
      addTearDown(controller.dispose);

      controller.updateSearch(' phone ');
      await tester.pump(const Duration(milliseconds: 399));
      expect(api.requests, hasLength(1));

      controller.updateSearch('phone case');
      await tester.pump(const Duration(milliseconds: 399));
      expect(api.requests, hasLength(1));
      await tester.pump(const Duration(milliseconds: 1));
      expect(api.requests.last.query, 'phone case');

      api.requests.first.complete([1]);
      await tester.pump();
      expect(controller.state.results.isLoading, isTrue);

      controller.selectCategory('beauty');
      expect(api.requests.last.category, 'beauty');
      expect(api.requests.last.query, isEmpty);
      api.requests.last.complete([42]);
      api.requests[1].result.completeError(CatalogFailure.offline);
      await tester.pump();
      expect(controller.state.results.requireValue.products.single.id, 42);

      final refreshed = controller.refresh();
      expect(api.requests.last.category, 'beauty');
      expect(api.requests.last.offset, 0);
      api.requests.last.complete([]);
      await refreshed;
      expect(controller.state.results.requireValue.products, isEmpty);
    },
  );

  testWidgets(
    'Append retries the same offset, deduplicates and stops at total',
    (tester) async {
      final api = ControlledCatalog();
      final controller = CatalogController(api);
      addTearDown(controller.dispose);
      expect(api.requests.single.limit, 10);
      api.requests.single.complete(
        List.generate(10, (index) => index + 1),
        total: 22,
      );
      await tester.pump();

      final failed = controller.loadMore();
      await controller.loadMore();
      expect(api.requests.map((request) => request.offset), [0, 10]);
      api.requests.last.result.completeError(CatalogFailure.offline);
      await failed;
      expect(controller.state.results.requireValue.products, hasLength(10));
      expect(
        controller.state.results.requireValue.append.error,
        CatalogFailure.offline,
      );
      await controller.loadMore();
      expect(api.requests, hasLength(2));

      final retried = controller.loadMore(retry: true);
      expect(api.requests.last.offset, 10);
      api.requests.last.complete(
        List.generate(10, (index) => index + 10),
        total: 22,
      );
      await retried;
      expect(controller.state.results.requireValue.products, hasLength(19));

      final last = controller.loadMore();
      expect(api.requests.last.offset, 20);
      api.requests.last.complete([21, 22], total: 22);
      await last;
      expect(controller.state.results.requireValue.products, hasLength(21));
      expect(controller.state.results.requireValue.nextOffset, isNull);
      await controller.loadMore();
      expect(api.requests, hasLength(4));
    },
  );

  testWidgets('Refresh invalidates an already running append', (tester) async {
    final api = ControlledCatalog();
    final controller = CatalogController(api);
    addTearDown(controller.dispose);
    api.requests.single.complete([1], total: 2);
    await tester.pump();

    final append = controller.loadMore();
    final refresh = controller.refresh();
    api.requests.last.complete([3]);
    await refresh;
    api.requests[1].complete([2]);
    await append;

    expect(controller.state.results.requireValue.products.single.id, 3);
    expect(controller.state.results.requireValue.nextOffset, isNull);
  });
}
