import 'dart:async';

import 'package:minishop/features/cart/domain/cart.dart';

class MemoryCartStore implements CartStore {
  MemoryCartStore({Cart? initial}) : saved = initial ?? Cart();

  Cart saved;
  Completer<void>? nextLoad;
  Completer<void>? nextSave;
  int saveAttempts = 0;

  @override
  Future<Cart> load() async {
    final gate = nextLoad;
    nextLoad = null;
    if (gate != null) await gate.future;
    return saved;
  }

  @override
  Future<void> save(Cart cart) async {
    saveAttempts++;
    final gate = nextSave;
    nextSave = null;
    if (gate != null) await gate.future;
    saved = cart;
  }
}
