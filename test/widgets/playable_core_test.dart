import 'dart:math';

import 'package:five_things_roulette/app.dart';
import 'package:five_things_roulette/state/game_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _buildTestApp({int seed = 10}) {
  return ProviderScope(
    overrides: [
      randomProvider.overrideWithValue(Random(seed)),
    ],
    child: const FiveThingsApp(),
  );
}

void main() {
  testWidgets('Setup validates names, supports undo remove, and starts game',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp());

    final startButton = find.widgetWithText(OutlinedButton, 'Start game');
    expect(tester.widget<OutlinedButton>(startButton).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'Aisha');
    await tester.tap(find.text('Add'));
    await tester.pump();

    expect(find.text('Aisha'), findsOneWidget);
    expect(tester.widget<OutlinedButton>(startButton).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'aisha');
    await tester.tap(find.text('Add'));
    await tester.pump();
    expect(find.text('That name is already in'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Rohan');
    await tester.tap(find.text('Add'));
    await tester.pump();

    // Remove and undo via snackbar
    await tester.tap(find.bySemanticsLabel('Remove Rohan'));
    await tester.pumpAndSettle();
    expect(find.text('Removed Rohan'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Rohan'), findsOneWidget);

    expect(tester.widget<OutlinedButton>(startButton).onPressed, isNotNull);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    expect(find.text('Ready • 16 rounds'), findsOneWidget);
    expect(find.text('Spin'), findsOneWidget);
  });

  testWidgets('Plays 10 rounds across 3 players with spin/stop and transitions to recap',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp(seed: 5));

    for (final name in ['Aisha', 'Rohan', 'Maya']) {
      await tester.enterText(find.byType(TextField), name);
      await tester.tap(find.text('Add'));
      await tester.pump();
    }

    await tester.tap(find.text('Start game'));
    await tester.pumpAndSettle();

    expect(find.text('Ready • 48 rounds'), findsOneWidget);

    for (var round = 1; round <= 10; round++) {
      await tester.tap(find.text('Spin'));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Round $round of 48'), findsOneWidget);
      // Use Stop for fast round verification, then settle reveal sequence.
      await tester.tap(find.text('Stop'));
      await tester.pumpAndSettle();

      expect(find.text('Next round'), findsOneWidget);
      await tester.tap(find.text('Next round'));
      await tester.pump();
    }

    await tester.tap(find.byTooltip('Game options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End game'));
    await tester.pumpAndSettle();

    expect(find.text('10 rounds played'), findsOneWidget);
    expect(find.text('Play again'), findsOneWidget);
  });
}
