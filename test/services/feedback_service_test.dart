import 'package:five_things_roulette/models/app_settings.dart';
import 'package:five_things_roulette/services/feedback_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeBackend implements SoundBackend {
  int ticks = 0;
  int lightLands = 0;
  int heavyLands = 0;
  int cheers = 0;

  @override
  Future<void> preload() async {}

  @override
  Future<void> playTick() async => ticks++;

  @override
  Future<void> playLand({required bool isHeavy}) async {
    if (isHeavy) {
      heavyLands++;
    } else {
      lightLands++;
    }
  }

  @override
  Future<void> playCheer() async => cheers++;

  @override
  void dispose() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('FeedbackService throttles ticks and respects sound settings', () {
    var now = DateTime(2026, 12, 9, 12, 0, 0);
    var settings = const AppSettings(soundEnabled: true, hapticsEnabled: false);
    final backend = _FakeBackend();

    final service = FeedbackService(
      readSettings: () => settings,
      backend: backend,
      clock: () => now,
    );

    service.tick();
    now = now.add(const Duration(milliseconds: 20));
    service.tick(); // throttled (< 50ms)
    now = now.add(const Duration(milliseconds: 35));
    service.tick(); // allowed (>= 55ms elapsed)
    expect(backend.ticks, 2);

    settings = settings.copyWith(soundEnabled: false);
    now = now.add(const Duration(milliseconds: 100));
    service.tick();
    expect(backend.ticks, 2);
  });

  test('FeedbackService plays heavy drum land and cheer only on seven', () {
    const settings = AppSettings(soundEnabled: true, hapticsEnabled: false);
    final backend = _FakeBackend();
    final service = FeedbackService(
      readSettings: () => settings,
      backend: backend,
    );

    service.landed(isHeavy: false);
    service.landed(isHeavy: true);
    service.celebrate(isSeven: false);
    service.celebrate(isSeven: true);

    expect(backend.lightLands, 1);
    expect(backend.heavyLands, 1);
    expect(backend.cheers, 1);
  });
}
