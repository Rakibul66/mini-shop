import 'package:material_ui/material_ui.dart';

class LowStockTag extends StatelessWidget {
  const LowStockTag({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.error,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          'Low stock',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: colors.onError,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}