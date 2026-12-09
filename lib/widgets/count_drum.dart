import 'dart:async';

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

/// Controls a [CountDrum] so [SpinStage] can spin and stop on a pre-decided count (1–7).
class CountDrumController {
  _CountDrumState? _state;

  void _attach(_CountDrumState state) => _state = state;
  void _detach(_CountDrumState state) {
    if (_state == state) _state = null;
  }

  Future<void> spinTo({
    required int targetCount,
    required Duration duration,
  }) async {
    await _state?._spinTo(targetCount: targetCount, duration: duration);
  }

  Future<void> stopEarly() async {
    await _state?._stopEarly();
  }

  void snapTo(int targetCount) {
    _state?._snapTo(targetCount);
  }
}

/// Vertical 1–7 drum built on [ListWheelScrollView] inside a recessed brass slot.
class CountDrum extends StatefulWidget {
  const CountDrum({
    super.key,
    required this.controller,
    this.itemExtent = 76.0,
    this.onTickCrossing,
    this.onSpeedChanged,
    this.onLanded,
  });

  final CountDrumController controller;
  final double itemExtent;
  final VoidCallback? onTickCrossing;
  final ValueChanged<double>? onSpeedChanged;
  final VoidCallback? onLanded;

  @override
  State<CountDrum> createState() => _CountDrumState();
}

class _CountDrumState extends State<CountDrum> with TickerProviderStateMixin {
  static const int _countRange = AppConstraints.maxCount; // 7

  late final FixedExtentScrollController _wheelController;
  late final AnimationController _travelController;
  late final AnimationController _springController;

  int _currentItem = 0; // item % 7 + 1 => count
  int _lastCrossedItem = 0;
  double _startOffset = 0;
  double _targetOffset = 0;
  int _pendingTargetItem = 0;
  bool _isSpinning = false;
  double _lastOffsetSample = 0;
  int _lastTickMicros = 0;
  double _liveVelocity = 0;
  Completer<void>? _spinCompleter;

  @override
  void initState() {
    super.initState();
    _wheelController = FixedExtentScrollController(initialItem: _currentItem);
    _travelController = AnimationController(vsync: this)
      ..addListener(_onTravelTick)
      ..addStatusListener(_onTravelStatus);
    _springController = AnimationController.unbounded(vsync: this)
      ..addListener(_onSpringTick)
      ..addStatusListener(_onSpringStatus);

    widget.controller._attach(this);
  }

  @override
  void didUpdateWidget(covariant CountDrum oldWidget) {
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
    _wheelController.dispose();
    super.dispose();
  }

  void _resolveCompleter() {
    final completer = _spinCompleter;
    _spinCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  Future<void> _spinTo({
    required int targetCount,
    required Duration duration,
  }) async {
    if (!mounted) return;
    _travelController.stop();
    _springController.stop();
    _resolveCompleter();

    final targetMod = (targetCount - 1).clamp(0, _countRange - 1);
    final currentMod =
        ((_currentItem % _countRange) + _countRange) % _countRange;
    final forward = (targetMod - currentMod + _countRange) % _countRange;
    const loops = 5;

    _pendingTargetItem = _currentItem + loops * _countRange + forward;
    _startOffset = _wheelController.hasClients
        ? _wheelController.offset
        : _currentItem * widget.itemExtent;
    _targetOffset = _pendingTargetItem * widget.itemExtent;
    _lastOffsetSample = _startOffset;
    _lastTickMicros = DateTime.now().microsecondsSinceEpoch;
    _liveVelocity = 0;
    _isSpinning = true;

    final completer = Completer<void>();
    _spinCompleter = completer;

    final travelMs = (duration.inMilliseconds * 0.84).round().clamp(150, 5000);
    _travelController.duration = Duration(milliseconds: travelMs);
    _travelController.forward(from: 0);
    return completer.future;
  }

  void _onTravelTick() {
    if (!_isSpinning || !_wheelController.hasClients) return;
    final t = Curves.easeOutQuart.transform(_travelController.value);
    _applyOffset(_startOffset + (_targetOffset - _startOffset) * t);
  }

  void _onTravelStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _isSpinning) {
      _launchSettleSpring(AppSprings.kick);
    }
  }

  Future<void> _stopEarly() async {
    if (!_isSpinning || !_wheelController.hasClients) return;
    _travelController.stop();
    _launchSettleSpring(AppSprings.settle);
    await (_spinCompleter?.future ?? Future<void>.value());
  }

  void _launchSettleSpring(SpringDescription spring) {
    if (!_wheelController.hasClients) return;
    final currentOffset = _wheelController.offset;
    final cappedVelocity = _liveVelocity.clamp(-800.0, 800.0);
    final simulation = SpringSimulation(
      spring,
      currentOffset,
      _targetOffset,
      cappedVelocity,
    );
    _springController.animateWith(simulation);
  }

  void _onSpringTick() {
    if (!_isSpinning || !_wheelController.hasClients) return;
    _applyOffset(_springController.value);
  }

  void _onSpringStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _isSpinning) {
      _finishAtTarget();
    }
  }

  void _snapTo(int targetCount) {
    if (!mounted) return;
    _travelController.stop();
    _springController.stop();
    final targetMod = (targetCount - 1).clamp(0, _countRange - 1);
    final currentMod =
        ((_currentItem % _countRange) + _countRange) % _countRange;
    final forward = (targetMod - currentMod + _countRange) % _countRange;
    _pendingTargetItem = _currentItem + forward;
    _targetOffset = _pendingTargetItem * widget.itemExtent;
    _finishAtTarget();
  }

  void _finishAtTarget() {
    _isSpinning = false;
    _currentItem = _pendingTargetItem;
    _lastCrossedItem = _currentItem;
    _liveVelocity = 0;
    widget.onSpeedChanged?.call(0);
    if (_wheelController.hasClients) {
      _wheelController.jumpTo(_targetOffset);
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

    _wheelController.jumpTo(offset);

    final slot = (offset / widget.itemExtent).round();
    if (slot != _lastCrossedItem) {
      _lastCrossedItem = slot;
      widget.onTickCrossing?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.window,
        borderRadius: BorderRadius.circular(AppRadii.ticket),
        border: Border.all(color: AppColors.brassShadow, width: 2),
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        alignment: Alignment.center,
        children: [
          RepaintBoundary(
            child: ListWheelScrollView.useDelegate(
              controller: _wheelController,
              physics: const NeverScrollableScrollPhysics(),
              itemExtent: widget.itemExtent,
              diameterRatio: 1.6,
              perspective: 0.004,
              overAndUnderCenterOpacity: 0.4,
              childDelegate: ListWheelChildLoopingListDelegate(
                children: [
                  for (var n = 1; n <= _countRange; n++)
                    Center(
                      child: Text(
                        '$n',
                        style: AppTypography.drumNumeral(fontSize: 56),
                      ),
                    ),
                ],
              ),
            ),
          ),
          // Thin Lamp center marker lines
          IgnorePointer(
            child: Container(
              height: widget.itemExtent * 0.86,
              decoration: const BoxDecoration(
                border: Border.symmetric(
                  horizontal: BorderSide(color: AppColors.lamp, width: 1.5),
                ),
              ),
            ),
          ),
          // Top and bottom Brass shadow recess strips
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Container(
                height: 12,
                color: AppColors.brassShadow.withValues(alpha: 0.45),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Container(
                height: 12,
                color: AppColors.brassShadow.withValues(alpha: 0.45),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
