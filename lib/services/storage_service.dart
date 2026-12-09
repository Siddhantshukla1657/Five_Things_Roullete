import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/game_state.dart';
import '../models/player.dart';
import '../models/round.dart';
import '../theme/app_tokens.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

class GameRatingEntry {
  const GameRatingEntry({
    required this.rating,
    required this.roundsPlayed,
    required this.playerCount,
    required this.timestampIso,
  });

  final String rating; // 'meh', 'good', 'great'
  final int roundsPlayed;
  final int playerCount;
  final String timestampIso;

  Map<String, dynamic> toJson() => {
        'rating': rating,
        'roundsPlayed': roundsPlayed,
        'playerCount': playerCount,
        'timestampIso': timestampIso,
      };

  factory GameRatingEntry.fromJson(Map<String, dynamic> json) {
    return GameRatingEntry(
      rating: json['rating'] as String,
      roundsPlayed: (json['roundsPlayed'] as num).toInt(),
      playerCount: (json['playerCount'] as num).toInt(),
      timestampIso: json['timestampIso'] as String,
    );
  }
}

class LoadedSessionResult {
  const LoadedSessionResult({
    this.gameState,
    this.wasCorrupted = false,
  });

  final GameState? gameState;
  final bool wasCorrupted;
}

/// Local JSON persistence over [SharedPreferences] for session, settings, and ratings.
class StorageService {
  StorageService({
    Future<SharedPreferences> Function()? prefsFactory,
  }) : _prefsFactory = prefsFactory ?? SharedPreferences.getInstance;

  static const int _schemaVersion = 1;
  static const String activeSessionKey = 'five_things_active_session_v1';
  static const String settingsKey = 'five_things_settings_v1';
  static const String ratingsKey = 'five_things_ratings_v1';

  final Future<SharedPreferences> Function() _prefsFactory;

  Future<SharedPreferences?> _safePrefs() async {
    try {
      return await _prefsFactory();
    } catch (_) {
      return null;
    }
  }

  Future<void> saveGame(GameState state) async {
    final prefs = await _safePrefs();
    if (prefs == null) return;

    if (state.players.length < AppConstraints.minPlayers) {
      await prefs.remove(activeSessionKey);
      return;
    }

    final payload = <String, dynamic>{
      'schemaVersion': _schemaVersion,
      'players': state.players.map((p) => p.toJson()).toList(),
      'usedKeys': state.usedKeys.toList(),
      'history': state.history.map((r) => r.toJson()).toList(),
      'currentRound': state.currentRound?.toJson(),
      'phase': state.phase.name,
    };

    await prefs.setString(activeSessionKey, jsonEncode(payload));
  }

  Future<LoadedSessionResult> loadGame() async {
    final prefs = await _safePrefs();
    if (prefs == null) return const LoadedSessionResult();

    final raw = prefs.getString(activeSessionKey);
    if (raw == null || raw.isEmpty) {
      return const LoadedSessionResult();
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Session root must be a JSON object');
      }
      if (decoded['schemaVersion'] != _schemaVersion) {
        throw const FormatException('Unsupported session schema version');
      }

      final rawPlayers = decoded['players'];
      if (rawPlayers is! List ||
          rawPlayers.length < AppConstraints.minPlayers ||
          rawPlayers.length > AppConstraints.maxPlayers) {
        throw const FormatException('Invalid players list');
      }

      final players = rawPlayers
          .map((item) => Player.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
      final playerIds = players.map((p) => p.id).toSet();
      if (playerIds.length != players.length) {
        throw const FormatException('Duplicate player IDs');
      }

      final rawUsedKeys = decoded['usedKeys'];
      if (rawUsedKeys is! List) {
        throw const FormatException('Invalid usedKeys');
      }
      final usedKeys = rawUsedKeys.map((e) => e as String).toSet();

      final rawHistory = decoded['history'];
      if (rawHistory is! List) {
        throw const FormatException('Invalid history');
      }
      final history = rawHistory
          .map((item) => Round.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();

      for (final r in history) {
        if (!playerIds.contains(r.speakerId) ||
            !playerIds.contains(r.targetId) ||
            r.speakerId == r.targetId ||
            r.count < AppConstraints.minCount ||
            r.count > AppConstraints.maxCount) {
          throw const FormatException('Invalid round in history');
        }
      }

      Round? currentRound;
      final rawCurrent = decoded['currentRound'];
      if (rawCurrent != null) {
        currentRound =
            Round.fromJson(Map<String, dynamic>.from(rawCurrent as Map));
        if (!playerIds.contains(currentRound.speakerId) ||
            !playerIds.contains(currentRound.targetId) ||
            currentRound.speakerId == currentRound.targetId ||
            currentRound.count < AppConstraints.minCount ||
            currentRound.count > AppConstraints.maxCount) {
          throw const FormatException('Invalid currentRound');
        }
      }

      final phaseName = decoded['phase'] as String? ?? RoundPhase.idle.name;
      var phase = RoundPhase.values.firstWhere(
        (p) => p.name == phaseName,
        orElse: () => RoundPhase.idle,
      );

      // Normalize transient animation phases on cold restore.
      if (phase == RoundPhase.spinning || phase == RoundPhase.revealing) {
        phase =
            currentRound != null ? RoundPhase.speaking : RoundPhase.idle;
      }

      return LoadedSessionResult(
        gameState: GameState(
          players: players,
          usedKeys: usedKeys,
          history: history,
          currentRound: currentRound,
          phase: phase,
        ),
      );
    } catch (_) {
      await prefs.remove(activeSessionKey);
      return const LoadedSessionResult(wasCorrupted: true);
    }
  }

  Future<void> clearGame() async {
    final prefs = await _safePrefs();
    await prefs?.remove(activeSessionKey);
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await _safePrefs();
    if (prefs == null) return;
    await prefs.setString(settingsKey, jsonEncode(settings.toJson()));
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await _safePrefs();
    if (prefs == null) return const AppSettings();

    final raw = prefs.getString(settingsKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const AppSettings();
      return AppSettings.fromJson(decoded);
    } catch (_) {
      await prefs.remove(settingsKey);
      return const AppSettings();
    }
  }

  Future<void> appendRating(GameRatingEntry entry) async {
    final prefs = await _safePrefs();
    if (prefs == null) return;
    final existing = await loadRatings();
    final updated = [...existing, entry];
    await prefs.setString(
      ratingsKey,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<GameRatingEntry>> loadRatings() async {
    final prefs = await _safePrefs();
    if (prefs == null) return const [];
    final raw = prefs.getString(ratingsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .map(
            (e) =>
                GameRatingEntry.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    } catch (_) {
      await prefs.remove(ratingsKey);
      return const [];
    }
  }
}
