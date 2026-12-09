import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../models/game_state.dart';
import '../models/player.dart';
import '../models/round.dart';
import '../theme/app_tokens.dart';
import 'count_drum.dart';
import 'looping_reel.dart';
import 'marquee_frame.dart';
import 'reveal_sequence.dart';

/// Imperative handle allowing [GameScreen] to request an interruptible early stop.
class SpinStageController {
  _SpinStageState? _state;

  void _attach(_SpinStageState state) => _state = state;
  void _detach(_SpinStageState state) {
    if (_state == state) _state = null;
  }

  Future<void> stopEarly() async {
    await _state?._stopEarly();
  }
}

/// Fairground stage containing the Speaker reel, Target reel, Count drum,
/// marquee frame, and reveal sequence overlay.
class SpinStage extends StatefulWidget {
  const SpinStage({
    super.key,
    required this.players,
    required this.phase,
    required this.targetRound,
    required this.stageController,
    required this.onSpinLanded,
    required this.onRevealCompleted,
    required this.onInterruptResumeSnap,
    this.reducedMotion = false,
    this.onTickCrossing,
    this.onReelLanded,
    this.onDrumLanded,
  });

  final List<Player> players;
  final RoundPhase phase;
  final Round? targetRound;
  final SpinStageController stageController;
  final VoidCallback onSpinLanded;
  final VoidCallback onRevealCompleted;
  final VoidCallback onInterruptResumeSnap;
  final bool reducedMotion;
  final VoidCallback? onTickCrossing;
  final VoidCallback? onReelLanded;
  final VoidCallback? onDrumLanded;

  @override
  State<SpinStage> createState() => _SpinStageState();
}

