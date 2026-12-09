import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'services/storage_service.dart';
import 'state/game_controller.dart';
import 'state/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = StorageService();
  final initialSession = await storage.loadGame();
  final initialSettings = await storage.loadSettings();

  runApp(
    ProviderScope(
      overrides: [
        initialSessionProvider.overrideWithValue(initialSession),
        initialSettingsProvider.overrideWithValue(initialSettings),
      ],
      child: const FiveThingsApp(),
    ),
  );
}
