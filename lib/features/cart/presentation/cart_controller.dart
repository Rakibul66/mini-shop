import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/preferences_cart_store.dart';
import '../domain/cart.dart';

final cartStoreProvider = Provider<CartStore>((ref) => PreferencesCartStore());

final cartControllerProvider = StateNotifierProvider<CartController, CartState>(
  (ref) => CartController(ref.watch(cartStoreProvider)),
);

class CartState {
  const CartState(this.cart, {this.isSaving = false, this.saveFailed = false});

  final AsyncValue<Cart> cart;
  final bool isSaving;
  final bool saveFailed;
}

class CartController extends StateNotifier<CartState> {
  CartController(this._store) : super(const CartState(AsyncLoading())) {
    unawaited(_restore());
  }

  final CartStore _store;

  Future<void> retryRestore() async {
    if (state.cart.hasError) await _restore();
  }

  Future<void> _restore() async {
    state = const CartState(AsyncLoading());
    final restored = await AsyncValue.guard(_store.load);
    if (mounted) state = CartState(restored);
  }

  Future<bool> add(CartProduct product) => _edit((cart) => cart.add(product));

  Future<bool> changeQuantity(int id, int delta) =>
      _edit((cart) => cart.setQuantity(id, cart.quantityFor(id) + delta));

  Future<bool> remove(int id) => _edit((cart) => cart.remove(id));

  Future<bool> _edit(Cart Function(Cart) change) async {
    final current = state.cart.asData?.value;
    if (current == null || state.isSaving) return false;
    final next = change(current);
    if (identical(next, current)) return false;
    return _save(current, next);
  }

  Future<bool> placeOrder() async {
    final current = state.cart.asData?.value;
    if (current == null || current.isEmpty || state.isSaving) return false;
    return _save(current, Cart());
  }

  Future<bool> _save(Cart previous, Cart next) async {
    // Hold the write lock before awaiting storage. Publish the change only after
    // it is saved, so failed writes keep both the visible cart and checkout intact.
    state = CartState(AsyncData(previous), isSaving: true);
    try {
      await _store.save(next);
    } catch (_) {
      if (mounted) state = CartState(AsyncData(previous), saveFailed: true);
      return false;
    }
    if (!mounted) return false;
    state = CartState(AsyncData(next));
    return true;
  }
}
