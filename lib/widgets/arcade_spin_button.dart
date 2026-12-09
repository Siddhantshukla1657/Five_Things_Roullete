import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

/// 96 dp Arcade red push button with 4 dp Ink outline and hard 8 dp Ink shadow
/// that depresses 6 dp on pointer down and springs back on release.
class ArcadeSpinButton extends StatefulWidget {
  const ArcadeSpinButton({
    super.key,
    required this.label,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  State<ArcadeSpinButton> createState() => _ArcadeSpinButtonState();
}

class _ArcadeSpinButtonState extends State<ArcadeSpinButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;
  bool _isDown = false;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController.unbounded(
      vsync: this,
      value: 0.0,
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  void _handleDown() {
    if (!widget.enabled) return;
    _isDown = true;
    _pressController.stop();
    // Immediate 6 dp depression on pointer down.
    _pressController.value = 1.0;
  }

  void _handleUp({required bool trigger}) {
    if (!_isDown) return;
    _isDown = false;
    _pressController.animateWith(
      SpringSimulation(AppSprings.settle, _pressController.value, 0.0, 0.0),
    );
    if (trigger && widget.enabled) {
      widget.onPressed();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) => _handleDown(),
        onTapUp: (_) => _handleUp(trigger: true),
        onTapCancel: () => _handleUp(trigger: false),
        child: SizedBox(
          width: 96,
          height: 104,
          child: AnimatedBuilder(
            animation: _pressController,
            builder: (context, _) {
              final depress = (_pressController.value.clamp(0.0, 1.0)) * 6.0;
              final shadowOffset = (8.0 - depress).clamp(2.0, 8.0);
              final fillColor = widget.enabled
                  ? AppColors.arcadeRed
                  : AppColors.arcadeRed.withValues(alpha: 0.45);

              return Stack(
                alignment: Alignment.topCenter,
                children: [
                  Positioned(
                    top: depress + shadowOffset,
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  Positioned(
                    top: depress,
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: fillColor,
                        border: Border.all(color: AppColors.ink, width: 4),
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            widget.label,
                            style: AppTypography.spinButton(fontSize: 24),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
