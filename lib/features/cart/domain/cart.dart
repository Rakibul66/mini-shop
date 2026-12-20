class CartProduct {
  const CartProduct({
    required this.id,
    required this.title,
    required this.unitPriceCents,
    required this.stock,
  });

  final int id;
  final String title;
  final int unitPriceCents;
  final int stock;
}

class CartLine {
  const CartLine({required this.product, required this.quantity});

  final CartProduct product;
  final int quantity;

  int get totalCents => product.unitPriceCents * quantity;
}

class Cart {
  Cart([Iterable<CartLine> lines = const []])
    : _lines = Map.unmodifiable({
        for (final line in lines) line.product.id: line,
      });

  final Map<int, CartLine> _lines;

  Iterable<CartLine> get lines => _lines.values;
  bool get isEmpty => _lines.isEmpty;
  int get totalQuantity =>
      lines.fold(0, (total, line) => total + line.quantity);
  int get subtotalCents =>
      lines.fold(0, (total, line) => total + line.totalCents);
  int quantityFor(int id) => _lines[id]?.quantity ?? 0;

  Cart add(CartProduct product) {
    final quantity = quantityFor(product.id) + 1;
    if (quantity > product.stock) return this;
    return _replace(CartLine(product: product, quantity: quantity));
  }

  Cart setQuantity(int id, int quantity) {
    final line = _lines[id];
    if (line == null ||
        quantity == line.quantity ||
        quantity < 1 ||
        quantity > line.product.stock) {
      return this;
    }
    return _replace(CartLine(product: line.product, quantity: quantity));
  }

  Cart remove(int id) {
    if (!_lines.containsKey(id)) return this;
    return Cart(lines.where((line) => line.product.id != id));
  }

  Cart _replace(CartLine line) {
    final updated = {..._lines, line.product.id: line};
    return Cart(updated.values);
  }
}

class CheckoutTotals {
  CheckoutTotals(Cart cart)
    : subtotalCents = cart.subtotalCents,
      deliveryCents = cart.isEmpty ? 0 : 500;

  final int subtotalCents;
  final int deliveryCents;
  int get totalCents => subtotalCents + deliveryCents;
}

abstract interface class CartStore {
  Future<Cart> load();
  Future<void> save(Cart cart);
}
