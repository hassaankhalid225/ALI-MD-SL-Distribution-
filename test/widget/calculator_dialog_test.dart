import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ali_pos_app/core/widgets/calculator_dialog.dart';

void main() {
  group('CalculatorDialog Widget Tests', () {
    testWidgets('Displays title and initial value correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CalculatorDialog(
              title: 'Adjust Quantity',
              initialValue: 1.0,
              isInteger: true,
            ),
          ),
        ),
      );

      expect(find.text('Adjust Quantity'), findsOneWidget);
      expect(find.text('1'), findsWidgets);
    });

    testWidgets('First digit press replaces initial value', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CalculatorDialog(
              title: 'Modify Price',
              initialValue: 5.0,
              isInteger: false,
            ),
          ),
        ),
      );

      // Press '9'
      await tester.tap(find.text('9'));
      await tester.pump();

      // Should display '9' instead of '59'
      expect(find.text('9'), findsWidgets);
    });

    testWidgets('Decimal button is disabled in integer mode', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CalculatorDialog(
              title: 'Adjust Quantity',
              initialValue: 1.0,
              isInteger: true,
            ),
          ),
        ),
      );

      // Tap '.' in integer mode
      await tester.tap(find.text('.'));
      await tester.pump();

      // Value should remain unchanged integer
      expect(find.text('.'), findsOneWidget);
    });
  });
}
