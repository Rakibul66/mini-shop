import 'package:material_ui/material_ui.dart';

abstract final class ShopSpacing {
  static const small = 8.0;
  static const medium = 16.0;
  static const large = 24.0;
}

abstract final class ShopTheme {
  static const _seed = Color(0xFF0F766E);
  static const _lightSurface = Color(0xFFF8FAFC);
  static const _buttonRadius = 12.0;
  static const _cardRadius = 24.0;
  static const _tapTarget = 48.0;

  static final light = _build(
    ColorScheme.fromSeed(seedColor: _seed, surface: _lightSurface),
  );
  static final dark = _build(
    ColorScheme.fromSeed(seedColor: _seed, brightness: Brightness.dark),
  );

  static ThemeData _build(ColorScheme colors) {
    final base = ThemeData(useMaterial3: true, colorScheme: colors);
    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: colors.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_cardRadius),
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size.square(_tapTarget)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(_tapTarget, _tapTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: ShopSpacing.large,
            vertical: ShopSpacing.small,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_buttonRadius),
          ),
        ),
      ),
    );
  }
}
