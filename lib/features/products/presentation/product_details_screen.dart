import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/formatting/usd.dart';
import '../../../core/theme/shop_theme.dart';
import '../../../shared/widgets/app_button.dart';
import '../../cart/domain/cart.dart';
import '../../cart/presentation/cart_button.dart';
import '../../cart/presentation/cart_controller.dart';
import '../domain/product_catalog.dart';
import 'catalog_controller.dart';
import 'product_image.dart';
import 'product_load_error.dart';

final productDetailsProvider = FutureProvider.autoDispose
    .family<ProductDetails, int>(
      (ref, id) => ref.watch(productCatalogProvider).fetchProductDetails(id),
    );

class ProductDetailsScreen extends ConsumerWidget {
  const ProductDetailsScreen({super.key, required this.preview});

  final Product preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = productDetailsProvider(preview.id);
    final details = ref.watch(provider);
    final images =
        details.valueOrNull?.images ??
        [if (preview.thumbnail case final String thumbnail) thumbnail];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product details'),
        actions: const [
          CartButton(),
          SizedBox(width: ShopSpacing.small),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(ShopSpacing.medium),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ProductGallery(preview: preview, images: images),
                  const SizedBox(height: ShopSpacing.large),
                  details.when(
                    skipLoadingOnRefresh: false,
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Loading product details',
                      ),
                    ),
                    error: (error, stack) => ProductLoadError(
                      error: error,
                      fallbackMessage: 'Product details could not be loaded.',
                      onRetry: () => ref.invalidate(provider),
                    ),
                    data: (value) => _DetailsBody(details: value),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailsBody extends StatelessWidget {
  const _DetailsBody({required this.details});

  final ProductDetails details;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final product = details.product;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(product.title, style: theme.textTheme.headlineSmall),
        const SizedBox(height: ShopSpacing.small),
        Text(
          details.brand ?? 'Brand unavailable',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: ShopSpacing.medium),
        Wrap(
          spacing: ShopSpacing.medium,
          runSpacing: ShopSpacing.small,
          children: [
            Text(
              '★ ${product.rating.toStringAsFixed(1)}',
              semanticsLabel:
                  'Rating ${product.rating.toStringAsFixed(1)} out of 5',
            ),
            Text(
              details.stock == 0
                  ? 'Out of stock'
                  : 'In stock: ${details.stock}',
            ),
          ],
        ),
        const SizedBox(height: ShopSpacing.medium),
        _ProductPrice(product: product),
        const SizedBox(height: ShopSpacing.medium),
        _AddToCartButton(details: details),
        const SizedBox(height: ShopSpacing.large),
        Text('Description', style: theme.textTheme.titleMedium),
        const SizedBox(height: ShopSpacing.small),
        Text(details.description, style: theme.textTheme.bodyLarge),
      ],
    );
  }
}

class _AddToCartButton extends ConsumerWidget {
  const _AddToCartButton({required this.details});

  final ProductDetails details;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cartControllerProvider);
    final cart = state.cart.asData?.value;
    final product = details.product;
    final atLimit = (cart?.quantityFor(product.id) ?? 0) >= details.stock;
    final label = switch (state.cart) {
      AsyncLoading() => 'Loading cart',
      AsyncError() => 'Cart unavailable',
      _ when details.stock == 0 => 'Out of stock',
      _ when atLimit => 'Stock limit reached',
      _ => 'Add to cart',
    };
    return AppButton(
      label: label,
      onPressed: cart == null || state.isSaving || atLimit
          ? null
          : () async {
              final added = await ref
                  .read(cartControllerProvider.notifier)
                  .add(
                    CartProduct(
                      id: product.id,
                      title: product.title,
                      unitPriceCents: product.unitPriceCents,
                      stock: details.stock,
                    ),
                  );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      added
                          ? 'Added to cart'
                          : 'Could not add item to your cart.',
                    ),
                  ),
                );
            },
    );
  }
}

class _ProductPrice extends StatelessWidget {
  const _ProductPrice({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = formatUsdCents(product.unitPriceCents);
    final original = formatUsdCents(product.originalPriceCents);
    return Wrap(
      spacing: ShopSpacing.small,
      runSpacing: ShopSpacing.small,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          current,
          semanticsLabel: product.discountPercentage > 0
              ? 'Discounted price $current'
              : 'Price $current',
          style: theme.textTheme.headlineSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        if (product.discountPercentage > 0)
          Text(
            original,
            semanticsLabel: 'Original price $original',
            style: theme.textTheme.bodyLarge?.copyWith(
              decoration: TextDecoration.lineThrough,
            ),
          ),
      ],
    );
  }
}

class _ProductGallery extends StatefulWidget {
  const _ProductGallery({required this.preview, required this.images});

  final Product preview;
  final List<String> images;

  @override
  State<_ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<_ProductGallery> {
  final _page = PageController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _moveTo(int index) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _page.jumpToPage(index);
      return;
    }
    _page.animateToPage(
      index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: ProductImageHero(
            productId: widget.preview.id,
            thumbnail: widget.preview.thumbnail,
            child: images.length <= 1
                ? ProductImage(url: images.firstOrNull)
                : PageView.builder(
                    controller: _page,
                    itemCount: images.length,
                    onPageChanged: (index) =>
                        setState(() => _currentIndex = index),
                    itemBuilder: (context, index) =>
                        ProductImage(url: images[index]),
                  ),
          ),
        ),
        if (images.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Previous image',
                onPressed: _currentIndex == 0
                    ? null
                    : () => _moveTo(_currentIndex - 1),
                icon: const Icon(Icons.chevron_left),
              ),
              Flexible(
                child: Semantics(
                  liveRegion: true,
                  child: Text('Image ${_currentIndex + 1} of ${images.length}'),
                ),
              ),
              IconButton(
                tooltip: 'Next image',
                onPressed: _currentIndex == images.length - 1
                    ? null
                    : () => _moveTo(_currentIndex + 1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
      ],
    );
  }
}
