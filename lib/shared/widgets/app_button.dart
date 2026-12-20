import 'package:material_ui/material_ui.dart';

import '../../core/theme/shop_theme.dart';

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLoading) ...[
            const SizedBox.square(
              dimension: ShopSpacing.medium,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                semanticsLabel: 'In progress',
              ),
            ),
            const SizedBox(width: ShopSpacing.small),
          ],
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}
