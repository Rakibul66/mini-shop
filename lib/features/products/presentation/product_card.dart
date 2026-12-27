import 'package:material_ui/material_ui.dart';
import 'package:minishop/features/products/presentation/low_stock_tag.dart';

import '../../../core/formatting/usd.dart';
import '../../../core/theme/shop_theme.dart';
import '../../../shared/widgets/app_card.dart';
import '../domain/product_catalog.dart';
import 'product_image.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(ShopSpacing.small),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: double.infinity,
                  child: ProductImageHero(
                    productId: product.id,
                    thumbnail: product.thumbnail,
                    child: ProductImage(url: product.thumbnail),
                  ),
                ),
                if (product.stock != null && product.stock! < 10)
                  const Positioned(
                    top: 4,
                    left: 4,
                    child: LowStockTag(),
                  ),
              ],
            ),
          ),
          const SizedBox(height: ShopSpacing.small),
          Text(
            product.title,
            style: theme.textTheme.titleSmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            formatUsdCents(product.unitPriceCents),
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            '★ ${product.rating.toStringAsFixed(1)}',
            semanticsLabel:
                'Rating ${product.rating.toStringAsFixed(1)} out of 5',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
