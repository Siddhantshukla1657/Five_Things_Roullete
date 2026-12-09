import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// Interactive tracker showing [totalCount] lamp dots that fill on tap and undo on long-press.
class CountDots extends StatefulWidget {
  const CountDots({
    super.key,
    required this.totalCount,
    this.onFilledChanged,
    this.onDotTapped,
  });

  final int totalCount;
  final ValueChanged<int>? onFilledChanged;
  final VoidCallback? onDotTapped;

  @override
  State<CountDots> createState() => _CountDotsState();
}

class _CountDotsState extends State<CountDots>
    with SingleTickerProviderStateMixin {
  int _filledCount = 0;
  int _popIndex = -1;
  late final AnimationController _popController;

  @override
  void initState() {
    super.initState();
    _popController = AnimationController.unbounded(vsync: this);
  }

  @override
  void didUpdateWidget(covariant CountDots oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.totalCount != widget.totalCount) {
      _filledCount = 0;
      _popIndex = -1;
    }
  }

  @override
  void dispose() {
    _popController.dispose();
    super.dispose();
  }

  void _fillNext() {
    if (_filledCount >= widget.totalCount) return;
    setState(() {
      _popIndex = _filledCount;
      _filledCount++;
    });
    _popController.animateWith(
      SpringSimulation(AppSprings.kick, 1.35, 1.0, 0.0),
    );
    widget.onDotTapped?.call();
    widget.onFilledChanged?.call(_filledCount);
  }

  void _undoLast() {
    if (_filledCount <= 0) return;
    setState(() {
      _filledCount--;
      _popIndex = -1;
    });
    widget.onFilledChanged?.call(_filledCount);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          '$_filledCount of ${widget.totalCount} things counted. Tap to add, long press to undo.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _fillNext,
        onLongPress: _undoLast,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppConstraints.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (var i = 0; i < widget.totalCount; i++)
                  _LampDot(
                    filled: i < _filledCount,
                    scaleListenable: i == _popIndex ? _popController : null,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LampDot extends StatelessWidget {
  const _LampDot({
    required this.filled,
    this.scaleListenable,
  });

  final bool filled;
  final Animation<double>? scaleListenable;

  @override
  Widget build(BuildContext context) {
    Widget dot = Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? AppColors.lamp : AppColors.lampOff,
        border: Border.all(color: AppColors.ink, width: 2),
        boxShadow: filled
            ? [
                BoxShadow(
                  color: AppColors.lamp.withValues(alpha: 0.55),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
    );

    if (scaleListenable != null) {
      dot = AnimatedBuilder(
        animation: scaleListenable!,
        builder: (context, child) => Transform.scale(
          scale: scaleListenable!.value.clamp(0.8, 1.45),
          child: child,
        ),
        child: dot,
      );
    }

    return dot;
  }
}
