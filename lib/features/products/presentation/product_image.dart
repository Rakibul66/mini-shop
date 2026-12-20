import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shimmer/shimmer.dart';

final productImageProvider = Provider.autoDispose.family<ImageProvider, String>(
  (ref, url) => CachedNetworkImageProvider(url),
);

class ProductImage extends ConsumerWidget {
  const ProductImage({super.key, required this.url});

  final String? url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = url;
    final colors = Theme.of(context).colorScheme;
    final fallback = Icon(
      Icons.image_outlined,
      color: colors.onSurfaceVariant,
      semanticLabel: 'Image unavailable',
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(
        color: colors.surfaceContainerHighest,
        child: source == null
            ? fallback
            : Image(
                image: ref.watch(productImageProvider(source)),
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stack) => fallback,
                frameBuilder: (context, child, frame, synchronous) {
                  if (synchronous || frame != null) return child;
                  final skeleton = ColoredBox(
                    color: colors.surfaceContainerHighest,
                    child: const SizedBox.expand(),
                  );
                  return MediaQuery.disableAnimationsOf(context)
                      ? skeleton
                      : Shimmer.fromColors(
                          baseColor: colors.surfaceContainerHighest,
                          highlightColor: colors.surfaceContainerLow,
                          child: skeleton,
                        );
                },
              ),
      ),
    );
  }
}

class ProductImageHero extends StatelessWidget {
  const ProductImageHero({
    super.key,
    required this.productId,
    required this.thumbnail,
    required this.child,
  });

  final int productId;
  final String? thumbnail;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return HeroMode(
      enabled: thumbnail != null && !MediaQuery.disableAnimationsOf(context),
      child: Hero(
        tag: 'product-image-$productId',
        // Use the same thumbnail in flight even when the gallery has moved on.
        flightShuttleBuilder: (context, animation, direction, from, to) =>
            ProductImage(url: thumbnail),
        child: child,
      ),
    );
  }
}
