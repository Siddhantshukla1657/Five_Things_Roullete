import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app.dart';
import '../models/game_state.dart';
import '../services/storage_service.dart';
import '../state/game_controller.dart';
import '../theme/app_tokens.dart';

class LaunchScreen extends ConsumerWidget {
  const LaunchScreen({
    super.key,
    required this.savedSession,
  });

  final GameState savedSession;

  Future<void> _handleNewGame(BuildContext context, WidgetRef ref) async {
    if (savedSession.roundsPlayed > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.window,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.ticket),
            side: const BorderSide(color: AppColors.brass, width: 2),
          ),
          title: const Text('Start a new game?'),
          content: Text(
            'This clears your saved game (${savedSession.roundsPlayed} ${savedSession.roundsPlayed == 1 ? 'round' : 'rounds'} played).',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Start new'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    await ref.read(storageServiceProvider).clearGame();
    ref.read(gameControllerProvider.notifier).clearPlayers();
    if (context.mounted) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.setup);
    }
  }

  void _handleResume(BuildContext context, WidgetRef ref) {
    ref.read(gameControllerProvider.notifier).restoreSession(savedSession);
    final route = savedSession.phase == RoundPhase.finished
        ? AppRoutes.recap
        : AppRoutes.game;
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerNames = savedSession.players.map((p) => p.name).join(', ');

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppConstraints.maxContentWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/images/logo.png',
                      height: 150,
                      semanticLabel: 'Five Things Roulette',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'Saved session found on this device',
                    textAlign: TextAlign.center,
                    style: AppTypography.label,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.brass,
                      borderRadius: BorderRadius.circular(AppRadii.banner),
                      border: Border.all(color: AppColors.ink, width: 3),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.ink,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: AppColors.ink,
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${savedSession.roundsPlayed} of ${savedSession.totalRounds} rounds played',
                            textAlign: TextAlign.center,
                            style: AppTypography.bannerSentence,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${savedSession.players.length} players: $playerNames',
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.label,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  SizedBox(
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: () => _handleResume(context, ref),
                      icon: const Icon(
                        Symbols.refresh_rounded,
                        weight: 600,
                      ),
                      label: const Text('Resume game'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 50,
                    child: OutlinedButton(
                      onPressed: () => _handleNewGame(context, ref),
                      child: const Text('New game'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
