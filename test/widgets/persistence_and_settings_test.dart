import 'dart:math';

import 'package:five_things_roulette/app.dart';
import 'package:five_things_roulette/models/app_settings.dart';
import 'package:five_things_roulette/models/game_state.dart';
import 'package:five_things_roulette/models/player.dart';
import 'package:five_things_roulette/models/round.dart';
import 'package:five_things_roulette/services/feedback_service.dart';
import 'package:five_things_roulette/services/storage_service.dart';
import 'package:five_things_roulette/state/game_controller.dart';
import 'package:five_things_roulette/state/settings_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('LaunchScreen resumes saved session and skips already-used rounds',
      (WidgetTester tester) async {
    const players = [
      Player(id: 'p1', name: 'Aisha', colorIndex: 0),
      Player(id: 'p2', name: 'Rohan', colorIndex: 1),
    ];
    final preHistory = <Round>[
      const Round(number: 1, speakerId: 'p1', targetId: 'p2', count: 3),
    ];
    final savedState = GameState(
      players: players,
      usedKeys: {preHistory.first.key},
      history: preHistory,
      phase: RoundPhase.idle,
    );

    late ProviderContainer container;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          randomProvider.overrideWithValue(Random(11)),
          feedbackBackendProvider.overrideWithValue(const NoopSoundBackend()),
          initialSessionProvider.overrideWithValue(
            LoadedSessionResult(gameState: savedState),
          ),
        ],
        child: Consumer(
          builder: (context, ref, child) {
            container = ProviderScope.containerOf(context);
            return child!;
          },
          child: const FiveThingsApp(),
        ),
      ),
    );

    expect(find.text('1 of 14 rounds played'), findsOneWidget);
    await tester.tap(find.text('Resume game'));
    await tester.pumpAndSettle();

    expect(find.text('Ready • 14 rounds'), findsOneWidget);
    expect(container.read(gameControllerProvider).usedKeys.length, 1);

    // Play the remaining 13 rounds with reduced motion via SettingsSheet.
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reduced motion'));
    await tester.pump();
    expect(container.read(settingsControllerProvider).reducedMotionOverride, isTrue);

    await tester.tap(find.byTooltip('Close settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Spin'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(container.read(gameControllerProvider).phase, RoundPhase.speaking);
    expect(container.read(gameControllerProvider).usedKeys.length, 2);
  });

  testWidgets('LaunchScreen asks confirmation before New game over saved rounds',
      (WidgetTester tester) async {
    const players = [
      Player(id: 'p1', name: 'Aisha', colorIndex: 0),
      Player(id: 'p2', name: 'Rohan', colorIndex: 1),
    ];
    final savedState = GameState(
      players: players,
      usedKeys: const {'p1|p2|5'},
      history: const [
        Round(number: 1, speakerId: 'p1', targetId: 'p2', count: 5),
      ],
      phase: RoundPhase.idle,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          feedbackBackendProvider.overrideWithValue(const NoopSoundBackend()),
          initialSettingsProvider.overrideWithValue(const AppSettings()),
          initialSessionProvider.overrideWithValue(
            LoadedSessionResult(gameState: savedState),
          ),
        ],
        child: const FiveThingsApp(),
      ),
    );

    await tester.tap(find.text('New game'));
    await tester.pumpAndSettle();
    expect(find.text('Start a new game?'), findsOneWidget);

    await tester.tap(find.text('Start new'));
    await tester.pumpAndSettle();
    expect(find.text('Start game'), findsOneWidget);
  });
}
