import 'dart:collection';
import 'dart:math';

import '../models/player.dart';
import '../models/round.dart';
import '../models/round_prompts.dart';
import '../theme/app_tokens.dart';

/// Pure Dart game engine that picks unique (speaker, target, count) rounds.
class RoundEngine {
  RoundEngine({
    required List<Player> players,
    Set<String>? usedKeys,
    List<Round>? history,
    Random? random,
  })  : _players = List.unmodifiable(players),
        _usedKeys = <String>{...?usedKeys},
        _history = <Round>[...?history],
        _random = random ?? Random() {
    if (_players.length < AppConstraints.minPlayers ||
        _players.length > AppConstraints.maxPlayers) {
      throw ArgumentError.value(
        _players.length,
        'players.length',
        'Player count must be between ${AppConstraints.minPlayers} and ${AppConstraints.maxPlayers}.',
      );
    }
    final ids = _players.map((p) => p.id).toSet();
    if (ids.length != _players.length) {
      throw ArgumentError('Player IDs must be unique.');
    }
  }

  static const int _maxRandomAttempts = 20;

  final List<Player> _players;
  final Set<String> _usedKeys;
  final List<Round> _history;
  final Random _random;

  List<Player> get players => _players;

  Set<String> get usedKeys => UnmodifiableSetView(_usedKeys);

  List<Round> get history => UnmodifiableListView(_history);

  int get totalRounds =>
      _players.length * (_players.length - 1) * AppConstraints.maxCount;

  bool get isFinished => _usedKeys.length >= totalRounds;

  int get remainingRounds => totalRounds - _usedKeys.length;

  /// Picks the next unique round, or returns `null` when all combinations are used.
  Round? nextRound() {
    if (isFinished) return null;

    final chosen = _pickRandomAttempt() ?? _pickFromUnused();
    if (chosen == null) return null;

    final round = Round(
      number: _history.length + 1,
      speakerId: chosen.$1.id,
      targetId: chosen.$2.id,
      count: chosen.$3,
      promptPhrase: _pickPromptPhrase(),
    );
    _usedKeys.add(round.key);
    _history.add(round);
    return round;
  }

  /// Removes and returns the most recent round so its combination can be drawn again.
  Round? undoLast() {
    if (_history.isEmpty) return null;
    final removed = _history.removeLast();
    _usedKeys.remove(removed.key);
    return removed;
  }

  (Player, Player, int)? _pickRandomAttempt() {
    final playerCount = _players.length;
    for (var attempt = 0; attempt < _maxRandomAttempts; attempt++) {
      final speakerIdx = _random.nextInt(playerCount);
      final targetOffset = 1 + _random.nextInt(playerCount - 1);
      final targetIdx = (speakerIdx + targetOffset) % playerCount;
      final speaker = _players[speakerIdx];
      final target = _players[targetIdx];
      final count = AppConstraints.minCount +
          _random.nextInt(AppConstraints.maxCount - AppConstraints.minCount + 1);

      final key = Round.combinationKey(speaker.id, target.id, count);
      if (!_usedKeys.contains(key)) {
        return (speaker, target, count);
      }
    }
    return null;
  }

  (Player, Player, int)? _pickFromUnused() {
    final unused = <(Player, Player, int)>[];
    for (final speaker in _players) {
      for (final target in _players) {
        if (speaker.id == target.id) continue;
        for (var count = AppConstraints.minCount;
            count <= AppConstraints.maxCount;
            count++) {
          final key = Round.combinationKey(speaker.id, target.id, count);
          if (!_usedKeys.contains(key)) {
            unused.add((speaker, target, count));
          }
        }
      }
    }
    if (unused.isEmpty) return null;
    return unused[_random.nextInt(unused.length)];
  }

  String _pickPromptPhrase() {
    const options = RoundPrompts.all;
    if (options.length <= 1) return options.first;
    final previous = _history.isNotEmpty ? _history.last.promptPhrase : null;
    final pool = previous == null
        ? options
        : options.where((phrase) => phrase != previous).toList();
    return pool[_random.nextInt(pool.length)];
  }
}
