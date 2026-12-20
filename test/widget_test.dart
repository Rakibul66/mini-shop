import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:minishop/app/mini_shop_app.dart';
import 'package:minishop/core/theme/shop_theme.dart';
import 'package:minishop/features/cart/presentation/cart_controller.dart';
import 'package:minishop/features/products/presentation/catalog_controller.dart';

import 'support/controlled_catalog.dart';
import 'support/memory_cart_store.dart';

void main() {
  test('Shell text and button colors have readable contrast', () {
    for (final theme in [ShopTheme.light, ShopTheme.dark]) {
      final colors = theme.colorScheme;
      expect(
        _contrastRatio(colors.onSurface, colors.surfaceContainerLow),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(colors.onPrimary, colors.primary),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  testWidgets('Shop starts and the cart route can return to it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final api = ControlledCatalog();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productCatalogProvider.overrideWithValue(api),
          cartStoreProvider.overrideWithValue(MemoryCartStore()),
        ],
        child: const MiniShopApp(),
      ),
    );
    api.requests.single.complete([1]);
    await tester.pumpAndSettle();

    expect(find.text('Mini Shop'), findsOneWidget);
    final cartButton = find.byTooltip('View cart');
    expect(tester.getSize(cartButton).height, greaterThanOrEqualTo(48));

    await tester.ensureVisible(cartButton);
    await tester.pumpAndSettle();
    await tester.tap(cartButton);
    await tester.pumpAndSettle();
    expect(find.text('Your cart'), findsOneWidget);

    final backButton = find.widgetWithText(FilledButton, 'Back to shop');
    await tester.ensureVisible(backButton);
    await tester.pumpAndSettle();
    await tester.tap(backButton);
    await tester.pumpAndSettle();
    expect(find.text('Product 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

double _contrastRatio(Color foreground, Color background) {
  final foregroundLuminance = foreground.computeLuminance();
  final backgroundLuminance = background.computeLuminance();

  if (foregroundLuminance > backgroundLuminance) {
    return (foregroundLuminance + 0.05) / (backgroundLuminance + 0.05);
  }
  return (backgroundLuminance + 0.05) / (foregroundLuminance + 0.05);
}
