import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ali_pos_app/app.dart';

void main() {
  testWidgets('AliPosApp smoke test on desktop viewport', (WidgetTester tester) async {
    // Set desktop window resolution matching PRD Section 14 (1280x800)
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const ProviderScope(
        child: AliPosApp(),
      ),
    );
    await tester.pump();
    expect(find.byType(AliPosApp), findsOneWidget);
  });
}
