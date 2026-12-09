import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/game_screen.dart';
import 'screens/launch_screen.dart';
import 'screens/recap_screen.dart';
import 'screens/setup_screen.dart';
import 'services/feedback_service.dart';
import 'state/game_controller.dart';
import 'theme/app_theme.dart';

abstract final class AppRoutes {
  static const String setup = '/setup';
  static const String game = '/game';
  static const String recap = '/recap';
}

class FiveThingsApp extends ConsumerStatefulWidget {
  const FiveThingsApp({super.key});

  @override
  ConsumerState<FiveThingsApp> createState() => _FiveThingsAppState();
}

class _FiveThingsAppState extends ConsumerState<FiveThingsApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(ref.read(feedbackServiceProvider).warmUp());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      unawaited(ref.read(gameControllerProvider.notifier).saveSession());
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialSession = ref.read(initialSessionProvider);
    final savedSession = initialSession.gameState;

    return MaterialApp(
      title: 'Five Things Roulette',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: savedSession != null
          ? LaunchScreen(savedSession: savedSession)
          : SetupScreen(showCorruptedNotice: initialSession.wasCorrupted),
      routes: {
        AppRoutes.setup: (_) => const SetupScreen(),
        AppRoutes.game: (_) => const GameScreen(),
        AppRoutes.recap: (_) => const RecapScreen(),
      },
    );
  }
}
