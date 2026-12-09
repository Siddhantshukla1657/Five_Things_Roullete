import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../models/player.dart';
import '../theme/app_tokens.dart';
import 'ticket_card.dart';

/// Orchestrates the post-landing reveal:
/// 1. Speaker & target tickets slide together (0–300 ms)
/// 2. Arrow draws from speaker to target (300–600 ms)
/// 3. Count pops in over the arrow (600–850 ms)
class RevealSequence extends StatefulWidget {
  const RevealSequence({
    super.key,
    required this.speaker,
    required this.target,
    required this.count,
    required this.onCompleted,
    this.reducedMotion = false,
  });

  final Player speaker;
  final Player target;
  final int count;
  final VoidCallback onCompleted;
  final bool reducedMotion;

  @override
  State<RevealSequence> createState() => _RevealSequenceState();
}

class _RevealSequenceState extends State<RevealSequence>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.reducedMotion ? 250 : 850),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onCompleted();
        }
      });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.reducedMotion) {
      return FadeTransition(
        opacity: _controller,
        child: _RevealCardPair(
          speaker: widget.speaker,
          target: widget.target,
          count: widget.count,
          slideProgress: 1.0,
          arrowProgress: 1.0,
          numberScale: 1.0,
        ),
      );
    }

    final slideAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.35, curve: Curves.easeOutCubic),
    );
    final arrowAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 0.70, curve: Curves.easeOut),
    );
    final popAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.70, 1.0, curve: Curves.easeOutBack),
    );

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return _RevealCardPair(
          speaker: widget.speaker,
          target: widget.target,
          count: widget.count,
          slideProgress: slideAnim.value,
          arrowProgress: arrowAnim.value,
          numberScale: popAnim.value,
        );
      },
    );
  }
}

class _RevealCardPair extends StatelessWidget {
  const _RevealCardPair({
    required this.speaker,
    required this.target,
    required this.count,
    required this.slideProgress,
    required this.arrowProgress,
    required this.numberScale,
  });

  final Player speaker;
  final Player target;
  final int count;
  final double slideProgress;
  final double arrowProgress;
  final double numberScale;

  @override
  Widget build(BuildContext context) {
    final slideOffset = 28.0 * (1.0 - slideProgress);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.felt.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.brass, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Transform.translate(
            offset: Offset(0, -slideOffset),
            child: TicketCard(
              name: speaker.name,
              colorIndex: speaker.colorIndex,
              isFocused: true,
            ),
          ),
          SizedBox(
            height: 54,
            width: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(120, 54),
                  painter: _RevealArrowPainter(progress: arrowProgress),
                ),
                if (numberScale > 0.01)
                  Transform.scale(
                    scale: numberScale,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.window,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.lamp, width: 2.5),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.ink,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$count',
                        style: AppTypography.drumNumeral(fontSize: 26),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Transform.translate(
            offset: Offset(0, slideOffset),
            child: TicketCard(
              name: target.name,
              colorIndex: target.colorIndex,
              isFocused: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _RevealArrowPainter extends CustomPainter {
  const _RevealArrowPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final centerX = size.width / 2;
    const startY = 4.0;
    final endY = size.height - 6.0;
    final currentEndY = startY + (endY - startY) * progress.clamp(0.0, 1.0);

    final shaftOutline = Paint()
      ..color = AppColors.ink
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final shaftPaint = Paint()
      ..color = AppColors.lamp
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(centerX, startY),
      Offset(centerX, currentEndY),
      shaftOutline,
    );
    canvas.drawLine(
      Offset(centerX, startY),
      Offset(centerX, currentEndY),
      shaftPaint,
    );

    if (progress > 0.45) {
      final headT = ((progress - 0.45) / 0.55).clamp(0.0, 1.0);
      final wing = 9.0 * headT;
      final headPath = Path()
        ..moveTo(centerX - wing, currentEndY - wing)
        ..lineTo(centerX, currentEndY)
        ..lineTo(centerX + wing, currentEndY - wing);

      canvas.drawPath(
        headPath,
        Paint()
          ..color = AppColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        headPath,
        Paint()
          ..color = AppColors.lamp
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Prevent unused math import warning if future diagonal arrows are added.
    assert(math.pi > 0);
  }

  @override
  bool shouldRepaint(covariant _RevealArrowPainter oldDelegate) =>
      progress != oldDelegate.progress;
}
