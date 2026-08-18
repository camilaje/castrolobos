import 'package:flutter/material.dart';
import '../models/player.dart';
import 'player_avatar.dart';

class PlayerGrid extends StatelessWidget {
  final List<Player> players;
  final String? selectedId;
  final bool soloVivos;
  final ValueChanged<Player>? onSelect;
  final Set<String> disabledIds;

  const PlayerGrid({
    super.key,
    required this.players,
    this.selectedId,
    this.soloVivos = true,
    this.onSelect,
    this.disabledIds = const {},
  });

  @override
  Widget build(BuildContext context) {
    final lista = soloVivos ? players.where((p) => p.vivo).toList() : players;
    return Wrap(
      spacing: 12,
      runSpacing: 16,
      alignment: WrapAlignment.center,
      children: lista.map((p) {
        final disabled = disabledIds.contains(p.id);
        return Opacity(
          opacity: disabled ? 0.35 : 1.0,
          child: PlayerAvatar(
            player: p,
            highlighted: p.id == selectedId,
            onTap: disabled ? null : () => onSelect?.call(p),
          ),
        );
      }).toList(),
    );
  }
}
