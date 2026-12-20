import 'package:material_ui/material_ui.dart';

import '../../../core/theme/shop_theme.dart';
import '../../../shared/widgets/app_button.dart';
import '../domain/product_catalog.dart';

class ProductLoadError extends StatelessWidget {
  const ProductLoadError({
    super.key,
    required this.error,
    required this.onRetry,
    this.fallbackMessage = 'Products could not be loaded.',
  });

  final Object? error;
  final VoidCallback onRetry;
  final String fallbackMessage;

  @override
  Widget build(BuildContext context) {
    final message = switch (error) {
      CatalogFailure.offline =>
        'No internet connection. Check your connection and retry.',
      CatalogFailure.timeout => 'The request timed out. Try again.',
      _ => fallbackMessage,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: ShopSpacing.small),
        AppButton(label: 'Retry', onPressed: onRetry),
      ],
    );
  }
}
