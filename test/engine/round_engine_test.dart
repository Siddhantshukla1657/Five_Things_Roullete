import 'dart:math';

import 'package:five_things_roulette/engine/round_engine.dart';
import 'package:five_things_roulette/models/player.dart';
import 'package:five_things_roulette/models/round.dart';
import 'package:five_things_roulette/models/round_prompts.dart';
import 'package:flutter_test/flutter_test.dart';

List<Player> _makePlayers(int count) {
  return List.generate(
    count,
    (index) => Player(id: 'p$index', name: 'Player $index'),
  );
}

void main() {
  group('RoundEngine validation', () {
    test('rejects fewer than 2 or more than 20 players', () {
      expect(
        () => RoundEngine(players: _makePlayers(1)),
        throwsArgumentError,
      );
      expect(
        () => RoundEngine(players: _makePlayers(21)),
        throwsArgumentError,
      );
    });

    test('rejects duplicate player IDs', () {
      expect(
        () => RoundEngine(
          players: const [
            Player(id: 'dup', name: 'A'),
            Player(id: 'dup', name: 'B'),
          ],
        ),
        throwsArgumentError,
      );
    });
  });

  group('RoundEngine exhaustive uniqueness', () {
    for (final playerCount in [2, 3, 5, 12, 20]) {
      test(
        'produces P*(P-1)*prompts unique (speaker, target, prompt) rounds for $playerCount players',
        () {
          final players = _makePlayers(playerCount);
          final engine = RoundEngine(players: players, random: Random(42));
          final expectedTotal =
              playerCount * (playerCount - 1) * RoundPrompts.all.length;

          expect(engine.totalRounds, expectedTotal);

          final seenKeys = <String>{};
          for (var i = 0; i < expectedTotal; i++) {
            expect(engine.isFinished, isFalse);
            final round = engine.nextRound();
            expect(round, isNotNull);
            expect(round!.number, i + 1);
            expect(round.speakerId, isNot(equals(round.targetId)));
            expect(round.count, inInclusiveRange(1, 7));
            expect(RoundPrompts.all.contains(round.promptPhrase), isTrue);
            expect(seenKeys.add(round.key), isTrue);
          }

          expect(seenKeys.length, expectedTotal);
          expect(engine.isFinished, isTrue);
          expect(engine.remainingRounds, 0);
          expect(engine.nextRound(), isNull);
        },
      );
    }
  });

  group('RoundEngine determinism and undo', () {
    test('produces identical sequences for the same Random seed', () {
      final players = _makePlayers(4);
      final engineA = RoundEngine(players: players, random: Random(1234));
      final engineB = RoundEngine(players: players, random: Random(1234));

      final roundsA = List.generate(15, (_) => engineA.nextRound());
      final roundsB = List.generate(15, (_) => engineB.nextRound());

      expect(roundsA, equals(roundsB));
    });

    test('falls back to unused enumeration when only one combination remains',
        () {
      final players = _makePlayers(2);
      final preUsed = <String>{};
      for (final speaker in players) {
        for (final target in players) {
          if (speaker.id == target.id) continue;
          for (final prompt in RoundPrompts.all) {
            preUsed.add(Round.combinationKey(speaker.id, target.id, prompt));
          }
        }
      }
      final expectedFinalKey =
          Round.combinationKey('p1', 'p0', RoundPrompts.all.last);
      preUsed.remove(expectedFinalKey);

      final engine = RoundEngine(
        players: players,
        usedKeys: preUsed,
        random: Random(0),
      );

      expect(engine.remainingRounds, 1);
      final finalRound = engine.nextRound();
      expect(finalRound, isNotNull);
      expect(finalRound!.key, expectedFinalKey);
      expect(finalRound.count, inInclusiveRange(1, 7));
      expect(engine.isFinished, isTrue);
    });

    test('undoLast restores the previous combination to the available pool',
        () {
      final players = _makePlayers(2);
      final engine = RoundEngine(players: players, random: Random(7));
      final expectedTotal = 2 * 1 * RoundPrompts.all.length;

      final first = engine.nextRound()!;
      expect(engine.usedKeys.contains(first.key), isTrue);
      expect(engine.history.length, 1);

      final undone = engine.undoLast();
      expect(undone, equals(first));
      expect(engine.usedKeys.contains(first.key), isFalse);
      expect(engine.history, isEmpty);

      // Exhaust all combinations; the undone key must appear once.
      final allKeys = <String>{};
      while (!engine.isFinished) {
        allKeys.add(engine.nextRound()!.key);
      }
      expect(allKeys.length, expectedTotal);
      expect(allKeys.contains(first.key), isTrue);
    });

    test('randomizes promptPhrase from RoundPrompts.all without back-to-back repeats',
        () {
      final players = _makePlayers(4);
      final engine = RoundEngine(players: players, random: Random(99));
      final seenPrompts = <String>{};
      String? prevPrompt;

      for (var i = 0; i < 30; i++) {
        final round = engine.nextRound()!;
        expect(RoundPrompts.all.contains(round.promptPhrase), isTrue);
        if (prevPrompt != null) {
          expect(round.promptPhrase, isNot(equals(prevPrompt)));
        }
        seenPrompts.add(round.promptPhrase);
        prevPrompt = round.promptPhrase;
      }

      expect(seenPrompts.length, greaterThan(3));
    });
  });
}