class _SpinStageState extends State<SpinStage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final LoopingReelController _speakerController = LoopingReelController();
  final LoopingReelController _targetController = LoopingReelController();
  final CountDrumController _drumController = CountDrumController();

  late final Ticker _marqueeTicker;
  late final AnimationController _flashController;
  late final AnimationController _shakeController;

  MarqueeMode _marqueeMode = MarqueeMode.idle;
  double _chasePhase = 0;
  Duration _lastElapsed = Duration.zero;
  double _speakerSpeed = 0;
  double _targetSpeed = 0;
  double _drumSpeed = 0;

  int _pendingLandings = 0;
  int _activeSpinToken = 0;
  Timer? _reducedMotionTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.stageController._attach(this);

    _marqueeTicker = createTicker(_onMarqueeTick);
    _flashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _marqueeMode = MarqueeMode.idle);
        }
      });
    _shakeController = AnimationController.unbounded(vsync: this);
  }

  @override
  void didUpdateWidget(covariant SpinStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stageController != widget.stageController) {
      oldWidget.stageController._detach(this);
      widget.stageController._attach(this);
    }

    final startedSpin = oldWidget.phase != RoundPhase.spinning &&
        widget.phase == RoundPhase.spinning &&
        widget.targetRound != null;
    if (startedSpin) {
      final round = widget.targetRound!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || widget.phase != RoundPhase.spinning) return;
        _startSpin(round);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (widget.phase == RoundPhase.spinning ||
          widget.phase == RoundPhase.revealing) {
        _snapAndComplete();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.stageController._detach(this);
    _reducedMotionTimer?.cancel();
    _marqueeTicker.dispose();
    _flashController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _onMarqueeTick(Duration elapsed) {
    final dtSec =
        ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;
    final maxSpeed = math.max(
      _speakerSpeed,
      math.max(_targetSpeed, _drumSpeed),
    );
    // Advance chase pattern in proportion to fastest live reel velocity.
    final chaseRate = (maxSpeed / 120.0).clamp(1.5, 18.0);
    setState(() {
      _chasePhase += chaseRate * dtSec;
    });
  }

  void _startSpin(Round round) {
    final speakerIdx =
        widget.players.indexWhere((p) => p.id == round.speakerId);
    final targetIdx = widget.players.indexWhere((p) => p.id == round.targetId);
    if (speakerIdx == -1 || targetIdx == -1) return;

    _activeSpinToken++;
    final token = _activeSpinToken;
    _reducedMotionTimer?.cancel();

    if (widget.reducedMotion) {
      _speakerController.snapTo(speakerIdx);
      _targetController.snapTo(targetIdx);
      _drumController.snapTo(round.count);
      _triggerLandingEffects(round.count);
      _reducedMotionTimer = Timer(const Duration(milliseconds: 250), () {
        if (!mounted || token != _activeSpinToken) return;
        widget.onSpinLanded();
      });
      return;
    }

    _pendingLandings = 3;
    _lastElapsed = Duration.zero;
    setState(() => _marqueeMode = MarqueeMode.spinning);
    if (!_marqueeTicker.isActive) {
      _marqueeTicker.start();
    }

    _speakerController
        .spinTo(
      targetIndex: speakerIdx,
      duration: const Duration(milliseconds: 2000),
    )
        .then((_) {
      if (!mounted || token != _activeSpinToken) return;
      widget.onReelLanded?.call();
      _handleComponentLanded(round.count, token);
    });

    _targetController
        .spinTo(
      targetIndex: targetIdx,
      duration: const Duration(milliseconds: 2600),
    )
        .then((_) {
      if (!mounted || token != _activeSpinToken) return;
      widget.onReelLanded?.call();
      _handleComponentLanded(round.count, token);
    });

    _drumController
        .spinTo(
      targetCount: round.count,
      duration: const Duration(milliseconds: 3200),
    )
        .then((_) {
      if (!mounted || token != _activeSpinToken) return;
      widget.onDrumLanded?.call();
      _handleComponentLanded(round.count, token);
    });
  }

  Future<void> _stopEarly() async {
    if (widget.phase != RoundPhase.spinning) return;
    await Future.wait([
      _speakerController.stopEarly(),
      _targetController.stopEarly(),
      _drumController.stopEarly(),
    ]);
  }

  void _snapAndComplete() {
    final round = widget.targetRound;
    if (round == null) return;
    _activeSpinToken++;
    _reducedMotionTimer?.cancel();
    _marqueeTicker.stop();

    final speakerIdx =
        widget.players.indexWhere((p) => p.id == round.speakerId);
    final targetIdx = widget.players.indexWhere((p) => p.id == round.targetId);
    if (speakerIdx != -1) _speakerController.snapTo(speakerIdx);
    if (targetIdx != -1) _targetController.snapTo(targetIdx);
    _drumController.snapTo(round.count);

    setState(() => _marqueeMode = MarqueeMode.idle);
    widget.onInterruptResumeSnap();
  }

  void _handleComponentLanded(int count, int token) {
    if (token != _activeSpinToken) return;
    _pendingLandings--;
    if (_pendingLandings > 0) return;

    _marqueeTicker.stop();
    _triggerLandingEffects(count);
    widget.onSpinLanded();
  }

  void _triggerLandingEffects(int count) {
    if (count == 7 && !widget.reducedMotion) {
      _marqueeMode = MarqueeMode.flashSeven;
      _flashController.duration = const Duration(milliseconds: 660);
      _shakeController.animateWith(
        SpringSimulation(AppSprings.kick, 6.0, 0.0, -40.0),
      );
    } else if (count == 1 && !widget.reducedMotion) {
      _marqueeMode = MarqueeMode.blinkOne;
      _flashController.duration = const Duration(milliseconds: 520);
    } else {
      _marqueeMode = MarqueeMode.flashOnce;
      _flashController.duration = const Duration(milliseconds: 420);
    }
    _flashController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final round = widget.targetRound;
    final speaker = round != null
        ? widget.players.where((p) => p.id == round.speakerId).firstOrNull
        : null;
    final target = round != null
        ? widget.players.where((p) => p.id == round.targetId).firstOrNull
        : null;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: widget.phase == RoundPhase.spinning ? _stopEarly : null,
      child: AnimatedBuilder(
        animation: Listenable.merge([_flashController, _shakeController]),
        builder: (context, child) {
          final shakeOffset =
              widget.reducedMotion ? 0.0 : _shakeController.value;
          return Transform.translate(
            offset: Offset(shakeOffset, 0),
            child: MarqueeFrame(
              chasePhase: _chasePhase,
              mode: _marqueeMode,
              flashProgress: _flashController.value,
              reducedMotion: widget.reducedMotion,
              child: child!,
            ),
          );
        },
        child: Stack(
          alignment: Alignment.center,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Reels: 9 of 12 columns (~75% width)
                Expanded(
                  flex: 9,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        "Who's talking",
                        style: AppTypography.label,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      LoopingReel(
                        key: const ValueKey('speaker_reel'),
                        players: widget.players,
                        direction: ReelDirection.left,
                        controller: _speakerController,
                        onTickCrossing: widget.onTickCrossing,
                        onSpeedChanged: (s) => _speakerSpeed = s,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Text(
                        "Who it's about",
                        style: AppTypography.label,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      LoopingReel(
                        key: const ValueKey('target_reel'),
                        players: widget.players,
                        direction: ReelDirection.right,
                        controller: _targetController,
                        onTickCrossing: widget.onTickCrossing,
                        onSpeedChanged: (s) => _targetSpeed = s,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                // Drum: 3 of 12 columns (~25% width)
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'How\nmany',
                        textAlign: TextAlign.center,
                        style: AppTypography.label,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Expanded(
                        child: CountDrum(
                          key: const ValueKey('count_drum'),
                          controller: _drumController,
                          onTickCrossing: widget.onTickCrossing,
                          onSpeedChanged: (s) => _drumSpeed = s,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (widget.phase == RoundPhase.revealing &&
                round != null &&
                speaker != null &&
                target != null)
              RevealSequence(
                speaker: speaker,
                target: target,
                count: round.count,
                reducedMotion: widget.reducedMotion,
                onCompleted: widget.onRevealCompleted,
              ),
          ],
        ),
      ),
    );
  }
}
