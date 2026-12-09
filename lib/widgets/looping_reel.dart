import 'dart:async';

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../models/player.dart';
import '../theme/app_tokens.dart';
import 'ticket_card.dart';

enum ReelDirection { left, right }

/// Controls one [LoopingReel] so [SpinStage] can trigger spins and interruptible stops.
class LoopingReelController {
  _LoopingReelState? _state;

  void _attach(_LoopingReelState state) => _state = state;
  void _detach(_LoopingReelState state) {
    if (_state == state) _state = null;
  }

  /// Spins from current position to land centered on [targetIndex].
  Future<void> spinTo({
    required int targetIndex,
    required Duration duration,
  }) async {
    await _state?._spinTo(targetIndex: targetIndex, duration: duration);
  }

  /// Interrupts the current spin smoothly from its live position & velocity.
  Future<void> stopEarly() async {
    await _state?._stopEarly();
  }

  /// Snaps immediately to [targetIndex] without animation (background resume / reduced motion).
  void snapTo(int targetIndex) {
    _state?._snapTo(targetIndex);
  }
}

/// Horizontal looping strip of player tickets with center emphasis and side dimming.
class LoopingReel extends StatefulWidget {
  const LoopingReel({
    super.key,
    required this.players,
    required this.direction,
    required this.controller,
    this.itemExtent = 132.0,
    this.onTickCrossing,
    this.onSpeedChanged,
    this.onLanded,
  });

  final List<Player> players;
  final ReelDirection direction;
  final LoopingReelController controller;
  final double itemExtent;
  final VoidCallback? onTickCrossing;
  final ValueChanged<double>? onSpeedChanged;
  final VoidCallback? onLanded;

  @override
  State<LoopingReel> createState() => _LoopingReelState();
}

