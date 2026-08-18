import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/room.dart';
import '../models/player.dart';
import '../providers/auth_provider.dart';
import '../providers/room_provider.dart';

class LobbyScreen extends ConsumerWidget {
  final String roomId;
  const LobbyScreen({super.key, required this.roomId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomAsync = ref.watch(roomProvider(roomId));
    final playersAsync = ref.watch(playersProvider(roomId));
    final uid = ref.watch(currentUidProvider);

    return roomAsync.when(
      loading: () => const _LoadingScaffold(),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (room) {
        if (room == null) {
          return const Scaffold(body: Center(child: Text('Sala no encontrada')));
        }

        // Redirigir si el juego ya empezó
        if (room.estado != GameEstado.lobby) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            context.go('/sala/$roomId/juego');
          });
        }

        final isAnfitrion = room.anfitrionId == uid;

        return Scaffold(
          backgroundColor: const Color(0xFF0D0D1A),
          appBar: AppBar(
            backgroundColor: const Color(0xFF0D0D1A),
            foregroundColor: Colors.white,
            title: Row(
              children: [
                const Text('Sala: ', style: TextStyle(color: Colors.white54)),
                _CodigoBadge(codigo: room.codigo),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.copy),
                tooltip: 'Copiar código',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: room.codigo));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Código copiado')),
                  );
                },
              ),
            ],
          ),
          body: playersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('$e')),
            data: (players) => _LobbyBody(
              room: room,
              players: players,
              uid: uid,
              isAnfitrion: isAnfitrion,
              roomId: roomId,
              ref: ref,
            ),
          ),
        );
      },
    );
  }
}

class _LobbyBody extends StatelessWidget {
  final Room room;
  final List<Player> players;
  final String? uid;
  final bool isAnfitrion;
  final String roomId;
  final WidgetRef ref;

  const _LobbyBody({
    required this.room,
    required this.players,
    required this.uid,
    required this.isAnfitrion,
    required this.roomId,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    final canStart = players.length >= 5;
    final alguacil = players.where((p) => p.esAlguacil).firstOrNull;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${players.length} jugadores en la sala',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              'Mínimo 5 para iniciar',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: canStart ? Colors.green : Colors.orange,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: ListView.separated(
                itemCount: players.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final p = players[i];
                  final esYo = p.id == uid;
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A2E),
                      borderRadius: BorderRadius.circular(12),
                      border: esYo
                          ? Border.all(color: const Color(0xFF7B3FBF))
                          : null,
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: const Color(0xFF7B3FBF),
                          child: Text(p.nombre[0].toUpperCase(),
                              style: const TextStyle(color: Colors.white)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.nombre,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600)),
                              if (p.id == room.anfitrionId)
                                const Text('Anfitrión',
                                    style: TextStyle(
                                        color: Colors.amber, fontSize: 11)),
                            ],
                          ),
                        ),
                        if (p.esAlguacil)
                          const Tooltip(
                            message: 'Alguacil',
                            child: Icon(Icons.star, color: Colors.amber, size: 20),
                          ),
                        if (isAnfitrion && !p.esAlguacil)
                          TextButton(
                            onPressed: () async {
                              await ref
                                  .read(roomServiceProvider)
                                  .setAlguacil(roomId, p.id, true);
                            },
                            child: const Text('Alguacil',
                                style: TextStyle(fontSize: 11)),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            if (alguacil != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Alguacil: ${alguacil.nombre}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.amber, fontSize: 13),
                ),
              ),
            if (isAnfitrion)
              FilledButton(
                onPressed: canStart
                    ? () async {
                        try {
                          await ref
                              .read(functionsServiceProvider)
                              .iniciarPartida(roomId: roomId);
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: $e')),
                            );
                          }
                        }
                      }
                    : null,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: const Color(0xFF7B3FBF),
                ),
                child: const Text('Iniciar partida', style: TextStyle(fontSize: 16)),
              )
            else
              const Text(
                'Esperando que el anfitrión inicie...',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white38, fontSize: 14),
              ),
          ],
        ),
      ),
    );
  }
}

class _CodigoBadge extends StatelessWidget {
  final String codigo;
  const _CodigoBadge({required this.codigo});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF7B3FBF).withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF7B3FBF)),
      ),
      child: Text(
        codigo,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          letterSpacing: 3,
          fontSize: 16,
        ),
      ),
    );
  }
}

class _LoadingScaffold extends StatelessWidget {
  const _LoadingScaffold();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF0D0D1A),
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
