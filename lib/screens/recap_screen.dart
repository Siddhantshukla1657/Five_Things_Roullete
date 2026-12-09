import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../models/player.dart';
import '../models/round.dart';
import '../services/storage_service.dart';
import '../state/game_controller.dart';
import '../theme/app_tokens.dart';

/// Pure computed summary metrics for a finished or ended session.
class RecapStats {
  const RecapStats({
    required this.totalRounds,
    required this.mostSpokenPlayers,
    required this.mostSpokenCount,
    required this.mostTalkedAboutPlayers,
    required this.mostTalkedAboutCount,
    required this.highestCount,
    required this.highestCountPlayers,
  });

  final int totalRounds;
  final List<Player> mostSpokenPlayers;
  final int mostSpokenCount;
  final List<Player> mostTalkedAboutPlayers;
  final int mostTalkedAboutCount;
  final int highestCount;
  final List<Player> highestCountPlayers;

  factory RecapStats.fromHistory(List<Player> players, List<Round> history) {
    if (history.isEmpty) {
      return const RecapStats(
        totalRounds: 0,
        mostSpokenPlayers: [],
        mostSpokenCount: 0,
        mostTalkedAboutPlayers: [],
        mostTalkedAboutCount: 0,
        highestCount: 0,
        highestCountPlayers: [],
      );
    }

    final playerMap = {for (final p in players) p.id: p};
    final spokeCounts = <String, int>{};
    final aboutCounts = <String, int>{};
    var maxPull = 0;
    final maxPullIds = <String>{};

    for (final round in history) {
      spokeCounts[round.speakerId] = (spokeCounts[round.speakerId] ?? 0) + 1;
      aboutCounts[round.targetId] = (aboutCounts[round.targetId] ?? 0) + 1;

      if (round.count > maxPull) {
        maxPull = round.count;
        maxPullIds
          ..clear()
          ..add(round.speakerId);
      } else if (round.count == maxPull) {
        maxPullIds.add(round.speakerId);
      }
    }

    final topSpoke = spokeCounts.values.fold<int>(0, math.max);
    final topAbout = aboutCounts.values.fold<int>(0, math.max);

    final mostSpoken = [
      for (final p in players)
        if ((spokeCounts[p.id] ?? 0) == topSpoke) p,
    ];
    final mostAbout = [
      for (final p in players)
        if ((aboutCounts[p.id] ?? 0) == topAbout) p,
    ];
    final highestPullers = [
      for (final p in players)
        if (maxPullIds.contains(p.id)) p,
    ];

    // Fallback if a historical ID isn't in the current list ordering.
    if (mostSpoken.isEmpty && spokeCounts.isNotEmpty) {
      for (final entry in spokeCounts.entries) {
        if (entry.value == topSpoke && playerMap[entry.key] != null) {
          mostSpoken.add(playerMap[entry.key]!);
        }
      }
    }

    return RecapStats(
      totalRounds: history.length,
      mostSpokenPlayers: mostSpoken,
      mostSpokenCount: topSpoke,
      mostTalkedAboutPlayers: mostAbout,
      mostTalkedAboutCount: topAbout,
      highestCount: maxPull,
      highestCountPlayers: highestPullers,
    );
  }
}

class RecapScreen extends ConsumerStatefulWidget {
  const RecapScreen({super.key});

  @override
  ConsumerState<RecapScreen> createState() => _RecapScreenState();
}

class _RecapScreenState extends ConsumerState<RecapScreen> {
  String? _selectedRating;

