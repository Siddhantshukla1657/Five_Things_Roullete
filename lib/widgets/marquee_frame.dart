import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

enum MarqueeMode {
  idle,
  spinning,
  flashOnce,
  flashSeven,
  blinkOne,
}

/// Brass fairground stage border with velocity-driven marquee bulbs drawn by a single CustomPainter.
class MarqueeFrame extends StatelessWidget {
  const MarqueeFrame({
    super.key,
    required this.child,
    required this.chasePhase,
    required this.mode,
    this.flashProgress = 0.0,
    this.reducedMotion = false,
  });

  final Widget child;
  final double chasePhase;
  final MarqueeMode mode;
  final double flashProgress;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _MarqueeFramePainter(
          chasePhase: chasePhase,
          mode: mode,
          flashProgress: flashProgress,
          reducedMotion: reducedMotion,
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: child,
        ),
      ),
    );
  }
}

class _MarqueeFramePainter extends CustomPainter {
  const _MarqueeFramePainter({
    required this.chasePhase,
    required this.mode,
    required this.flashProgress,
    required this.reducedMotion,
  });

  final double chasePhase;
  final MarqueeMode mode;
  final double flashProgress;
  final bool reducedMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final outerRect = Offset.zero & size;
    final outerRRect =
        RRect.fromRectAndRadius(outerRect, const Radius.circular(18));

    // Hard Ink shadow underside
    canvas.drawRRect(
      outerRRect.shift(const Offset(0, 6)),
      Paint()..color = AppColors.ink,
    );

    // Brass shadow bottom bevel + main Brass frame
    canvas.drawRRect(
      outerRRect,
      Paint()..color = AppColors.brassShadow,
    );
    final topFaceRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, math.max(0, size.height - 4)),
      const Radius.circular(18),
    );
    canvas.drawRRect(
      topFaceRRect,
      Paint()..color = AppColors.brass,
    );

    // Ink outline
    canvas.drawRRect(
      outerRRect,
      Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Inner felt cutout
    final innerRect = Rect.fromLTWH(
      18,
      18,
      math.max(0, size.width - 36),
      math.max(0, size.height - 36),
    );
    final innerRRect =
        RRect.fromRectAndRadius(innerRect, const Radius.circular(10));
    canvas.drawRRect(innerRRect, Paint()..color = AppColors.felt);
    canvas.drawRRect(
      innerRRect,
      Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    _paintBulbs(canvas, size);
  }

  void _paintBulbs(Canvas canvas, Size size) {
    const inset = 9.5;
    final left = inset;
    final top = inset;
    final right = size.width - inset;
    final bottom = size.height - inset;
    final width = right - left;
    final height = bottom - top;
    if (width <= 20 || height <= 20) return;

    const spacing = 24.0;
    final hCount = math.max(4, (width / spacing).round());
    final vCount = math.max(4, (height / spacing).round());

    final positions = <Offset>[];
    for (var i = 0; i < hCount; i++) {
      positions.add(Offset(left + width * (i / hCount), top));
    }
    for (var i = 0; i < vCount; i++) {
      positions.add(Offset(right, top + height * (i / vCount)));
    }
    for (var i = 0; i < hCount; i++) {
      positions.add(Offset(right - width * (i / hCount), bottom));
    }
    for (var i = 0; i < vCount; i++) {
      positions.add(Offset(left, bottom - height * (i / vCount)));
    }

    final offPaint = Paint()..color = AppColors.lampOff;
    final onPaint = Paint()..color = AppColors.lamp;
    final ringPaint = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final chaseStep = chasePhase.floor();

    for (var i = 0; i < positions.length; i++) {
      final lit = _isBulbLit(i, chaseStep);
      final pos = positions[i];
      canvas.drawCircle(pos, 4.2, lit ? onPaint : offPaint);
      canvas.drawCircle(pos, 4.2, ringPaint);
    }
  }

  bool _isBulbLit(int index, int chaseStep) {
    if (reducedMotion) {
      if (mode == MarqueeMode.flashOnce || mode == MarqueeMode.flashSeven) {
        return flashProgress > 0.1 && flashProgress < 0.9;
      }
      return true;
    }

    switch (mode) {
      case MarqueeMode.idle:
        return true;
      case MarqueeMode.spinning:
        return (index - chaseStep) % 4 == 0;
      case MarqueeMode.flashOnce:
        return flashProgress < 0.7;
      case MarqueeMode.flashSeven:
        // Three quick flashes across flashProgress [0..1]
        final pulse = (flashProgress * 3.0) % 1.0;
        return pulse < 0.55;
      case MarqueeMode.blinkOne:
        // Only the top-center bulb blinks twice for the cheeky 1-thing roll.
        if (index == 0) {
          final pulse = (flashProgress * 2.0) % 1.0;
          return pulse < 0.5;
        }
        return false;
    }
  }

  @override
  bool shouldRepaint(covariant _MarqueeFramePainter oldDelegate) =>
      chasePhase != oldDelegate.chasePhase ||
      mode != oldDelegate.mode ||
      flashProgress != oldDelegate.flashProgress ||
      reducedMotion != oldDelegate.reducedMotion;
}
