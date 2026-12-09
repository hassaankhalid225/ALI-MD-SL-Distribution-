import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';
import 'app.dart';
import 'core/database/isar_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Desktop window initialization (Windows / macOS / Linux)
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux)) {
    try {
      await windowManager.ensureInitialized();

      const WindowOptions windowOptions = WindowOptions(
        size: Size(1200, 700),
        minimumSize: Size(960, 560),
        center: true,
        backgroundColor: Colors.transparent,
        skipTaskbar: false,
        titleBarStyle: TitleBarStyle.normal,
        title: 'ALI MD SL - Sistema TPV y Facturación',
      );

      windowManager.waitUntilReadyToShow(windowOptions, () async {
        await windowManager.show();
        await windowManager.focus();
        // Maximizing window ensures it perfectly fits desktop workspace above the taskbar
        await windowManager.maximize();
      });
    } catch (_) {}
  }

  // Create ProviderContainer and initialize Local Database Service
  // (no login required: app opens directly and loads live data from the backend)
  final container = ProviderContainer();
  final dbService = container.read(dbServiceProvider);
  await dbService.init();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const AliPosApp(),
    ),
  );
}
