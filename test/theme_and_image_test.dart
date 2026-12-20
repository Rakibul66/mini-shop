import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:minishop/app/mini_shop_app.dart';
import 'package:minishop/features/products/presentation/catalog_controller.dart';
import 'package:minishop/features/products/presentation/product_image.dart';
import 'package:minishop/features/settings/data/theme_preferences.dart';
import 'package:minishop/features/settings/presentation/theme_controller.dart';
import 'package:shimmer/shimmer.dart';

import 'support/controlled_catalog.dart';
import 'support/test_image_provider.dart';

class _MemoryPreferences implements ThemePreferences {
  bool? savedDarkMode;
  bool failWrite = false;

  @override
  Future<bool?> loadDarkMode() async => savedDarkMode;

  @override
  Future<void> saveDarkMode(bool enabled) async {
    if (failWrite) throw StateError('Theme write failed');
    savedDarkMode = enabled;
  }
}

void main() {
  testWidgets(
    'Theme action persists across app recreation and can switch back',
    (tester) async {
      final preferences = _MemoryPreferences();

      Future<void> startApp() async {
        final api = ControlledCatalog();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              productCatalogProvider.overrideWithValue(api),
              themePreferencesProvider.overrideWithValue(preferences),
            ],
            child: const MiniShopApp(),
          ),
        );
        api.requests.single.complete([]);
        await tester.pumpAndSettle();
      }

      Brightness brightness() =>
          Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

      await startApp();
      expect(brightness(), Brightness.light);
      await tester.tap(find.byTooltip('Switch to dark theme'));
      await tester.pumpAndSettle();
      expect(brightness(), Brightness.dark);
      expect(preferences.savedDarkMode, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await startApp();
      expect(brightness(), Brightness.dark);
      preferences.failWrite = true;
      await tester.tap(find.byTooltip('Switch to light theme'));
      await tester.pumpAndSettle();
      expect(brightness(), Brightness.dark);
      expect(
        find.text('Could not save your theme. Try again.'),
        findsOneWidget,
      );

      preferences.failWrite = false;
      await tester.tap(find.byTooltip('Switch to light theme'));
      await tester.pumpAndSettle();
      expect(brightness(), Brightness.light);
      expect(preferences.savedDarkMode, isFalse);
    },
  );

  test('Product images default to the disk-backed image provider', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    const url = 'https://example.test/product.png';
    expect(
      container.read(productImageProvider(url)),
      CachedNetworkImageProvider(url),
    );
  });

  for (final reduceMotion in [false, true]) {
    testWidgets(
      'Image loading and fallback with reduced motion $reduceMotion',
      (tester) async {
        final image = TestImageProvider();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [productImageProvider.overrideWith((ref, url) => image)],
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(disableAnimations: reduceMotion),
                child: child!,
              ),
              home: const Center(
                child: SizedBox.square(
                  dimension: 100,
                  child: ProductImage(url: 'https://example.test/product.png'),
                ),
              ),
            ),
          ),
        );
        expect(
          find.byType(Shimmer),
          reduceMotion ? findsNothing : findsOneWidget,
        );
        image.fail();
        await tester.pumpAndSettle();
        expect(find.byType(Shimmer), findsNothing);
        expect(find.bySemanticsLabel('Image unavailable'), findsOneWidget);
      },
    );
  }
}
