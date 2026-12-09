import 'package:flutter/widgets.dart';

import '../models/game_state.dart';
import '../models/player.dart';
import '../models/round.dart';
import '../theme/app_tokens.dart';
import 'count_dots.dart';

/// Brass-framed result plate with Ink inner panel and corner rivets.
class BrassBanner extends StatelessWidget {
  const BrassBanner({
    super.key,
    required this.phase,
    required this.roundsPlayed,
    this.round,
    this.speaker,
    this.target,
    this.onDotsFilledChanged,
    this.onDotTapped,
  });

  final RoundPhase phase;
  final int roundsPlayed;
  final Round? round;
  final Player? speaker;
  final Player? target;
  final ValueChanged<int>? onDotsFilledChanged;
  final VoidCallback? onDotTapped;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.brass,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        border: Border.all(color: AppColors.ink, width: 2.5),
        boxShadow: const [
          BoxShadow(
            color: AppColors.ink,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(6),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 84),
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(2),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Center(child: _buildBody()),
          ),
          // Four brass rivet dots in the inner corners
          const Positioned(top: 3, left: 3, child: _RivetDot()),
          const Positioned(top: 3, right: 3, child: _RivetDot()),
          const Positioned(bottom: 3, left: 3, child: _RivetDot()),
          const Positioned(bottom: 3, right: 3, child: _RivetDot()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (phase == RoundPhase.finished) {
      return const Text(
        'All combinations played! See your session recap below.',
        textAlign: TextAlign.center,
        style: AppTypography.bannerSentence,
      );
    }

    if (phase == RoundPhase.speaking &&
        round != null &&
        speaker != null &&
        target != null) {
      final count = round!.count;
      final thingWord = count == 1 ? 'thing' : 'things';
      final speakerColor = AppColors.ticketColorFor(speaker!.colorIndex);
      final targetColor = AppColors.ticketColorFor(target!.colorIndex);

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            label:
                '${speaker!.name} says $count $thingWord ${round!.promptPhrase} ${target!.name}.',
            child: RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: AppTypography.bannerSentence,
                children: [
                  TextSpan(
                    text: speaker!.name,
                    style: TextStyle(color: speakerColor),
                  ),
                  const TextSpan(text: ' says '),
                  TextSpan(
                    text: '$count $thingWord',
                    style: const TextStyle(color: AppColors.lamp),
                  ),
                  TextSpan(text: ' ${round!.promptPhrase} '),
                  TextSpan(
                    text: target!.name,
                    style: TextStyle(color: targetColor),
                  ),
                ],
              ),
            ),
          ),
          if (count == 1) ...[
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Easy draw — make it a good one.',
              style: AppTypography.label,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          CountDots(
            totalCount: count,
            onFilledChanged: onDotsFilledChanged,
            onDotTapped: onDotTapped,
          ),
        ],
      );
    }

    if (phase == RoundPhase.spinning || phase == RoundPhase.revealing) {
      return Text(
        'Round in progress...',
        textAlign: TextAlign.center,
        style: AppTypography.body.copyWith(color: AppColors.sage),
      );
    }

    final idleMessage = roundsPlayed == 0
        ? 'Press Spin to pick the first round'
        : 'Press Spin for the next round';
    return Text(
      idleMessage,
      textAlign: TextAlign.center,
      style: AppTypography.body.copyWith(color: AppColors.sage),
    );
  }
}

class _RivetDot extends StatelessWidget {
  const _RivetDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5,
      height: 5,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.brassShadow,
      ),
    );
  }
}
