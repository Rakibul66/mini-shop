import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/cart.dart';

class PreferencesCartStore implements CartStore {
  static const _key = 'mini_shop.cart';

  @override
  Future<Cart> load() async {
    final encoded = await SharedPreferencesAsync().getString(_key);
    return encoded == null ? Cart() : decodeCart(encoded);
  }

  @override
  Future<void> save(Cart cart) async {
    await SharedPreferencesAsync().setString(_key, encodeCart(cart));
  }
}

String encodeCart(Cart cart) => jsonEncode({
  'version': 1,
  'items': [
    for (final line in cart.lines)
      {
        'id': line.product.id,
        'title': line.product.title,
        'unitPriceCents': line.product.unitPriceCents,
        'stock': line.product.stock,
        'quantity': line.quantity,
      },
  ],
});

Cart decodeCart(String encoded) {
  final Object? decoded;
  try {
    decoded = jsonDecode(encoded);
  } on FormatException {
    return Cart();
  }

  if (decoded case {'version': final int version} when version != 1) {
    // Preserve a snapshot written by a newer app until it can be read again.
    throw const FormatException('Unsupported cart version');
  }

  if (decoded case {'version': 1, 'items': final List<Object?> items}) {
    final restored = <int, CartLine>{};
    for (final item in items) {
      if (item
          case {
            'id': final int id,
            'title': final String title,
            'unitPriceCents': final int cents,
            'stock': final int stock,
            'quantity': final int quantity,
          }
          when id > 0 &&
              title.trim().isNotEmpty &&
              cents >= 0 &&
              quantity > 0 &&
              quantity <= stock) {
        restored.putIfAbsent(
          id,
          () => CartLine(
            product: CartProduct(
              id: id,
              title: title,
              unitPriceCents: cents,
              stock: stock,
            ),
            quantity: quantity,
          ),
        );
      }
    }
    return Cart(restored.values);
  }
  return Cart();
}
