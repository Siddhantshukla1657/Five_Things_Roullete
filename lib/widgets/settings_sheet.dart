import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../services/storage_service.dart';
import '../state/settings_controller.dart';
import '../theme/app_tokens.dart';

Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.window,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card)),
      side: BorderSide(color: AppColors.brass, width: 2),
    ),
    builder: (_) => const SettingsSheet(),
  );
}

class SettingsSheet extends ConsumerWidget {
  const SettingsSheet({super.key});

  Future<void> _shareFeedback(BuildContext context, WidgetRef ref) async {
    final ratings = await ref.read(storageServiceProvider).loadRatings();
    final counts = <String, int>{};
    for (final entry in ratings) {
      counts[entry.rating] = (counts[entry.rating] ?? 0) + 1;
    }

    final summary = StringBuffer()
      ..writeln('Five Things Roulette — Local Feedback')
      ..writeln('Platform: ${defaultTargetPlatform.name}')
      ..writeln('Games rated: ${ratings.length}');
    if (ratings.isNotEmpty) {
      summary.writeln(
        'Ratings: great=${counts['great'] ?? 0}, good=${counts['good'] ?? 0}, meh=${counts['meh'] ?? 0}',
      );
    }

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: summary.toString().trim(),
          subject: 'Five Things Roulette Feedback',
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Share sheet unavailable on this device'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    final systemReduced = MediaQuery.disableAnimationsOf(context);
    final effectiveReduced = settings.resolveReducedMotion(systemReduced);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Symbols.settings_rounded,
                  weight: 600,
                  color: AppColors.brass,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Settings',
                    style: AppTypography.bannerSentence.copyWith(fontSize: 20),
                  ),
                ),
                IconButton(
                  tooltip: 'Close settings',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Symbols.close_rounded,
                    weight: 600,
                    color: AppColors.brass,
                  ),
                ),
              ],
            ),
            const Divider(color: AppColors.brassShadow),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AppColors.lamp,
              activeTrackColor: AppColors.lampOff,
              title: const Text('Sound'),
              subtitle: const Text(
                'Tick, landing, and cheer audio',
                style: AppTypography.label,
              ),
              value: settings.soundEnabled,
              onChanged: controller.setSoundEnabled,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AppColors.lamp,
              activeTrackColor: AppColors.lampOff,
              title: const Text('Haptics'),
              subtitle: const Text(
                'Vibration on ticks and landings',
                style: AppTypography.label,
              ),
              value: settings.hapticsEnabled,
              onChanged: controller.setHapticsEnabled,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AppColors.lamp,
              activeTrackColor: AppColors.lampOff,
              title: const Text('Reduced motion'),
              subtitle: const Text(
                'Short cross-fades, no shake or confetti',
                style: AppTypography.label,
              ),
              value: effectiveReduced,
              onChanged: controller.setReducedMotionOverride,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AppColors.lamp,
              activeTrackColor: AppColors.lampOff,
              title: const Text('Left-handed layout'),
              subtitle: const Text(
                'Align Next round to the left side',
                style: AppTypography.label,
              ),
              value: settings.leftHandedLayout,
              onChanged: controller.setLeftHandedLayout,
            ),
            const Divider(color: AppColors.brassShadow),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Symbols.share_rounded,
                weight: 600,
                color: AppColors.brass,
              ),
              title: const Text('Share feedback'),
              subtitle: const Text(
                'Share local game ratings as text (no network)',
                style: AppTypography.label,
              ),
              onTap: () => _shareFeedback(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}
