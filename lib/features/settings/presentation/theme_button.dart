import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'theme_controller.dart';

class ThemeButton extends ConsumerWidget {
  const ThemeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBusy = ref.watch(
      themeControllerProvider.select((theme) => theme.isBusy),
    );
    return IconButton(
      tooltip: isDark ? 'Switch to light theme' : 'Switch to dark theme',
      icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      onPressed: isBusy
          ? null
          : () async {
              final saved = await ref
                  .read(themeControllerProvider.notifier)
                  .setDarkMode(!isDark);
              if (!context.mounted || saved) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Could not save your theme. Try again.'),
                ),
              );
            },
    );
  }
}
