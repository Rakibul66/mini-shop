import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/shop_theme.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/price_row.dart';
import '../../cart/domain/cart.dart';
import '../../cart/presentation/cart_controller.dart';

class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({super.key});

  Future<void> _placeOrder(BuildContext context, WidgetRef ref) async {
    final placed = await ref.read(cartControllerProvider.notifier).placeOrder();
    if (!context.mounted || !placed) return;
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const _OrderSuccessScreen()),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cartControllerProvider);
    final cart = state.cart.asData?.value;
    final totals = cart == null || cart.isEmpty ? null : CheckoutTotals(cart);
    return PopScope(
      canPop: !state.isSaving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(ShopSpacing.medium),
            children: [
              if (totals == null)
                const Text('Your cart is empty.')
              else
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PriceRow(
                        label: 'Subtotal',
                        amountCents: totals.subtotalCents,
                      ),
                      const SizedBox(height: ShopSpacing.small),
                      PriceRow(
                        label: 'Delivery',
                        amountCents: totals.deliveryCents,
                      ),
                      const Divider(height: ShopSpacing.large),
                      PriceRow(
                        label: 'Total',
                        amountCents: totals.totalCents,
                        emphasized: true,
                      ),
                      if (state.saveFailed) ...[
                        const SizedBox(height: ShopSpacing.medium),
                        Text(
                          'Could not save your cart. Try again.',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: ShopSpacing.large),
                      AppButton(
                        label: 'Place Order',
                        isLoading: state.isSaving,
                        onPressed: () => _placeOrder(context, ref),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderSuccessScreen extends StatelessWidget {
  const _OrderSuccessScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Order confirmation')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(ShopSpacing.large),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: theme.colorScheme.primary,
                  size: 48,
                ),
                const SizedBox(height: ShopSpacing.medium),
                Text('Order placed', style: theme.textTheme.headlineSmall),
                const SizedBox(height: ShopSpacing.large),
                AppButton(
                  label: 'Back to shop',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
