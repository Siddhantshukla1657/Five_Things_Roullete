import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../engine/round_engine.dart';
import '../models/game_state.dart';
import '../models/player.dart';
import '../services/storage_service.dart';
import '../theme/app_tokens.dart';

/// Injectable RNG provider so tests can supply a seeded [Random].
final randomProvider = Provider<Random>((ref) => Random());

/// Preloaded saved session from [main], defaulting empty in tests.
final initialSessionProvider = Provider<LoadedSessionResult>(
  (ref) => const LoadedSessionResult(),
);

final gameControllerProvider =
    NotifierProvider<GameController, GameState>(GameController.new);

/// Owns the active game session, player list validation, and round lifecycle.
class GameController extends Notifier<GameState> {
  RoundEngine? _engine;
  int _nextPlayerSeq = 1;

  @override
  GameState build() => const GameState();

  /// Validates [rawName] for adding or renaming (pass [excludePlayerId] on rename).
  String? validatePlayerName(String rawName, {String? excludePlayerId}) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) {
      return 'Enter a player name';
    }
    if (trimmed.length > AppConstraints.maxNameLength) {
      return 'Max ${AppConstraints.maxNameLength} characters';
    }
    if (excludePlayerId == null &&
        state.players.length >= AppConstraints.maxPlayers) {
      return 'Max ${AppConstraints.maxPlayers} players';
    }
    final normalized = trimmed.toLowerCase();
    final duplicate = state.players.any(
      (p) => p.id != excludePlayerId && p.name.toLowerCase() == normalized,
    );
    if (duplicate) {
      return 'That name is already in';
    }
    return null;
  }

  /// Adds a validated player and returns `null`, or a validation message on failure.
  String? addPlayer(String rawName) {
    final error = validatePlayerName(rawName);
    if (error != null) return error;

    final trimmed = rawName.trim();
    final id = 'p${_nextPlayerSeq++}';
    final player = Player(
      id: id,
      name: trimmed,
      colorIndex: _nextAvailableColorIndex(),
    );
    state = state.copyWith(players: [...state.players, player]);
    return null;
  }

  /// Renames an existing player and returns `null`, or a validation message.
  String? renamePlayer(String id, String rawName) {
    final error = validatePlayerName(rawName, excludePlayerId: id);
    if (error != null) return error;

    final trimmed = rawName.trim();
    final updated = [
      for (final p in state.players)
        if (p.id == id) p.copyWith(name: trimmed) else p,
    ];
    state = state.copyWith(players: updated);
    return null;
  }

  /// Removes a player and returns `(index, player)` for undo support.
  (int, Player)? removePlayer(String id) {
    final index = state.players.indexWhere((p) => p.id == id);
    if (index == -1) return null;
    final removed = state.players[index];
    final nextPlayers = [...state.players]..removeAt(index);
    state = state.copyWith(players: nextPlayers);
    return (index, removed);
  }

  /// Re-inserts a previously removed player (e.g., from an undo snackbar).
  bool restorePlayer(int index, Player player) {
    if (state.players.length >= AppConstraints.maxPlayers) return false;
    final duplicate = state.players.any(
      (p) => p.name.toLowerCase() == player.name.toLowerCase(),
    );
    if (duplicate) return false;

    final nextPlayers = [...state.players];
    final clampedIndex = index.clamp(0, nextPlayers.length);
    nextPlayers.insert(clampedIndex, player);
    state = state.copyWith(players: nextPlayers);
    return true;
  }

  void clearPlayers() {
    state = const GameState();
    _engine = null;
    unawaited(ref.read(storageServiceProvider).clearGame());
  }

  /// Restores a previously persisted session and reconstructs [RoundEngine].
  void restoreSession(GameState saved) {
    _engine = RoundEngine(
      players: saved.players,
      usedKeys: saved.usedKeys,
      history: saved.history,
      random: ref.read(randomProvider),
    );

    var maxSeq = 0;
    for (final player in saved.players) {
      if (player.id.startsWith('p')) {
        final parsed = int.tryParse(player.id.substring(1));
        if (parsed != null && parsed > maxSeq) {
          maxSeq = parsed;
        }
      }
    }
    _nextPlayerSeq = maxSeq + 1;
    state = saved;
  }

  Future<void> saveSession() async {
    if (state.players.length < AppConstraints.minPlayers) return;
    await ref.read(storageServiceProvider).saveGame(state);
  }

  /// Locks the current player list and starts a fresh session.
  bool startGame() {
    if (!state.canStart) return false;
    _engine = RoundEngine(
      players: state.players,
      random: ref.read(randomProvider),
    );
    state = GameState(
      players: state.players,
      phase: RoundPhase.idle,
    );
    unawaited(saveSession());
    return true;
  }

  /// Picks the next unique round first, then enters [RoundPhase.spinning]
  /// so the animation stage lands deterministically on the engine's choice.
  void spin() {
    if (state.phase != RoundPhase.idle) return;
    final engine = _engine;
    if (engine == null) return;

    final next = engine.nextRound();
    if (next == null) {
      state = state.copyWith(
        clearCurrentRound: true,
        phase: RoundPhase.finished,
      );
      unawaited(saveSession());
      return;
    }

    state = state.copyWith(
      usedKeys: engine.usedKeys,
      history: engine.history,
      currentRound: next,
      phase: RoundPhase.spinning,
    );
    unawaited(saveSession());
  }

  /// Called when all three reels finish landing on [GameState.currentRound].
  void startReveal() {
    if (state.phase != RoundPhase.spinning) return;
    state = state.copyWith(phase: RoundPhase.revealing);
  }

  /// Called when the reveal animation finishes (or immediately on app resume).
  void completeReveal() {
    if (state.phase != RoundPhase.spinning &&
        state.phase != RoundPhase.revealing) {
      return;
    }
    state = state.copyWith(phase: RoundPhase.speaking);
    unawaited(saveSession());
  }

  /// Advances from the active round back to idle (or finished if all rounds used).
  void nextRound() {
    if (state.phase != RoundPhase.speaking) return;
    final engine = _engine;
    if (engine == null || engine.isFinished) {
      state = state.copyWith(
        clearCurrentRound: true,
        phase: RoundPhase.finished,
      );
      unawaited(saveSession());
      return;
    }
    state = state.copyWith(
      clearCurrentRound: true,
      phase: RoundPhase.idle,
    );
    unawaited(saveSession());
  }

  void endGame() {
    state = state.copyWith(
      clearCurrentRound: true,
      phase: RoundPhase.finished,
    );
    unawaited(saveSession());
  }

  /// Restarts with the same player roster and a fresh combination pool.
  void playAgain() {
    if (!state.canStart) return;
    startGame();
  }

  /// Clears active session progress and returns to player setup.
  void resetSessionKeepPlayers() {
    _engine = null;
    state = GameState(
      players: state.players,
      phase: RoundPhase.idle,
    );
    unawaited(ref.read(storageServiceProvider).clearGame());
  }

  int _nextAvailableColorIndex() {
    final used = state.players.map((p) => p.colorIndex).toSet();
    for (var i = 0; i < AppColors.ticketPalette.length; i++) {
      if (!used.contains(i)) return i;
    }
    return state.players.length % AppColors.ticketPalette.length;
  }
}
