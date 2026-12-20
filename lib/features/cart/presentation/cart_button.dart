import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'cart_controller.dart';
import 'cart_screen.dart';

class CartButton extends ConsumerWidget {
  const CartButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = ref.watch(
      cartControllerProvider.select(
        (state) => state.cart.asData?.value.totalQuantity ?? 0,
      ),
    );
    void openCart() {
      Navigator.of(
        context,
      ).push<void>(MaterialPageRoute<void>(builder: (_) => const CartScreen()));
    }

    final label = switch (quantity) {
      0 => 'View cart',
      1 => 'View cart, 1 item',
      _ => 'View cart, $quantity items',
    };
    return Semantics(
      label: label,
      button: true,
      onTap: openCart,
      excludeSemantics: true,
      child: IconButton(
        tooltip: 'View cart',
        onPressed: openCart,
        icon: Badge(
          isLabelVisible: quantity > 0,
          label: Text('$quantity'),
          child: const Icon(Icons.shopping_bag_outlined),
        ),
      ),
    );
  }
}
