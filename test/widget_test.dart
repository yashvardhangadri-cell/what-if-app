import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:what_if_app/main.dart';

void main() {
  testWidgets('WHAT IF? app renders and handles validation and chips', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const WhatIfApp());

    expect(find.text('🌍 WHAT IF?'), findsOneWidget);
    expect(find.text('Think Global. Solve Everything.'), findsOneWidget);
    expect(find.text('Find Solution'), findsOneWidget);

    // Scroll to and select a category chip.
    final agricultureChip = find.widgetWithText(ChoiceChip, '🌱 Agriculture');
    await tester.ensureVisible(agricultureChip);
    await tester.pumpAndSettle();
    await tester.tap(agricultureChip);
    await tester.pumpAndSettle();

    final chip = tester.widget<ChoiceChip>(agricultureChip);
    expect(chip.selected, isTrue);

    // Scroll back to Find Solution button and submit a short problem.
    final findButton = find.text('Find Solution');
    await tester.ensureVisible(findButton);
    await tester.pumpAndSettle();
    await tester.tap(findButton);
    await tester.pumpAndSettle();
    expect(
      find.text('कृपया अपनी समस्या कम से कम 5 अक्षरों में लिखें।'),
      findsOneWidget,
    );

    // Submit a valid problem without an API key to verify fallback card.
    final inputField = find.byType(TextField);
    await tester.ensureVisible(inputField);
    await tester.enterText(
      inputField,
      'How can I save water in my farm?',
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(findButton);
    await tester.tap(findButton);
    await tester.pumpAndSettle();

    expect(find.text('Your Result'), findsOneWidget);
    expect(
      find.textContaining('Category: Agriculture'),
      findsOneWidget,
    );
  });
}
