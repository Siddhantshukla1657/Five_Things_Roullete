import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../models/game_state.dart';
import '../services/feedback_service.dart';
import '../state/game_controller.dart';
import '../state/settings_controller.dart';
import '../theme/app_tokens.dart';
import '../widgets/arcade_spin_button.dart';
import '../widgets/brass_banner.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/spin_stage.dart';

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen>
    with SingleTickerProviderStateMixin {
  final SpinStageController _stageController = SpinStageController();
  late final ConfettiController _confettiController;
  late final AnimationController _confettiWindowController;
  bool _allDotsFilled = false;
  bool _confettiActive = false;
  int _confettiParticles = 12;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(milliseconds: 500),
    );
    _confettiWindowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          _confettiController.stop();
          setState(() => _confettiActive = false);
        }
      });
  }

  @override
  void dispose() {
    _confettiWindowController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  void _triggerCelebration({
    required int count,
    required bool reducedMotion,
  }) {
    final isSeven = count == AppConstraints.maxCount;
    ref.read(feedbackServiceProvider).celebrate(isSeven: isSeven);
    if (reducedMotion) return;

    setState(() {
      _confettiParticles = isSeven ? 32 : 12;
      _confettiActive = true;
    });
    _confettiWindowController.duration =
        Duration(milliseconds: isSeven ? 1400 : 900);
    _confettiWindowController.forward(from: 0);
    _confettiController.stop();
    _confettiController.play();
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final settings = ref.watch(settingsControllerProvider);
    final feedback = ref.read(feedbackServiceProvider);
    final reducedMotion =
        settings.resolveReducedMotion(MediaQuery.disableAnimationsOf(context));

    ref.listen<RoundPhase>(
      gameControllerProvider.select((s) => s.phase),
      (previous, next) {
        if (next != RoundPhase.speaking && _allDotsFilled) {
          setState(() => _allDotsFilled = false);
        }
        if (previous == RoundPhase.revealing && next == RoundPhase.speaking) {
          final count = ref.read(gameControllerProvider).currentRound?.count ?? 0;
          if (count > 0) {
            _triggerCelebration(count: count, reducedMotion: reducedMotion);
          }
        }
      },
    );

    final round = gameState.currentRound;
    final speaker =
        round != null ? gameState.playerById(round.speakerId) : null;
    final target = round != null ? gameState.playerById(round.targetId) : null;

    final counterLabel = round != null
        ? 'Round ${round.number} of ${gameState.totalRounds}'
        : gameState.phase == RoundPhase.finished
            ? 'Played ${gameState.roundsPlayed} of ${gameState.totalRounds}'
            : 'Ready • ${gameState.totalRounds} rounds';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Settings',
          onPressed: () => showSettingsSheet(context),
          icon: const Icon(
            Symbols.settings_rounded,
            weight: 600,
            color: AppColors.brass,
          ),
        ),
        title: Text(
          counterLabel,
          style: AppTypography.label.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Game options',
            icon: const Icon(
              Symbols.more_vert_rounded,
              weight: 600,
              color: AppColors.brass,
            ),
            color: AppColors.window,
            onSelected: (value) {
              if (value == 'end') {
                controller.endGame();
                Navigator.of(context).pushReplacementNamed(AppRoutes.recap);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'end',
                child: Text('End game'),
              ),
            ],
          ),
        ],
      ),
      body: Stack(
        alignment: Alignment.topCenter,
        children: [
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isLandscape =
                    constraints.maxWidth > constraints.maxHeight &&
                        constraints.maxWidth >= 560;

                final stage = SpinStage(
                  players: gameState.players,
                  phase: gameState.phase,
                  targetRound: round,
                  stageController: _stageController,
                  reducedMotion: reducedMotion,
                  onTickCrossing: feedback.tick,
                  onReelLanded: () => feedback.landed(isHeavy: false),
                  onDrumLanded: () => feedback.landed(isHeavy: true),
                  onSpinLanded: controller.startReveal,
                  onRevealCompleted: controller.completeReveal,
                  onInterruptResumeSnap: controller.completeReveal,
                );

                final banner = BrassBanner(
                  phase: gameState.phase,
                  roundsPlayed: gameState.roundsPlayed,
                  round: round,
                  speaker: speaker,
                  target: target,
                  onDotTapped: feedback.dotTick,
                  onDotsFilledChanged: (filled) {
                    final total = round?.count ?? 0;
                    final done = total > 0 && filled >= total;
                    if (done != _allDotsFilled) {
                      setState(() => _allDotsFilled = done);
                    }
                  },
                );

                final actionAlignment = settings.leftHandedLayout &&
                        (gameState.phase == RoundPhase.speaking ||
                            gameState.phase == RoundPhase.finished)
                    ? Alignment.centerLeft
                    : Alignment.center;

                final actionZone = Align(
                  alignment: actionAlignment,
                  child: _ActionZone(
                    gameState: gameState,
                    allDotsFilled: _allDotsFilled,
                    onSpin: controller.spin,
                    onStop: _stageController.stopEarly,
                    onNext: controller.nextRound,
                    onSeeRecap: () {
                      Navigator.of(context)
                          .pushReplacementNamed(AppRoutes.recap);
                    },
                  ),
                );

                if (isLandscape) {
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 7,
                              child: stage,
                            ),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(
                              flex: 5,
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: Center(
                                      child:
                                          SingleChildScrollView(child: banner),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  actionZone,
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppConstraints.maxContentWidth,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: stage),
                          const SizedBox(height: AppSpacing.md),
                          banner,
                          const SizedBox(height: AppSpacing.lg),
                          SizedBox(
                            height: 108,
                            child: actionZone,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_confettiActive)
            IgnorePointer(
              child: ConfettiWidget(
                confettiController: _confettiController,
                blastDirection: math.pi / 2,
                blastDirectionality: BlastDirectionality.explosive,
                emissionFrequency: 0.35,
                numberOfParticles: _confettiParticles,
                gravity: 0.35,
                shouldLoop: false,
                colors: const [
                  AppColors.lamp,
                  AppColors.arcadeRed,
                  AppColors.brass,
                  Color(0xFF3FD8E0),
                  Color(0xFF4FE3A1),
                  Color(0xFFFF8FBF),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ActionZone extends StatelessWidget {
  const _ActionZone({
    required this.gameState,
    required this.allDotsFilled,
    required this.onSpin,
    required this.onStop,
    required this.onNext,
    required this.onSeeRecap,
  });

  final GameState gameState;
  final bool allDotsFilled;
  final VoidCallback onSpin;
  final VoidCallback onStop;
  final VoidCallback onNext;
  final VoidCallback onSeeRecap;

  @override
  Widget build(BuildContext context) {
    switch (gameState.phase) {
      case RoundPhase.idle:
        return ArcadeSpinButton(
          label: 'Spin',
          enabled: true,
          onPressed: onSpin,
        );
      case RoundPhase.spinning:
        return ArcadeSpinButton(
          label: 'Stop',
          enabled: true,
          onPressed: onStop,
        );
      case RoundPhase.revealing:
        return ArcadeSpinButton(
          label: 'Spin',
          enabled: false,
          onPressed: () {},
        );
      case RoundPhase.speaking:
        final label = gameState.isExhausted ? 'Finish game' : 'Next round';
        return SizedBox(
          width: 240,
          height: 54,
          child: allDotsFilled
              ? ElevatedButton(
                  onPressed: onNext,
                  child: Text(label),
                )
              : OutlinedButton(
                  onPressed: onNext,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.window,
                    foregroundColor: AppColors.chalk,
                    side: const BorderSide(color: AppColors.lamp, width: 2),
                  ),
                  child: Text(label),
                ),
        );
      case RoundPhase.finished:
        return SizedBox(
          width: 240,
          height: 54,
          child: ElevatedButton(
            onPressed: onSeeRecap,
            child: const Text('See recap'),
          ),
        );
    }
  }
}
