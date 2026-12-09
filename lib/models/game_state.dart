import '../theme/app_tokens.dart';
import 'player.dart';
import 'round.dart';
import 'round_prompts.dart';

/// Lifecycle phase of the current game screen.
enum RoundPhase {
  idle,
  spinning,
  revealing,
  speaking,
  finished,
}

/// Complete state of a Five Things Roulette session.
class GameState {
  const GameState({
    this.players = const [],
    this.usedKeys = const {},
    this.history = const [],
    this.currentRound,
    this.phase = RoundPhase.idle,
  });

  final List<Player> players;
  final Set<String> usedKeys;
  final List<Round> history;
  final Round? currentRound;
  final RoundPhase phase;

  int get totalRounds {
    final p = players.length;
    if (p < AppConstraints.minPlayers) return 0;
    return p * (p - 1) * RoundPrompts.all.length;
  }

  int get roundsPlayed => history.length;

  int get remainingRounds => (totalRounds - usedKeys.length).clamp(0, totalRounds);

  bool get canStart => players.length >= AppConstraints.minPlayers;

  bool get isExhausted => totalRounds > 0 && usedKeys.length >= totalRounds;

  Player? playerById(String id) {
    for (final player in players) {
      if (player.id == id) return player;
    }
    return null;
  }

  GameState copyWith({
    List<Player>? players,
    Set<String>? usedKeys,
    List<Round>? history,
    Round? currentRound,
    bool clearCurrentRound = false,
    RoundPhase? phase,
  }) {
    return GameState(
      players: players ?? this.players,
      usedKeys: usedKeys ?? this.usedKeys,
      history: history ?? this.history,
      currentRound:
          clearCurrentRound ? null : (currentRound ?? this.currentRound),
      phase: phase ?? this.phase,
    );
  }
}
