import 'package:five_things_roulette/models/app_settings.dart';
import 'package:five_things_roulette/models/game_state.dart';
import 'package:five_things_roulette/models/player.dart';
import 'package:five_things_roulette/models/round.dart';
import 'package:five_things_roulette/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('saveGame and loadGame round-trip players, usedKeys, history, and phase',
      () async {
    final storage = StorageService();
    const players = [
      Player(id: 'p1', name: 'Aisha', colorIndex: 0),
      Player(id: 'p2', name: 'Rohan', colorIndex: 1),
    ];
    const r1 = Round(
      number: 1,
      speakerId: 'p1',
      targetId: 'p2',
      count: 4,
      promptPhrase: "they'd like to steal from",
    );
    final original = GameState(
      players: players,
      usedKeys: {r1.key},
      history: const [r1],
      currentRound: r1,
      phase: RoundPhase.spinning,
    );

    await storage.saveGame(original);
    final loaded = await storage.loadGame();

    expect(loaded.wasCorrupted, isFalse);
    expect(loaded.gameState, isNotNull);
    expect(loaded.gameState!.players, players);
    expect(loaded.gameState!.usedKeys, {r1.key});
    expect(loaded.gameState!.history, const [r1]);
    expect(loaded.gameState!.currentRound, r1);
    // Transient spinning phase normalizes to speaking when currentRound exists.
    expect(loaded.gameState!.phase, RoundPhase.speaking);
  });

  test('loadGame handles corrupted JSON gracefully and clears storage',
      () async {
    SharedPreferences.setMockInitialValues({
      StorageService.activeSessionKey: '{not valid json',
    });
    final storage = StorageService();

    final loaded = await storage.loadGame();
    expect(loaded.wasCorrupted, isTrue);
    expect(loaded.gameState, isNull);

    final secondAttempt = await storage.loadGame();
    expect(secondAttempt.wasCorrupted, isFalse);
    expect(secondAttempt.gameState, isNull);
  });

  test('saveSettings and appendRating persist cleanly', () async {
    final storage = StorageService();
    const custom = AppSettings(
      soundEnabled: false,
      hapticsEnabled: true,
      reducedMotionOverride: true,
      leftHandedLayout: true,
    );

    await storage.saveSettings(custom);
    expect(await storage.loadSettings(), custom);

    const entry = GameRatingEntry(
      rating: 'great',
      roundsPlayed: 10,
      playerCount: 4,
      timestampIso: '2026-12-09T12:00:00Z',
    );
    await storage.appendRating(entry);
    final ratings = await storage.loadRatings();
    expect(ratings.length, 1);
    expect(ratings.single.rating, 'great');
    expect(ratings.single.roundsPlayed, 10);
  });
}
