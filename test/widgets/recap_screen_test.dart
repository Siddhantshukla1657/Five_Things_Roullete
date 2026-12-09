import 'package:five_things_roulette/models/game_state.dart';
import 'package:five_things_roulette/models/player.dart';
import 'package:five_things_roulette/models/round.dart';
import 'package:five_things_roulette/screens/recap_screen.dart';
import 'package:five_things_roulette/state/game_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SeededGameController extends GameController {
  _SeededGameController(this._initial);
  final GameState _initial;

  @override
  GameState build() => _initial;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('RecapStats handles ties and computes top speaker, target, and max count',
      () {
    const players = [
      Player(id: 'p1', name: 'Aisha', colorIndex: 0),
      Player(id: 'p2', name: 'Rohan', colorIndex: 1),
      Player(id: 'p3', name: 'Maya', colorIndex: 2),
    ];
    const history = [
      Round(number: 1, speakerId: 'p1', targetId: 'p2', count: 7),
      Round(number: 2, speakerId: 'p2', targetId: 'p1', count: 7),
      Round(number: 3, speakerId: 'p3', targetId: 'p2', count: 3),
    ];

    final stats = RecapStats.fromHistory(players, history);
    expect(stats.totalRounds, 3);
    expect(stats.mostSpokenCount, 1);
    expect(stats.mostSpokenPlayers.map((p) => p.name), ['Aisha', 'Rohan', 'Maya']);
    expect(stats.mostTalkedAboutCount, 2);
    expect(stats.mostTalkedAboutPlayers.map((p) => p.name), ['Rohan']);
    expect(stats.highestCount, 7);
    expect(stats.highestCountPlayers.map((p) => p.name), ['Aisha', 'Rohan']);
  });

  testWidgets('RecapScreen displays zero-rounds state cleanly',
      (WidgetTester tester) async {
    const emptyState = GameState(
      players: [
        Player(id: 'p1', name: 'Aisha', colorIndex: 0),
        Player(id: 'p2', name: 'Rohan', colorIndex: 1),
      ],
      phase: RoundPhase.finished,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          gameControllerProvider
              .overrideWith(() => _SeededGameController(emptyState)),
        ],
        child: const MaterialApp(home: RecapScreen()),
      ),
    );

    expect(find.text('No rounds played yet'), findsOneWidget);
    expect(find.text('Spoke the most'), findsNothing);
  });

  testWidgets('RecapScreen renders stats and stores rating selection',
      (WidgetTester tester) async {
    const players = [
      Player(id: 'p1', name: 'Aisha', colorIndex: 0),
      Player(id: 'p2', name: 'Rohan', colorIndex: 1),
    ];
    const history = [
      Round(number: 1, speakerId: 'p1', targetId: 'p2', count: 6),
      Round(number: 2, speakerId: 'p1', targetId: 'p2', count: 2),
    ];
    final state = GameState(
      players: players,
      usedKeys: {history[0].key, history[1].key},
      history: history,
      phase: RoundPhase.finished,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          gameControllerProvider
              .overrideWith(() => _SeededGameController(state)),
        ],
        child: const MaterialApp(home: RecapScreen()),
      ),
    );

    expect(find.text('2 rounds played'), findsOneWidget);
    expect(find.text('Aisha (2)'), findsOneWidget);
    expect(find.text('Rohan (2)'), findsOneWidget);
    expect(find.text('6 • Aisha'), findsOneWidget);

    final amazing = find.bySemanticsLabel('Rate game Amazing');
    await tester.ensureVisible(amazing);
    await tester.tap(amazing);
    await tester.pump();
    expect(find.text('Thanks for rating!'), findsOneWidget);
  });
}
