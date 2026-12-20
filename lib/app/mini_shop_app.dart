import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/shop_theme.dart';
import '../features/products/presentation/catalog_screen.dart';
import '../features/settings/presentation/theme_controller.dart';

class MiniShopApp extends ConsumerWidget {
  const MiniShopApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final darkMode = ref.watch(
      themeControllerProvider.select((theme) => theme.darkMode),
    );
    return MaterialApp(
      title: 'Mini Shop',
      debugShowCheckedModeBanner: false,
      theme: ShopTheme.light,
      darkTheme: ShopTheme.dark,
      themeMode: switch (darkMode) {
        true => ThemeMode.dark,
        false => ThemeMode.light,
        null => ThemeMode.system,
      },
      home: const CatalogScreen(),
    );
  }
}
