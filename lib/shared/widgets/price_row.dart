import 'package:material_ui/material_ui.dart';

import '../../core/formatting/usd.dart';
import '../../core/theme/shop_theme.dart';

class PriceRow extends StatelessWidget {
  const PriceRow({
    super.key,
    required this.label,
    required this.amountCents,
    this.emphasized = false,
  });

  final String label;
  final int amountCents;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = emphasized ? textTheme.titleMedium : textTheme.bodyMedium;
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        const SizedBox(width: ShopSpacing.small),
        Flexible(
          child: Text(
            formatUsdCents(amountCents),
            textAlign: TextAlign.end,
            style: style,
          ),
        ),
      ],
    );
  }
}