  Future<void> _submitRating(
    String rating,
    int roundsPlayed,
    int playerCount,
  ) async {
    if (_selectedRating == rating) return;
    setState(() => _selectedRating = rating);
    await ref.read(storageServiceProvider).appendRating(
          GameRatingEntry(
            rating: rating,
            roundsPlayed: roundsPlayed,
            playerCount: playerCount,
            timestampIso: DateTime.now().toUtc().toIso8601String(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final stats = RecapStats.fromHistory(gameState.players, gameState.history);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Session Recap'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppConstraints.maxContentWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _BrassPlate(
                            title: stats.totalRounds == 0
                                ? 'No rounds played yet'
                                : '${stats.totalRounds} ${stats.totalRounds == 1 ? 'round' : 'rounds'} played',
                            subtitle:
                                '${gameState.players.length} players in this session',
                            isHeadline: true,
                          ),
                          if (stats.totalRounds > 0) ...[
                            const SizedBox(height: AppSpacing.sm),
                            _BrassPlate(
                              title: 'Spoke the most',
                              subtitle:
                                  '${_formatNames(stats.mostSpokenPlayers)} (${stats.mostSpokenCount})',
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _BrassPlate(
                              title: 'Talked about the most',
                              subtitle:
                                  '${_formatNames(stats.mostTalkedAboutPlayers)} (${stats.mostTalkedAboutCount})',
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _BrassPlate(
                              title: 'Highest count pulled',
                              subtitle:
                                  '${stats.highestCount} • ${_formatNames(stats.highestCountPlayers)}',
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _RatingRow(
                              selectedRating: _selectedRating,
                              onRate: (rating) => _submitRating(
                                rating,
                                stats.totalRounds,
                                gameState.players.length,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ElevatedButton.icon(
                    onPressed: gameState.canStart
                        ? () {
                            controller.playAgain();
                            Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.game);
                          }
                        : null,
                    icon: const Icon(
                      Symbols.refresh_rounded,
                      weight: 600,
                    ),
                    label: const Text('Play again'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton(
                    onPressed: () {
                      controller.resetSessionKeepPlayers();
                      Navigator.of(context)
                          .pushReplacementNamed(AppRoutes.setup);
                    },
                    child: const Text('New players'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatNames(List<Player> players) {
    if (players.isEmpty) return '—';
    return players.map((p) => p.name).join(', ');
  }
}

class _BrassPlate extends StatelessWidget {
  const _BrassPlate({
    required this.title,
    required this.subtitle,
    this.isHeadline = false,
  });

  final String title;
  final String subtitle;
  final bool isHeadline;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.brass,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        border: Border.all(color: AppColors.ink, width: 2.5),
        boxShadow: const [
          BoxShadow(color: AppColors.ink, offset: Offset(0, 4)),
        ],
      ),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: isHeadline ? AppSpacing.md : AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(2),
        ),
        child: Column(
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: isHeadline
                  ? AppTypography.displayTitle(fontSize: 26)
                  : AppTypography.label.copyWith(
                      color: AppColors.brass,
                      fontWeight: FontWeight.w700,
                    ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: isHeadline
                  ? AppTypography.label
                  : AppTypography.bannerSentence.copyWith(fontSize: 19),
            ),
          ],
        ),
      ),
    );
  }
}

class _RatingRow extends StatelessWidget {
  const _RatingRow({
    required this.selectedRating,
    required this.onRate,
  });

  final String? selectedRating;
  final ValueChanged<String> onRate;

  @override
  Widget build(BuildContext context) {
    const options = [
      ('meh', Symbols.sentiment_neutral_rounded, 'Okay'),
      ('good', Symbols.sentiment_satisfied_rounded, 'Fun'),
      ('great', Symbols.sentiment_very_satisfied_rounded, 'Amazing'),
    ];

    return Column(
      children: [
        Text(
          selectedRating == null ? 'How was this game?' : 'Thanks for rating!',
          style: AppTypography.label,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final (key, iconData, label) in options) ...[
              Semantics(
                button: true,
                selected: selectedRating == key,
                excludeSemantics: true,
                label: 'Rate game $label',
                child: InkWell(
                  onTap: () => onRate(key),
                  borderRadius: BorderRadius.circular(AppRadii.ticket),
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: AppConstraints.minTouchTarget,
                      minHeight: AppConstraints.minTouchTarget,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: selectedRating == key
                          ? AppColors.surfaceElevated
                          : AppColors.window,
                      borderRadius: BorderRadius.circular(AppRadii.ticket),
                      border: Border.all(
                        color: selectedRating == key
                            ? AppColors.lamp
                            : AppColors.brassShadow,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          iconData,
                          weight: 600,
                          size: 24,
                          color: selectedRating == key
                              ? AppColors.lamp
                              : AppColors.brass,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          label,
                          style: AppTypography.label.copyWith(
                            fontSize: 11,
                            color: selectedRating == key
                                ? AppColors.lamp
                                : AppColors.sage,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (key != 'great') const SizedBox(width: AppSpacing.sm),
            ],
          ],
        ),
      ],
    );
  }
}
