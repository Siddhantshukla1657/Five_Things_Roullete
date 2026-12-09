import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_settings.dart';
import '../state/settings_controller.dart';

final feedbackBackendProvider = Provider<SoundBackend>((ref) {
  final backend = AudioPlayersSoundBackend();
  ref.onDispose(backend.dispose);
  return backend;
});

final feedbackServiceProvider = Provider<FeedbackService>((ref) {
  return FeedbackService(
    readSettings: () => ref.read(settingsControllerProvider),
    backend: ref.read(feedbackBackendProvider),
  );
});

abstract interface class SoundBackend {
  Future<void> preload();
  Future<void> playTick();
  Future<void> playLand({required bool isHeavy});
  Future<void> playCheer();
  void dispose();
}

class NoopSoundBackend implements SoundBackend {
  const NoopSoundBackend();

  @override
  Future<void> preload() async {}

  @override
  Future<void> playTick() async {}

  @override
  Future<void> playLand({required bool isHeavy}) async {}

  @override
  Future<void> playCheer() async {}

  @override
  void dispose() {}
}

class AudioPlayersSoundBackend implements SoundBackend {
  AudioPlayer? _tickPlayer;
  AudioPlayer? _landPlayer;
  AudioPlayer? _drumLandPlayer;
  AudioPlayer? _cheerPlayer;
  bool _preloaded = false;
  bool _disabled = false;

  @override
  Future<void> preload() async {
    if (_preloaded || _disabled) return;
    try {
      _tickPlayer = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      _landPlayer = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      _drumLandPlayer = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      _cheerPlayer = AudioPlayer()..setReleaseMode(ReleaseMode.stop);

      await Future.wait([
        _tickPlayer!.setSource(AssetSource('audio/tick.wav')),
        _landPlayer!.setSource(AssetSource('audio/land.wav')),
        _drumLandPlayer!.setSource(AssetSource('audio/drum_land.wav')),
        _cheerPlayer!.setSource(AssetSource('audio/cheer.wav')),
      ]);
      _preloaded = true;
    } catch (_) {
      _disabled = true;
    }
  }

  Future<void> _playAsset(AudioPlayer? player, String asset) async {
    if (_disabled || player == null) return;
    try {
      await player.stop();
      await player.play(AssetSource(asset));
    } catch (_) {
      // Ignore platform audio failures (e.g. muted hardware or test bindings).
    }
  }

  @override
  Future<void> playTick() async {
    await preload();
    await _playAsset(_tickPlayer, 'audio/tick.wav');
  }

  @override
  Future<void> playLand({required bool isHeavy}) async {
    await preload();
    if (isHeavy) {
      await _playAsset(_drumLandPlayer, 'audio/drum_land.wav');
    } else {
      await _playAsset(_landPlayer, 'audio/land.wav');
    }
  }

  @override
  Future<void> playCheer() async {
    await preload();
    await _playAsset(_cheerPlayer, 'audio/cheer.wav');
  }

  @override
  void dispose() {
    _tickPlayer?.dispose();
    _landPlayer?.dispose();
    _drumLandPlayer?.dispose();
    _cheerPlayer?.dispose();
  }
}

/// Coordinates sound effects and tactile haptics while respecting user settings.
class FeedbackService {
  FeedbackService({
    required this._readSettings,
    required this._backend,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const Duration _tickCooldown = Duration(milliseconds: 50); // <= 20/s

  final AppSettings Function() _readSettings;
  final SoundBackend _backend;
  final DateTime Function() _clock;
  DateTime _lastTickAt = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> warmUp() => _backend.preload();

  /// Plays a marker-crossing tick and light haptic, throttled to ~20/sec.
  void tick() {
    final now = _clock();
    if (now.difference(_lastTickAt) < _tickCooldown) return;
    _lastTickAt = now;

    final settings = _readSettings();
    if (settings.soundEnabled) {
      unawaited(_backend.playTick());
    }
    if (settings.hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.selectionClick));
    }
  }

  /// Plays a crisp dot-fill tick + light impact.
  void dotTick() {
    final settings = _readSettings();
    if (settings.soundEnabled) {
      unawaited(_backend.playTick());
    }
    if (settings.hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.lightImpact));
    }
  }

  /// Plays a reel or count-drum landing sound and haptic impact.
  void landed({required bool isHeavy}) {
    final settings = _readSettings();
    if (settings.soundEnabled) {
      unawaited(_backend.playLand(isHeavy: isHeavy));
    }
    if (settings.hapticsEnabled) {
      unawaited(
        _safeHaptic(
          isHeavy ? HapticFeedback.heavyImpact : HapticFeedback.mediumImpact,
        ),
      );
    }
  }

  /// Plays celebratory cheer audio when a round completes (especially on a 7).
  void celebrate({required bool isSeven}) {
    final settings = _readSettings();
    if (isSeven && settings.soundEnabled) {
      unawaited(_backend.playCheer());
    }
  }

  Future<void> _safeHaptic(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // Silently ignore on devices/platforms without haptic hardware.
    }
  }
}
