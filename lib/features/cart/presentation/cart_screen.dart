import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/formatting/usd.dart';
import '../../../core/theme/shop_theme.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/price_row.dart';
import '../../checkout/presentation/checkout_screen.dart';
import '../domain/cart.dart';
import 'cart_controller.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cartControllerProvider);
    final controller = ref.read(cartControllerProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Your cart')),
      body: SafeArea(
        child: state.cart.when(
          loading: () => const Center(
            child: CircularProgressIndicator(semanticsLabel: 'Loading cart'),
          ),
          error: (error, stack) => ListView(
            padding: const EdgeInsets.all(ShopSpacing.large),
            children: [
              const Text('Could not restore your cart.'),
              const SizedBox(height: ShopSpacing.medium),
              AppButton(label: 'Retry', onPressed: controller.retryRestore),
            ],
          ),
          data: (cart) => ListView(
            padding: const EdgeInsets.all(ShopSpacing.medium),
            children: [
              if (cart.isEmpty) ...[
                const Text('Your cart is empty.'),
                const SizedBox(height: ShopSpacing.medium),
                AppButton(
                  label: 'Back to shop',
                  onPressed: () =>
                      Navigator.of(context).popUntil((route) => route.isFirst),
                ),
              ] else ...[
                if (state.saveFailed) ...[
                  Text(
                    'Could not save your cart. Try again.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: ShopSpacing.medium),
                ],
                for (final line in cart.lines) ...[
                  _CartItemTile(
                    key: ValueKey(line.product.id),
                    line: line,
                    onDecrease: state.isSaving || line.quantity <= 1
                        ? null
                        : () => controller.changeQuantity(line.product.id, -1),
                    onIncrease:
                        state.isSaving || line.quantity >= line.product.stock
                        ? null
                        : () => controller.changeQuantity(line.product.id, 1),
                    onRemove: state.isSaving
                        ? null
                        : () => controller.remove(line.product.id),
                  ),
                  const SizedBox(height: ShopSpacing.small),
                ],
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PriceRow(
                        label: 'Grand total',
                        amountCents: cart.subtotalCents,
                        emphasized: true,
                      ),
                      const SizedBox(height: ShopSpacing.medium),
                      AppButton(
                        label: 'Checkout',
                        onPressed: state.isSaving
                            ? null
                            : () => Navigator.of(context).push<void>(
                                MaterialPageRoute<void>(
                                  builder: (_) => const CheckoutScreen(),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CartItemTile extends StatelessWidget {
  const _CartItemTile({
    super.key,
    required this.line,
    required this.onDecrease,
    required this.onIncrease,
    required this.onRemove,
  });

  final CartLine line;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final product = line.product;
    return AppCard(
      padding: const EdgeInsets.all(ShopSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(product.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: ShopSpacing.small),
          Text('${formatUsdCents(product.unitPriceCents)} each'),
          const SizedBox(height: ShopSpacing.small),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(
                tooltip: 'Decrease ${product.title} quantity',
                onPressed: onDecrease,
                icon: const Icon(Icons.remove),
              ),
              Text(
                '${line.quantity}',
                semanticsLabel: 'Quantity ${line.quantity}',
              ),
              IconButton(
                tooltip: 'Increase ${product.title} quantity',
                onPressed: onIncrease,
                icon: const Icon(Icons.add),
              ),
              TextButton(onPressed: onRemove, child: const Text('Remove')),
            ],
          ),
          PriceRow(label: 'Line total', amountCents: line.totalCents),
        ],
      ),
    );
  }
}
