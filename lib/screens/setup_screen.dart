import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app.dart';
import '../models/player.dart';
import '../state/game_controller.dart';
import '../theme/app_tokens.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/ticket_card.dart';

class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({
    super.key,
    this.showCorruptedNotice = false,
  });

  final bool showCorruptedNotice;

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final TextEditingController _nameController = TextEditingController();
  final FocusNode _nameFocusNode = FocusNode();
  String? _errorText;

  @override
  void initState() {
    super.initState();
    if (widget.showCorruptedNotice) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Saved session couldn't be restored — starting fresh.",
            ),
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  void _handleAddPlayer() {
    final controller = ref.read(gameControllerProvider.notifier);
    final error = controller.addPlayer(_nameController.text);
    if (error != null) {
      setState(() => _errorText = error);
      return;
    }
    _nameController.clear();
    setState(() => _errorText = null);
    _nameFocusNode.requestFocus();
  }

  void _handleRemovePlayer(Player player) {
    final controller = ref.read(gameControllerProvider.notifier);
    final removed = controller.removePlayer(player.id);
    if (removed == null || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Removed ${removed.$2.name}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            controller.restorePlayer(removed.$1, removed.$2);
          },
        ),
      ),
    );
  }

  Future<void> _showRenameDialog(Player player) async {
    final editController = TextEditingController(text: player.name);
    String? dialogError;

    final updated = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.window,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.ticket),
                side: const BorderSide(color: AppColors.brass, width: 2),
              ),
              title: const Text('Rename player'),
              content: TextField(
                controller: editController,
                autofocus: true,
                maxLength: AppConstraints.maxNameLength,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  hintText: 'Player name',
                  errorText: dialogError,
                ),
                onChanged: (_) {
                  if (dialogError != null) {
                    setDialogState(() => dialogError = null);
                  }
                },
                onSubmitted: (_) {
                  final err = ref
                      .read(gameControllerProvider.notifier)
                      .renamePlayer(player.id, editController.text);
                  if (err != null) {
                    setDialogState(() => dialogError = err);
                  } else {
                    Navigator.of(context).pop(true);
                  }
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final err = ref
                        .read(gameControllerProvider.notifier)
                        .renamePlayer(player.id, editController.text);
                    if (err != null) {
                      setDialogState(() => dialogError = err);
                    } else {
                      Navigator.of(context).pop(true);
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    editController.dispose();
    if (updated == true && mounted) {
      setState(() => _errorText = null);
    }
  }

  void _handleStartGame() {
    ScaffoldMessenger.of(context).clearSnackBars();
    final started = ref.read(gameControllerProvider.notifier).startGame();
    if (started && mounted) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.game);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameControllerProvider);
    final players = gameState.players;
    final atMaxPlayers = players.length >= AppConstraints.maxPlayers;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppConstraints.maxContentWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Five Things Roulette',
                              style: AppTypography.displayTitle(fontSize: 32),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            const Text(
                              'Add ${AppConstraints.minPlayers}–${AppConstraints.maxPlayers} players around one phone.',
                              style: AppTypography.label,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Settings',
                        onPressed: () => showSettingsSheet(context),
                        icon: const Icon(
                          Symbols.settings_rounded,
                          weight: 600,
                          color: AppColors.brass,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nameController,
                          focusNode: _nameFocusNode,
                          enabled: !atMaxPlayers,
                          maxLength: AppConstraints.maxNameLength,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          decoration: InputDecoration(
                            hintText: atMaxPlayers
                                ? 'Max ${AppConstraints.maxPlayers} players'
                                : 'Enter player name',
                            errorText: _errorText,
                            counterText: '',
                          ),
                          onChanged: (_) {
                            if (_errorText != null) {
                              setState(() => _errorText = null);
                            }
                          },
                          onSubmitted: (_) {
                            if (!atMaxPlayers) _handleAddPlayer();
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      SizedBox(
                        height: 56,
                        child: ElevatedButton.icon(
                          onPressed: atMaxPlayers ? null : _handleAddPlayer,
                          icon: const Icon(
                            Symbols.add_rounded,
                            weight: 600,
                            size: 22,
                          ),
                          label: const Text('Add'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Players (${players.length}/${AppConstraints.maxPlayers})',
                        style: AppTypography.label.copyWith(
                          color: AppColors.chalk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (players.isNotEmpty)
                        const Text(
                          'Tap a ticket to rename',
                          style: AppTypography.label,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Expanded(
                    child: players.isEmpty
                        ? Center(
                            child: Text(
                              'Add at least ${AppConstraints.minPlayers} players',
                              style: AppTypography.body.copyWith(
                                color: AppColors.sage,
                              ),
                            ),
                          )
                        : SingleChildScrollView(
                            child: Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                for (final player in players)
                                  _TicketStub(
                                    player: player,
                                    onTap: () => _showRenameDialog(player),
                                    onRemove: () =>
                                        _handleRemovePlayer(player),
                                  ),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (!gameState.canStart)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(
                        'Add at least ${AppConstraints.minPlayers} players',
                        textAlign: TextAlign.center,
                        style: AppTypography.label,
                      ),
                    ),
                  _StartGameButton(
                    enabled: gameState.canStart,
                    onPressed: _handleStartGame,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TicketStub extends StatelessWidget {
  const _TicketStub({
    required this.player,
    required this.onTap,
    required this.onRemove,
  });

  final Player player;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final fillColor = AppColors.ticketColorFor(player.colorIndex);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: CustomPaint(
        painter: TicketPainter(
          fillColor: fillColor,
          shadowOffset: 4,
          notchRadius: 5,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppConstraints.minTouchTarget,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(AppRadii.ticket),
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: AppSpacing.lg,
                    right: AppSpacing.xs,
                    top: AppSpacing.sm,
                    bottom: AppSpacing.sm,
                  ),
                  child: Text(
                    player.name,
                    style: AppTypography.ticketName(
                      player.name,
                      fontSize: 17,
                    ),
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Remove ${player.name}',
                child: InkResponse(
                  onTap: onRemove,
                  radius: 24,
                  child: const SizedBox(
                    width: AppConstraints.minTouchTarget,
                    height: AppConstraints.minTouchTarget,
                    child: Center(
                      child: Icon(
                        Symbols.close_rounded,
                        weight: 600,
                        size: 20,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StartGameButton extends StatelessWidget {
  const _StartGameButton({
    required this.enabled,
    required this.onPressed,
  });

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: OutlinedButton(
        onPressed: enabled ? onPressed : null,
        style: OutlinedButton.styleFrom(
          backgroundColor:
              enabled ? AppColors.arcadeRed : AppColors.window,
          foregroundColor: enabled ? AppColors.chalk : AppColors.sage,
          side: BorderSide(
            color: enabled ? AppColors.lamp : AppColors.lampOff,
            width: 2.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.ticket),
          ),
        ),
        child: const Text(
          'Start game',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
