/// Persisted user preferences for sound, haptics, reduced motion, and layout.
class AppSettings {
  const AppSettings({
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.reducedMotionOverride,
    this.leftHandedLayout = false,
  });

  final bool soundEnabled;
  final bool hapticsEnabled;

  /// When `null`, follows the device's accessibility `disableAnimations` setting.
  final bool? reducedMotionOverride;

  /// Moves secondary Spin-zone buttons to the left while keeping Spin centered.
  final bool leftHandedLayout;

  bool resolveReducedMotion(bool systemDisableAnimations) =>
      reducedMotionOverride ?? systemDisableAnimations;

  AppSettings copyWith({
    bool? soundEnabled,
    bool? hapticsEnabled,
    bool? reducedMotionOverride,
    bool clearReducedMotionOverride = false,
    bool? leftHandedLayout,
  }) {
    return AppSettings(
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      reducedMotionOverride: clearReducedMotionOverride
          ? null
          : (reducedMotionOverride ?? this.reducedMotionOverride),
      leftHandedLayout: leftHandedLayout ?? this.leftHandedLayout,
    );
  }

  Map<String, dynamic> toJson() => {
        'soundEnabled': soundEnabled,
        'hapticsEnabled': hapticsEnabled,
        'reducedMotionOverride': reducedMotionOverride,
        'leftHandedLayout': leftHandedLayout,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      hapticsEnabled: json['hapticsEnabled'] as bool? ?? true,
      reducedMotionOverride: json['reducedMotionOverride'] as bool?,
      leftHandedLayout: json['leftHandedLayout'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSettings &&
          runtimeType == other.runtimeType &&
          soundEnabled == other.soundEnabled &&
          hapticsEnabled == other.hapticsEnabled &&
          reducedMotionOverride == other.reducedMotionOverride &&
          leftHandedLayout == other.leftHandedLayout;

  @override
  int get hashCode => Object.hash(
        soundEnabled,
        hapticsEnabled,
        reducedMotionOverride,
        leftHandedLayout,
      );
}
