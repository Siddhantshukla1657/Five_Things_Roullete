import 'dart:math';

import 'package:five_things_roulette/app.dart';
import 'package:five_things_roulette/models/game_state.dart';
import 'package:five_things_roulette/state/game_controller.dart';
import 'package:five_things_roulette/widgets/ticket_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

String? _centeredTicketName(WidgetTester tester, Key reelKey) {
  final reelFinder = find.byKey(reelKey);
  final reelCenterX = tester.getCenter(reelFinder).dx;
  final tickets = find.descendant(
    of: reelFinder,
    matching: find.byType(TicketCard),
  );

  String? closestName;
  var bestDistance = double.infinity;
  for (final element in tickets.evaluate()) {
    final widget = element.widget as TicketCard;
    final box = element.renderObject as RenderBox?;
    if (box == null || !box.hasSize) continue;
    final centerX = box.localToGlobal(box.size.center(Offset.zero)).dx;
    final dist = (centerX - reelCenterX).abs();
    if (dist < bestDistance) {
      bestDistance = dist;
      closestName = widget.name;
    }
  }
  return closestName;
}

int? _centeredDrumCount(WidgetTester tester) {
  final drumFinder = find.byKey(const ValueKey('count_drum'));
  final drumCenterY = tester.getCenter(drumFinder).dy;
  final wheelFinder = find.descendant(
    of: drumFinder,
    matching: find.byType(ListWheelScrollView),
  );
  final texts = find.descendant(
    of: wheelFinder,
    matching: find.byType(Text),
  );

  int? closestValue;
  var bestDistance = double.infinity;
  for (final element in texts.evaluate()) {
    final widget = element.widget as Text;
    final box = element.renderObject as RenderBox?;
    if (box == null || !box.hasSize) continue;
    final centerY = box.localToGlobal(box.size.center(Offset.zero)).dy;
    final dist = (centerY - drumCenterY).abs();
    if (dist < bestDistance) {
      bestDistance = dist;
      closestValue = int.tryParse(widget.data ?? '');
    }
  }
  return closestValue;
}

void main() {
  for (final playerCount in [2, 12]) {
    testWidgets(
      'SpinStage lands on exact engine target for $playerCount players',
      (WidgetTester tester) async {
        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              randomProvider.overrideWithValue(Random(2026 + playerCount)),
            ],
            child: Consumer(
              builder: (context, ref, child) {
                container = ProviderScope.containerOf(context);
                return child!;
              },
              child: const FiveThingsApp(),
            ),
          ),
        );

        final controller = container.read(gameControllerProvider.notifier);
        for (var i = 1; i <= playerCount; i++) {
          controller.addPlayer('Player$i');
        }
        await tester.pump();

        await tester.tap(find.text('Start game'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Spin'));
        await tester.pump();

        final spinningState = container.read(gameControllerProvider);
        expect(spinningState.phase, RoundPhase.spinning);
        final round = spinningState.currentRound!;
        final expectedSpeaker =
            spinningState.playerById(round.speakerId)!.name;
        final expectedTarget =
            spinningState.playerById(round.targetId)!.name;

        // Let staggered spins (~3.2s + settle) and reveal (~0.85s) finish naturally.
        await tester.pump(const Duration(milliseconds: 3800));
        await tester.pumpAndSettle();

        expect(
          container.read(gameControllerProvider).phase,
          RoundPhase.speaking,
        );
        expect(
          _centeredTicketName(tester, const ValueKey('speaker_reel')),
          expectedSpeaker,
        );
        expect(
          _centeredTicketName(tester, const ValueKey('target_reel')),
          expectedTarget,
        );
        expect(_centeredDrumCount(tester), round.count);
      },
    );
  }

  testWidgets('Tapping Stop mid-spin settles cleanly on the pre-decided target',
      (WidgetTester tester) async {
    late ProviderContainer container;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          randomProvider.overrideWithValue(Random(77)),
        ],
        child: Consumer(
          builder: (context, ref, child) {
            container = ProviderScope.containerOf(context);
            return child!;
          },
          child: const FiveThingsApp(),
        ),
      ),
    );

    final controller = container.read(gameControllerProvider.notifier);
    for (final name in ['Aisha', 'Rohan', 'Maya', 'Dev']) {
      controller.addPlayer(name);
    }
    await tester.pump();

    await tester.tap(find.text('Start game'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Spin'));
    await tester.pump(const Duration(milliseconds: 350));

    final round = container.read(gameControllerProvider).currentRound!;
    final expectedSpeaker =
        container.read(gameControllerProvider).playerById(round.speakerId)!.name;
    final expectedTarget =
        container.read(gameControllerProvider).playerById(round.targetId)!.name;

    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();

    expect(
      container.read(gameControllerProvider).phase,
      RoundPhase.speaking,
    );
    expect(
      _centeredTicketName(tester, const ValueKey('speaker_reel')),
      expectedSpeaker,
    );
    expect(
      _centeredTicketName(tester, const ValueKey('target_reel')),
      expectedTarget,
    );
    expect(_centeredDrumCount(tester), round.count);
  });
}
