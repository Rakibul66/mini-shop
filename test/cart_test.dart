import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minishop/features/cart/data/preferences_cart_store.dart';
import 'package:minishop/features/cart/domain/cart.dart';
import 'package:minishop/features/cart/presentation/cart_controller.dart';

import 'support/memory_cart_store.dart';

const _mug = CartProduct(
  id: 42,
  title: 'Travel mug',
  unitPriceCents: 850,
  stock: 2,
);
const _pen = CartProduct(id: 43, title: 'Pen', unitPriceCents: 99, stock: 1);

void main() {
  test(
    'Merges product IDs and totals exact unit cents within stock limits',
    () {
      final single = Cart().add(_mug);
      final cart = single.add(_mug).add(_pen);

      expect(single.totalQuantity, 1);
      expect(cart.lines, hasLength(2));
      expect(cart.totalQuantity, 3);
      expect(cart.lines.first.totalCents, 1700);
      expect(cart.subtotalCents, 1799);
      expect(cart.add(_mug), same(cart));
      expect(cart.setQuantity(_mug.id, 3), same(cart));
      expect(cart.setQuantity(_mug.id, 0), same(cart));
      expect(cart.setQuantity(_mug.id, 1).subtotalCents, 949);
      expect(cart.remove(_mug.id).subtotalCents, 99);
      expect(CheckoutTotals(cart).deliveryCents, 500);
      expect(CheckoutTotals(cart).totalCents, 2299);
      expect(CheckoutTotals(Cart()).totalCents, 0);
    },
  );

  test('Round-trips the versioned snapshot and recovers corrupt data', () {
    final saved = Cart().add(_mug).add(_mug).add(_pen);
    final restored = decodeCart(encodeCart(saved));
    expect(restored.totalQuantity, 3);
    expect(restored.subtotalCents, 1799);
    expect(restored.lines.first.product.title, 'Travel mug');
    expect(restored.lines.first.product.stock, 2);
    expect(decodeCart('{bad JSON').isEmpty, isTrue);
    final partial = decodeCart('''
      {"version":1,"items":[
        {"id":42,"title":"Travel mug","unitPriceCents":850,"stock":2,"quantity":2},
        {"id":42,"title":"Duplicate","unitPriceCents":1,"stock":2,"quantity":1},
        {"id":43,"title":"Over stock","unitPriceCents":25,"stock":1,"quantity":3}
      ]}
    ''');
    expect(partial.lines.single.product.title, 'Travel mug');
    expect(partial.totalQuantity, 2);
    expect(() => decodeCart('{"version":2,"items":[]}'), throwsFormatException);
  });

  test(
    'Waits for restore, retries a failed read, and restores saved changes',
    () async {
      final read = Completer<void>();
      final store = MemoryCartStore(initial: Cart().add(_mug))..nextLoad = read;
      final cart = CartController(store);
      addTearDown(cart.dispose);

      expect(cart.state.cart.isLoading, isTrue);
      expect(await cart.add(_mug), isFalse);
      read.completeError(StateError('Read failed'));
      await Future<void>.delayed(Duration.zero);
      expect(cart.state.cart.hasError, isTrue);

      await cart.retryRestore();
      expect(cart.state.cart.requireValue.totalQuantity, 1);
      expect(await cart.add(_mug), isTrue);

      final restarted = CartController(store);
      addTearDown(restarted.dispose);
      await Future<void>.delayed(Duration.zero);
      expect(restarted.state.cart.requireValue.totalQuantity, 2);
      expect(restarted.state.cart.requireValue.subtotalCents, 1700);
    },
  );

  test(
    'Serializes mutations and keeps cart data when saving or clearing fails',
    () async {
      final store = MemoryCartStore(initial: Cart().add(_mug));
      final controller = CartController(store);
      addTearDown(controller.dispose);
      await Future<void>.delayed(Duration.zero);

      final failedSave = Completer<void>();
      store.nextSave = failedSave;
      final increment = controller.changeQuantity(_mug.id, 1);
      expect(controller.state.isSaving, isTrue);
      expect(controller.state.cart.requireValue.totalQuantity, 1);
      expect(await controller.remove(_mug.id), isFalse);
      expect(await controller.placeOrder(), isFalse);
      failedSave.completeError(StateError('Write failed'));

      expect(await increment, isFalse);
      expect(controller.state.saveFailed, isTrue);
      expect(controller.state.cart.requireValue.totalQuantity, 1);
      expect(store.saved.totalQuantity, 1);

      final failedClear = Completer<void>();
      store.nextSave = failedClear;
      final order = controller.placeOrder();
      expect(controller.state.cart.requireValue.totalQuantity, 1);
      expect(await controller.placeOrder(), isFalse);
      failedClear.completeError(StateError('Clear failed'));

      expect(await order, isFalse);
      expect(store.saved.totalQuantity, 1);
      expect(controller.state.saveFailed, isTrue);
      expect(await controller.placeOrder(), isTrue);
      expect(store.saveAttempts, 3);
      expect(controller.state.cart.requireValue.isEmpty, isTrue);
      expect(store.saved.isEmpty, isTrue);
    },
  );
}
