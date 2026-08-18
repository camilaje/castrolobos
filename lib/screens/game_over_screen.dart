import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/room.dart';
import '../providers/room_provider.dart';

class GameOverScreen extends ConsumerWidget {
  final String roomId;
  const GameOverScreen({super.key, required this.roomId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomAsync = ref.watch(roomProvider(roomId));
    final playersAsync = ref.watch(playersProvider(roomId));

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      body: SafeArea(
        child: roomAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (room) {
            if (room == null) {
              return const Center(child: Text('Sala no encontrada', style: TextStyle(color: Colors.white)));
            }
            final ganador = room.ganador;
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Spacer(),
                  Text(_emoji(ganador), style: const TextStyle(fontSize: 80)),
                  const SizedBox(height: 24),
                  Text(
                    '¡Han ganado los\n${ganador?.nombre ?? '?'}!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _color(ganador),
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 40),
                  playersAsync.when(
                    data: (players) => Column(
                      children: [
                        const Text('Roles revelados:',
                            style: TextStyle(color: Colors.white54, fontSize: 14)),
                        const SizedBox(height: 16),
                        ...players.map((p) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    p.nombre,
                                    style: TextStyle(
                                      color: p.vivo ? Colors.white : Colors.white38,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '— ${p.rol?.nombre ?? '?'}',
                                    style: const TextStyle(
                                        color: Colors.white54, fontSize: 14),
                                  ),
                                  if (!p.vivo)
                                    const Text(' 💀',
                                        style: TextStyle(fontSize: 14)),
                                ],
                              ),
                            )),
                      ],
                    ),
                    loading: () => const CircularProgressIndicator(),
                    error: (e, _) => Text('$e'),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () => context.go('/'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                      backgroundColor: const Color(0xFF7B3FBF),
                    ),
                    child: const Text('Volver al inicio', style: TextStyle(fontSize: 16)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  String _emoji(GanadorBando? b) {
    switch (b) {
      case GanadorBando.aldeanos:
        return '🎉';
      case GanadorBando.lobos:
        return '🐺';
      case GanadorBando.enamorados:
        return '💘';
      case null:
        return '🏆';
    }
  }

  Color _color(GanadorBando? b) {
    switch (b) {
      case GanadorBando.aldeanos:
        return const Color(0xFF66BB6A);
      case GanadorBando.lobos:
        return const Color(0xFFEF5350);
      case GanadorBando.enamorados:
        return const Color(0xFFEC407A);
      case null:
        return Colors.white;
    }
  }
}
