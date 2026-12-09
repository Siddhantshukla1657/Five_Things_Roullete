import 'package:flutter/widgets.dart';

/// Fairground game-booth design tokens from docs/ui-design.md.
abstract final class AppColors {
  // Core booth palette
  static const Color felt = Color(0xFF0B3D2E);
  static const Color window = Color(0xFF072419);
  static const Color ink = Color(0xFF04160F);
  static const Color brass = Color(0xFFC9A24B);
  static const Color brassShadow = Color(0xFF8A6D2B);
  static const Color lamp = Color(0xFFFFC247);
  static const Color lampOff = Color(0xFF6B5420);
  static const Color arcadeRed = Color(0xFFE8412C);
  static const Color chalk = Color(0xFFF4F7F2);
  static const Color sage = Color(0xFF9FBFAE);
  static const Color flag = Color(0xFFFF8A7A);

  // Semantic aliases used across theme and widgets
  static const Color background = felt;
  static const Color surface = window;
  static const Color surfaceElevated = Color(0xFF0F4D3A);
  static const Color primary = arcadeRed;
  static const Color accent = lamp;
  static const Color success = lamp;
  static const Color danger = flag;
  static const Color textPrimary = chalk;
  static const Color textSecondary = sage;
  static const Color borderSubtle = brassShadow;

  /// Twelve distinct ticket colors handed out in warm/cool alternating order.
  static const List<Color> ticketPalette = [
    Color(0xFFFF6B57), // 1. Tomato
    Color(0xFF3FD8E0), // 2. Aqua
    Color(0xFFFFD84D), // 3. Lemon
    Color(0xFFB592FF), // 4. Lavender
    Color(0xFF4FE3A1), // 5. Mint
    Color(0xFFFF9F3D), // 6. Tangerine
    Color(0xFF6C8CFF), // 7. Cobalt
    Color(0xFFFF8FBF), // 8. Bubblegum
    Color(0xFFB5E04B), // 9. Lime
    Color(0xFF5BB8FF), // 10. Sky
    Color(0xFFE78BFF), // 11. Orchid
    Color(0xFFFFB8A0), // 12. Peach
  ];

  static Color ticketColorFor(int index) =>
      ticketPalette[index % ticketPalette.length];
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

abstract final class AppRadii {
  static const double banner = 4;
  static const double ticket = 10;
  static const double card = 16;
  static const double pill = 24;
}

abstract final class AppConstraints {
  static const int minPlayers = 2;
  static const int maxPlayers = 20;
  static const int maxNameLength = 16;
  static const int minCount = 1;
  static const int maxCount = 7;
  static const double minTouchTarget = 48;
  static const double maxContentWidth = 640;
  static const double ticketWidth = 120;
  static const double ticketHeight = 72;
  static const double ticketNotchRadius = 6;
}

/// Spring constants from docs/ui-design.md section 5.
abstract final class AppSprings {
  /// Critically damped settle (dampingRatio = 1.0, response = 0.4s -> stiffness ~247).
  static final SpringDescription settle = SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 247.0,
    ratio: 1.0,
  );

  /// Underdamped kick (dampingRatio = 0.8, response = 0.3s -> stiffness ~439).
  static final SpringDescription kick = SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 439.0,
    ratio: 0.8,
  );
}

abstract final class AppTypography {
  // Font family names ready for bundled Bowlby One & Bricolage Grotesque assets.
  static const String displayFamily = 'BowlbyOne';
  static const String bodyFamily = 'BricolageGrotesque';

  static TextStyle displayTitle({double fontSize = 40}) => TextStyle(
        fontFamily: displayFamily,
        fontSize: fontSize,
        height: 44 / 40,
        letterSpacing: -0.01 * fontSize,
        fontWeight: FontWeight.w400,
        color: AppColors.chalk,
      );

  static TextStyle drumNumeral({double fontSize = 72}) => TextStyle(
        fontFamily: displayFamily,
        fontSize: fontSize,
        height: 1.0,
        letterSpacing: -0.02 * fontSize,
        fontWeight: FontWeight.w400,
        color: AppColors.lamp,
      );

  static TextStyle spinButton({double fontSize = 28}) => TextStyle(
        fontFamily: displayFamily,
        fontSize: fontSize,
        height: 1.0,
        letterSpacing: 0,
        fontWeight: FontWeight.w400,
        color: AppColors.chalk,
      );

  static TextStyle ticketName(String name, {double fontSize = 22}) {
    final widthAxis = name.length > 10 ? 80.0 : 100.0;
    return TextStyle(
      fontFamily: bodyFamily,
      fontSize: fontSize,
      height: 24 / 22,
      letterSpacing: -0.01 * fontSize,
      fontWeight: FontWeight.w800,
      color: AppColors.ink,
      fontVariations: [
        FontVariation('wght', 800),
        FontVariation('wdth', widthAxis),
      ],
    );
  }

  static const TextStyle bannerSentence = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 22,
    height: 30 / 22,
    fontWeight: FontWeight.w700,
    color: AppColors.chalk,
  );

  static const TextStyle body = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 16,
    height: 24 / 16,
    letterSpacing: 0.005 * 16,
    fontWeight: FontWeight.w500,
    color: AppColors.chalk,
  );

  static const TextStyle label = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 13,
    height: 18 / 13,
    letterSpacing: 0.02 * 13,
    fontWeight: FontWeight.w500,
    color: AppColors.sage,
  );
}
