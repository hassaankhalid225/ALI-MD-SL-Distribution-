import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/no_snack_bar_messenger.dart';
import 'features/settings/presentation/controllers/settings_controller.dart';

class AliPosApp extends ConsumerWidget {
  const AliPosApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    ThemeMode themeMode;
    switch (settings.themeMode) {
      case 'light':
        themeMode = ThemeMode.light;
        break;
      case 'dark':
        themeMode = ThemeMode.dark;
        break;
      default:
        themeMode = ThemeMode.system;
    }

    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Local POS & Billing',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: themeMode,
      routerConfig: router,
      // No pop-ups at the bottom of the screen (shop's request)
      builder: (context, child) => NoSnackBarMessenger(child: child ?? const SizedBox.shrink()),
    );
  }
}
