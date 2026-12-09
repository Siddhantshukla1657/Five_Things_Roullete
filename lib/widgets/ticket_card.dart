import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

/// Builds a paper-ticket path with rounded corners and semicircular side notches.
Path buildTicketPath(
  Size size, {
  double cornerRadius = AppRadii.ticket,
  double notchRadius = AppConstraints.ticketNotchRadius,
}) {
  final w = size.width;
  final h = size.height;
  final r = cornerRadius.clamp(0.0, h / 4);
  final nr = notchRadius.clamp(0.0, (h - 2 * r) / 2.2);
  final midY = h / 2;

  return Path()
    ..moveTo(r, 0)
    ..lineTo(w - r, 0)
    ..arcToPoint(Offset(w, r), radius: Radius.circular(r))
    ..lineTo(w, midY - nr)
    ..arcToPoint(
      Offset(w, midY + nr),
      radius: Radius.circular(nr),
      clockwise: false,
    )
    ..lineTo(w, h - r)
    ..arcToPoint(Offset(w - r, h), radius: Radius.circular(r))
    ..lineTo(r, h)
    ..arcToPoint(Offset(0, h - r), radius: Radius.circular(r))
    ..lineTo(0, midY + nr)
    ..arcToPoint(
      Offset(0, midY - nr),
      radius: Radius.circular(nr),
      clockwise: false,
    )
    ..lineTo(0, r)
    ..arcToPoint(Offset(r, 0), radius: Radius.circular(r))
    ..close();
}

/// Paints the hard Ink shadow, flat ticket fill, and 3 dp Ink outline.
class TicketPainter extends CustomPainter {
  const TicketPainter({
    required this.fillColor,
    this.outlineColor = AppColors.ink,
    this.outlineWidth = 3.0,
    this.shadowOffset = 6.0,
    this.cornerRadius = AppRadii.ticket,
    this.notchRadius = AppConstraints.ticketNotchRadius,
  });

  final Color fillColor;
  final Color outlineColor;
  final double outlineWidth;
  final double shadowOffset;
  final double cornerRadius;
  final double notchRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final basePath = buildTicketPath(
      size,
      cornerRadius: cornerRadius,
      notchRadius: notchRadius,
    );

    if (shadowOffset > 0) {
      final shadowPath = basePath.shift(Offset(0, shadowOffset));
      canvas.drawPath(
        shadowPath,
        Paint()
          ..color = outlineColor
          ..style = PaintingStyle.fill,
      );
    }

    canvas.drawPath(
      basePath,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );

    canvas.drawPath(
      basePath,
      Paint()
        ..color = outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = outlineWidth
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant TicketPainter oldDelegate) =>
      fillColor != oldDelegate.fillColor ||
      outlineColor != oldDelegate.outlineColor ||
      outlineWidth != oldDelegate.outlineWidth ||
      shadowOffset != oldDelegate.shadowOffset ||
      cornerRadius != oldDelegate.cornerRadius ||
      notchRadius != oldDelegate.notchRadius;
}

/// Notched paper ticket showing a player's name and identity color.
class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.name,
    required this.colorIndex,
    this.width = AppConstraints.ticketWidth,
    this.height = AppConstraints.ticketHeight,
    this.shadowOffset = 6.0,
    this.isFocused = false,
  });

  final String name;
  final int colorIndex;
  final double width;
  final double height;
  final double shadowOffset;
  final bool isFocused;

  @override
  Widget build(BuildContext context) {
    final fillColor = AppColors.ticketColorFor(colorIndex);
    final effectiveShadow = isFocused ? 8.0 : shadowOffset;

    return RepaintBoundary(
      child: Padding(
        padding: EdgeInsets.only(bottom: effectiveShadow),
        child: SizedBox(
          width: width,
          height: height,
          child: CustomPaint(
            painter: TicketPainter(
              fillColor: fillColor,
              shadowOffset: effectiveShadow,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTypography.ticketName(name),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
