import 'dart:math';

import 'package:five_things_roulette/models/game_state.dart';
import 'package:five_things_roulette/state/game_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ProviderContainer _createContainer({int seed = 42}) {
  return ProviderContainer(
    overrides: [
      randomProvider.overrideWithValue(Random(seed)),
    ],
  );
}

void main() {
  group('GameController player setup', () {
    test('trims names, rejects empty, >16 chars, and case-insensitive duplicates',
        () {
      final container = _createContainer();
      addTearDown(container.dispose);
      final controller = container.read(gameControllerProvider.notifier);

      expect(controller.addPlayer('   '), 'Enter a player name');
      expect(
        controller.addPlayer('12345678901234567'),
        'Max 16 characters',
      );
      expect(controller.addPlayer('  Aisha  '), isNull);
      expect(controller.addPlayer('aisha'), 'That name is already in');
      expect(container.read(gameControllerProvider).players.single.name, 'Aisha');
    });

    test('enforces min 2 and max 20 players with unique initial color indices',
        () {
      final container = _createContainer();
      addTearDown(container.dispose);
      final controller = container.read(gameControllerProvider.notifier);

      expect(controller.startGame(), isFalse);
      expect(controller.addPlayer('P1'), isNull);
      expect(container.read(gameControllerProvider).canStart, isFalse);

      for (var i = 2; i <= 20; i++) {
        expect(controller.addPlayer('P$i'), isNull);
      }
      final players = container.read(gameControllerProvider).players;
      expect(players.length, 20);
      expect(players.take(12).map((p) => p.colorIndex).toSet().length, 12);
      expect(controller.addPlayer('P21'), 'Max 20 players');
      expect(controller.startGame(), isTrue);
    });

    test('renames, removes, and restores players cleanly', () {
      final container = _createContainer();
      addTearDown(container.dispose);
      final controller = container.read(gameControllerProvider.notifier);

      controller.addPlayer('Alice');
      controller.addPlayer('Bob');
      final alice = container.read(gameControllerProvider).players.first;

      expect(controller.renamePlayer(alice.id, 'bob'), 'That name is already in');
      expect(controller.renamePlayer(alice.id, 'Alicia'), isNull);
      expect(
        container.read(gameControllerProvider).players.first.name,
        'Alicia',
      );

      final removed = controller.removePlayer(alice.id);
      expect(removed, isNotNull);
      expect(container.read(gameControllerProvider).players.length, 1);

      expect(controller.restorePlayer(removed!.$1, removed.$2), isTrue);
      expect(container.read(gameControllerProvider).players.length, 2);
      expect(container.read(gameControllerProvider).players.first.name, 'Alicia');
    });
  });

  group('GameController session loop', () {
    test('plays full 2-player session without repeats and supports playAgain',
        () {
      final container = _createContainer(seed: 99);
      addTearDown(container.dispose);
      final controller = container.read(gameControllerProvider.notifier);

      controller.addPlayer('Aisha');
      controller.addPlayer('Rohan');
      expect(controller.startGame(), isTrue);

      final totalRounds = container.read(gameControllerProvider).totalRounds;
      expect(totalRounds, 16);

      final seenKeys = <String>{};
      for (var i = 0; i < totalRounds; i++) {
        controller.spin();
        var state = container.read(gameControllerProvider);
        expect(state.phase, RoundPhase.spinning);
        expect(state.currentRound, isNotNull);
        expect(seenKeys.add(state.currentRound!.key), isTrue);

        controller.startReveal();
        expect(container.read(gameControllerProvider).phase, RoundPhase.revealing);

        controller.completeReveal();
        state = container.read(gameControllerProvider);
        expect(state.phase, RoundPhase.speaking);

        controller.nextRound();
      }

      final finishedState = container.read(gameControllerProvider);
      expect(finishedState.phase, RoundPhase.finished);
      expect(seenKeys.length, totalRounds);

      controller.playAgain();
      final restarted = container.read(gameControllerProvider);
      expect(restarted.phase, RoundPhase.idle);
      expect(restarted.usedKeys, isEmpty);
      expect(restarted.history, isEmpty);
      expect(restarted.players.length, 2);
    });
  });
}