class _LoopingReelState extends State<LoopingReel>
    with TickerProviderStateMixin {
  static const int _virtualItemCount = 100000;
  static const int _anchorBase = 50000;

  late final ScrollController _scrollController;
  late final AnimationController _travelController;
  late final AnimationController _springController;

  double _viewportWidth = 220;
  int _currentVirtualIndex = _anchorBase;
  int _lastCrossedSlot = _anchorBase;
  double _startOffset = 0;
  double _targetOffset = 0;
  int _pendingTargetVirtualIndex = _anchorBase;
  bool _isSpinning = false;
  double _lastOffsetSample = 0;
  int _lastTickMicros = 0;
  double _liveVelocity = 0;
  Completer<void>? _spinCompleter;

  @override
  void initState() {
    super.initState();
    _currentVirtualIndex = _normalizedAnchor(0);
    _lastCrossedSlot = _currentVirtualIndex;
    _scrollController = ScrollController();
    _travelController = AnimationController(vsync: this)
      ..addListener(_onTravelTick)
      ..addStatusListener(_onTravelStatus);
    _springController = AnimationController.unbounded(vsync: this)
      ..addListener(_onSpringTick)
      ..addStatusListener(_onSpringStatus);

    widget.controller._attach(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final offset = _offsetForVirtualIndex(_currentVirtualIndex);
      _scrollController.jumpTo(offset);
      _lastOffsetSample = offset;
    });
  }

  @override
  void didUpdateWidget(covariant LoopingReel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller._detach(this);
      widget.controller._attach(this);
    }
  }

  @override
  void dispose() {
    widget.controller._detach(this);
    _resolveCompleter();
    _travelController.dispose();
    _springController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _resolveCompleter() {
    final completer = _spinCompleter;
    _spinCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  int _normalizedAnchor(int modIndex) {
    final count = widget.players.length;
    if (count == 0) return _anchorBase;
    return _anchorBase - (_anchorBase % count) + modIndex;
  }

  double _offsetForVirtualIndex(int virtualIndex) {
    return (virtualIndex + 0.5) * widget.itemExtent - _viewportWidth / 2;
  }

  void _recenterIfNeeded() {
    if (!_scrollController.hasClients || widget.players.isEmpty) return;
    final count = widget.players.length;
    final mod = ((_currentVirtualIndex % count) + count) % count;
    final recentered = _normalizedAnchor(mod);
    if ((recentered - _currentVirtualIndex).abs() > count * 8) {
      _currentVirtualIndex = recentered;
      _lastCrossedSlot = recentered;
      final offset = _offsetForVirtualIndex(recentered);
      _scrollController.jumpTo(offset);
      _lastOffsetSample = offset;
    }
  }

  Future<void> _spinTo({
    required int targetIndex,
    required Duration duration,
  }) async {
    if (!mounted || widget.players.isEmpty) return;
    _travelController.stop();
    _springController.stop();
    _resolveCompleter();
    _recenterIfNeeded();

    final count = widget.players.length;
    final currentMod = ((_currentVirtualIndex % count) + count) % count;
    final loops = count <= 3 ? 6 : 3;

    if (widget.direction == ReelDirection.left) {
      final forward = (targetIndex - currentMod + count) % count;
      final steps = loops * count + forward;
      _pendingTargetVirtualIndex = _currentVirtualIndex + steps;
    } else {
      final backward = (currentMod - targetIndex + count) % count;
      final steps = loops * count + backward;
      _pendingTargetVirtualIndex = _currentVirtualIndex - steps;
    }

    _startOffset = _scrollController.hasClients
        ? _scrollController.offset
        : _offsetForVirtualIndex(_currentVirtualIndex);
    _targetOffset = _offsetForVirtualIndex(_pendingTargetVirtualIndex);
    _lastOffsetSample = _startOffset;
    _lastTickMicros = DateTime.now().microsecondsSinceEpoch;
    _liveVelocity = 0;
    _isSpinning = true;

    final completer = Completer<void>();
    _spinCompleter = completer;

    // Spend ~84% of the duration on ease-out-quart travel, then hand off residual
    // velocity to the underdamped Kick spring for the ~4% overshoot settle.
    final travelMs = (duration.inMilliseconds * 0.84).round().clamp(150, 5000);
    _travelController.duration = Duration(milliseconds: travelMs);
    _travelController.forward(from: 0);
    return completer.future;
  }

  void _onTravelTick() {
    if (!_isSpinning || !_scrollController.hasClients) return;
    final t = Curves.easeOutQuart.transform(_travelController.value);
    final nextOffset = _startOffset + (_targetOffset - _startOffset) * t;
    _applyOffset(nextOffset);
  }

  void _onTravelStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _isSpinning) {
      _launchSettleSpring(AppSprings.kick);
    }
  }

  Future<void> _stopEarly() async {
    if (!_isSpinning || !_scrollController.hasClients) return;
    _travelController.stop();
    _launchSettleSpring(AppSprings.settle);
    await (_spinCompleter?.future ?? Future<void>.value());
  }

  void _launchSettleSpring(SpringDescription spring) {
    if (!_scrollController.hasClients) return;
    final currentOffset = _scrollController.offset;
    // Cap incoming velocity so Kick overshoot stays around ~4% of an item.
    final cappedVelocity = _liveVelocity.clamp(-900.0, 900.0);
    final simulation = SpringSimulation(
      spring,
      currentOffset,
      _targetOffset,
      cappedVelocity,
    );
    _springController.animateWith(simulation);
  }

  void _onSpringTick() {
    if (!_isSpinning || !_scrollController.hasClients) return;
    _applyOffset(_springController.value);
  }

  void _onSpringStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _isSpinning) {
      _finishAtTarget();
    }
  }

  void _snapTo(int targetIndex) {
    if (!mounted || widget.players.isEmpty) return;
    _travelController.stop();
    _springController.stop();
    final count = widget.players.length;
    final safeIndex = ((targetIndex % count) + count) % count;
    _pendingTargetVirtualIndex = _normalizedAnchor(safeIndex);
    _targetOffset = _offsetForVirtualIndex(_pendingTargetVirtualIndex);
    _finishAtTarget();
  }

  void _finishAtTarget() {
    _isSpinning = false;
    _currentVirtualIndex = _pendingTargetVirtualIndex;
    _lastCrossedSlot = _currentVirtualIndex;
    _liveVelocity = 0;
    widget.onSpeedChanged?.call(0);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(_targetOffset);
    }
    _resolveCompleter();
    widget.onLanded?.call();
  }

  void _applyOffset(double offset) {
    final now = DateTime.now().microsecondsSinceEpoch;
    final dtSec = (now - _lastTickMicros) / 1e6;
    if (dtSec > 0.001) {
      _liveVelocity = (offset - _lastOffsetSample) / dtSec;
      widget.onSpeedChanged?.call(_liveVelocity.abs());
    }
    _lastOffsetSample = offset;
    _lastTickMicros = now;

    _scrollController.jumpTo(offset);

    final centerSlot =
        ((offset + _viewportWidth / 2) / widget.itemExtent).floor();
    if (centerSlot != _lastCrossedSlot) {
      _lastCrossedSlot = centerSlot;
      widget.onTickCrossing?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final players = widget.players;
    if (players.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final newWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 220.0;
        if ((newWidth - _viewportWidth).abs() > 0.5) {
          _viewportWidth = newWidth;
          if (!_isSpinning && _scrollController.hasClients) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || _isSpinning || !_scrollController.hasClients) {
                return;
              }
              _scrollController.jumpTo(
                _offsetForVirtualIndex(_currentVirtualIndex),
              );
            });
          }
        }

        return Container(
          height: 104,
          decoration: BoxDecoration(
            color: AppColors.window,
            borderRadius: BorderRadius.circular(AppRadii.ticket),
            border: Border.all(color: AppColors.brassShadow, width: 2),
          ),
          clipBehavior: Clip.hardEdge,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ListView.builder(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _virtualItemCount,
                itemExtent: widget.itemExtent,
                itemBuilder: (context, virtualIndex) {
                  final player = players[virtualIndex % players.length];
                  return AnimatedBuilder(
                    animation: _scrollController,
                    builder: (context, child) {
                      final offset = _scrollController.hasClients
                          ? _scrollController.offset
                          : _offsetForVirtualIndex(_currentVirtualIndex);
                      final viewportCenter = offset + _viewportWidth / 2;
                      final itemCenter =
                          (virtualIndex + 0.5) * widget.itemExtent;
                      final distInSlots =
                          ((itemCenter - viewportCenter) / widget.itemExtent)
                              .abs();
                      final focusFactor =
                          (1.0 - distInSlots).clamp(0.0, 1.0);
                      final scale = 0.82 + (1.20 - 0.82) * focusFactor;
                      final opacity = 0.55 + (1.0 - 0.55) * focusFactor;
                      final isCenter = focusFactor > 0.85;

                      return Center(
                        child: Opacity(
                          opacity: opacity,
                          child: Transform.scale(
                            scale: scale,
                            child: TicketCard(
                              name: player.name,
                              colorIndex: player.colorIndex,
                              isFocused: isCenter,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              // Subtle center marker guides at top and bottom of the reel window.
              Positioned(
                top: 0,
                child: Container(
                  width: 4,
                  height: 8,
                  color: AppColors.lamp,
                ),
              ),
              Positioned(
                bottom: 0,
                child: Container(
                  width: 4,
                  height: 8,
                  color: AppColors.lamp,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
