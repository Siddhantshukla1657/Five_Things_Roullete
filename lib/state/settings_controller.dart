import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_settings.dart';
import '../services/storage_service.dart';

/// Preloaded settings from [main], defaulting cleanly in tests.
final initialSettingsProvider = Provider<AppSettings?>((ref) => null);

final settingsControllerProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

/// Manages persisted user preferences for sound, haptics, reduced motion, and layout.
class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final preloaded = ref.read(initialSettingsProvider);
    if (preloaded != null) {
      return preloaded;
    }
    unawaited(_load());
    return const AppSettings();
  }

  Future<void> _load() async {
    final loaded = await ref.read(storageServiceProvider).loadSettings();
    if (ref.mounted) {
      state = loaded;
    }
  }

  Future<void> setSoundEnabled(bool value) async {
    state = state.copyWith(soundEnabled: value);
    await ref.read(storageServiceProvider).saveSettings(state);
  }

  Future<void> setHapticsEnabled(bool value) async {
    state = state.copyWith(hapticsEnabled: value);
    await ref.read(storageServiceProvider).saveSettings(state);
  }

  Future<void> setReducedMotionOverride(bool? value) async {
    state = value == null
        ? state.copyWith(clearReducedMotionOverride: true)
        : state.copyWith(reducedMotionOverride: value);
    await ref.read(storageServiceProvider).saveSettings(state);
  }

  Future<void> setLeftHandedLayout(bool value) async {
    state = state.copyWith(leftHandedLayout: value);
    await ref.read(storageServiceProvider).saveSettings(state);
  }
}
