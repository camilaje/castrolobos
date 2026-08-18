import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/room.dart';
import '../models/player.dart';
import '../models/role.dart';
import '../providers/auth_provider.dart';
import '../providers/room_provider.dart';
import '../widgets/timer_widget.dart';
import '../widgets/player_grid.dart';

class GameScreen extends ConsumerWidget {
  final String roomId;
  const GameScreen({super.key, required this.roomId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomAsync = ref.watch(roomProvider(roomId));
    final playersAsync = ref.watch(playersProvider(roomId));
    final uid = ref.watch(currentUidProvider);

    return roomAsync.when(
      loading: () => const _DarkScaffold(child: Center(child: CircularProgressIndicator())),
      error: (e, _) => _DarkScaffold(child: Center(child: Text('$e', style: const TextStyle(color: Colors.white)))),
      data: (room) {
        if (room == null) return const _DarkScaffold(child: Center(child: Text('Sala no encontrada', style: TextStyle(color: Colors.white))));

        if (room.estado == GameEstado.finalizado) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            context.go('/sala/$roomId/fin');
          });
          return const _DarkScaffold(child: Center(child: CircularProgressIndicator()));
        }

        return playersAsync.when(
          loading: () => const _DarkScaffold(child: Center(child: CircularProgressIndicator())),
          error: (e, _) => _DarkScaffold(child: Center(child: Text('$e'))),
          data: (players) {
            final me = players.where((p) => p.id == uid).firstOrNull;
            return _GameBody(room: room, players: players, me: me, roomId: roomId);
          },
        );
      },
    );
  }
}

class _GameBody extends ConsumerWidget {
  final Room room;
  final List<Player> players;
  final Player? me;
  final String roomId;

  const _GameBody({
    required this.room,
    required this.players,
    required this.me,
    required this.roomId,
  });

  String get _faseTitulo {
    switch (room.estado) {
      case GameEstado.noche:
        switch (room.faseNoche) {
          case FaseNoche.cupidoActua:
            return 'Cupido actúa';
          case FaseNoche.videnteActua:
            return 'La Vidente investiga';
          case FaseNoche.lobosActuan:
            return 'Los Lobos eligen víctima';
          case FaseNoche.brujaActua:
            return 'La Bruja decide';
          case FaseNoche.cazadorActua:
            return 'El Cazador dispara';
          case FaseNoche.resolucion:
          case null:
            return 'Resolución de la noche...';
        }
      case GameEstado.dia:
        return 'Amanecer — Ronda ${room.rondaActual}';
      case GameEstado.votacion:
        return 'Votación de linchamiento';
      default:
        return '';
    }
  }

  bool get _esMiTurno {
    if (me == null || !me!.vivo) return false;
    final rol = me!.rol;
    switch (room.faseNoche) {
      case FaseNoche.cupidoActua:
        return rol == Role.cupido;
      case FaseNoche.videnteActua:
        return rol == Role.vidente;
      case FaseNoche.lobosActuan:
        return rol == Role.hombresLobo;
      case FaseNoche.brujaActua:
        return rol == Role.bruja;
      case FaseNoche.cazadorActua:
        return rol == Role.cazador;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D0D1A),
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_faseTitulo, style: const TextStyle(fontSize: 14)),
            Text(
              'Ronda ${room.rondaActual}',
              style: const TextStyle(fontSize: 11, color: Colors.white38),
            ),
          ],
        ),
        actions: [
          if (me != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _rolColor(me!.rol).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _rolColor(me!.rol).withOpacity(0.5)),
                  ),
                  child: Text(
                    me!.rol?.nombre ?? '?',
                    style: TextStyle(
                      color: _rolColor(me!.rol),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _EstadoBanner(room: room, esMiTurno: _esMiTurno),
              const SizedBox(height: 16),
              Expanded(
                child: _PhasePanel(
                  room: room,
                  players: players,
                  me: me,
                  roomId: roomId,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _rolColor(Role? rol) {
    switch (rol) {
      case Role.hombresLobo:
        return const Color(0xFFEF5350);
      case Role.vidente:
        return const Color(0xFF42A5F5);
      case Role.bruja:
        return const Color(0xFFAB47BC);
      case Role.cazador:
        return const Color(0xFFFF8A65);
      case Role.cupido:
        return const Color(0xFFEC407A);
      case Role.aldeano:
        return const Color(0xFF66BB6A);
      case null:
        return Colors.white38;
    }
  }
}

class _EstadoBanner extends StatelessWidget {
  final Room room;
  final bool esMiTurno;

  const _EstadoBanner({required this.room, required this.esMiTurno});

  @override
  Widget build(BuildContext context) {
    final isNight = room.estado == GameEstado.noche;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: isNight
            ? const Color(0xFF1A1A3E)
            : const Color(0xFF2E2A1A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: esMiTurno
              ? const Color(0xFF7B3FBF)
              : (isNight ? const Color(0xFF3A3A7C) : const Color(0xFF7C6A1A)),
          width: esMiTurno ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Text(isNight ? '🌙' : '☀️', style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              esMiTurno ? '¡Es tu turno!' : (isNight ? 'Noche — mantén silencio' : 'Día — debatid en voz alta'),
              style: TextStyle(
                color: esMiTurno ? const Color(0xFF7B3FBF) : Colors.white70,
                fontWeight: esMiTurno ? FontWeight.bold : FontWeight.normal,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhasePanel extends ConsumerStatefulWidget {
  final Room room;
  final List<Player> players;
  final Player? me;
  final String roomId;

  const _PhasePanel({
    required this.room,
    required this.players,
    required this.me,
    required this.roomId,
  });

  @override
  ConsumerState<_PhasePanel> createState() => _PhasePanelState();
}

class _PhasePanelState extends ConsumerState<_PhasePanel> {
  String? _selectedId;
  String? _selectedId2;
  bool _submitted = false;
  bool _usaVida = false;
  bool _usaMuerte = false;
  String? _brujaVidaTarget;
  String? _brujaMuerteTarget;

  void _reset() {
    setState(() {
      _selectedId = null;
      _selectedId2 = null;
      _submitted = false;
      _usaVida = false;
      _usaMuerte = false;
      _brujaVidaTarget = null;
      _brujaMuerteTarget = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final me = widget.me;
    final players = widget.players;
    final vivosNoYo = players.where((p) => p.vivo && p.id != me?.id).toList();
    final vivos = players.where((p) => p.vivo).toList();

    if (room.estado == GameEstado.dia) {
      return _AmanecerPanel(roomId: widget.roomId, ronda: room.rondaActual, ref: ref);
    }

    if (room.estado == GameEstado.votacion) {
      return _VotacionPanel(
        roomId: widget.roomId,
        ronda: room.rondaActual,
        players: players,
        me: me,
        ref: ref,
      );
    }

    if (room.estado != GameEstado.noche) return const SizedBox();

    final fase = room.faseNoche;

    // Turno de Cupido
    if (fase == FaseNoche.cupidoActua && me?.rol == Role.cupido) {
      return _AccionPanel(
        titulo: 'Cupido — Elige dos enamorados',
        descripcion: 'Selecciona dos jugadores que quedarán enamorados para siempre.',
        children: [
          PlayerGrid(
            players: vivos,
            selectedId: _selectedId,
            onSelect: (p) => setState(() => _selectedId = p.id),
          ),
          const SizedBox(height: 12),
          PlayerGrid(
            players: vivos,
            selectedId: _selectedId2,
            disabledIds: _selectedId != null ? {_selectedId!} : {},
            onSelect: (p) => setState(() => _selectedId2 = p.id),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: (_selectedId != null && _selectedId2 != null && !_submitted)
                ? () async {
                    setState(() => _submitted = true);
                    await ref.read(roomServiceProvider).submitCupidoAccion(
                        widget.roomId, room.rondaActual, _selectedId!, _selectedId2!);
                  }
                : null,
            child: const Text('Confirmar enamorados'),
          ),
        ],
      );
    }

    // Turno de Vidente
    if (fase == FaseNoche.videnteActua && me?.rol == Role.vidente) {
      final nightActionsAsync = ref.watch(nightActionsProvider(
          (roomId: widget.roomId, ronda: room.rondaActual)));

      return nightActionsAsync.when(
        data: (na) {
          final resultado = na?.videnteResultado;
          final objetivo = na?.videnteObjetivo;

          if (objetivo != null && resultado != null) {
            final target = players.where((p) => p.id == objetivo).firstOrNull;
            return _AccionPanel(
              titulo: 'Vidente — Resultado',
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: resultado
                        ? const Color(0xFF4A0000)
                        : const Color(0xFF003A00),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(resultado ? '🐺' : '✅',
                          style: const TextStyle(fontSize: 48)),
                      const SizedBox(height: 12),
                      Text(
                        '${target?.nombre ?? objetivo} es ${resultado ? 'HOMBRE LOBO' : 'inocente'}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          return _AccionPanel(
            titulo: 'Vidente — Investiga un jugador',
            descripcion: 'Solo tú verás el resultado.',
            children: [
              PlayerGrid(
                players: vivosNoYo,
                selectedId: _selectedId,
                onSelect: (p) => setState(() => _selectedId = p.id),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: (_selectedId != null && !_submitted)
                    ? () async {
                        setState(() => _submitted = true);
                        await ref.read(roomServiceProvider).submitVidenteAccion(
                            widget.roomId, room.rondaActual, me!.id, _selectedId!);
                      }
                    : null,
                child: const Text('Investigar'),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text('$e'),
      );
    }

    // Turno de Lobos
    if (fase == FaseNoche.lobosActuan && me?.rol == Role.hombresLobo) {
      final companeros = players.where((p) => p.rol == Role.hombresLobo && p.vivo).toList();
      final objetivos = players.where((p) => p.vivo && p.rol != Role.hombresLobo).toList();

      return _AccionPanel(
        titulo: 'Lobos — Elegid vuestra víctima',
        descripcion: 'Coordínate en voz baja con tus compañeros lobos:\n${companeros.map((p) => p.nombre).join(', ')}',
        children: [
          PlayerGrid(
            players: objetivos,
            selectedId: _selectedId,
            onSelect: (p) => setState(() => _selectedId = p.id),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: (_selectedId != null && !_submitted)
                ? () async {
                    setState(() => _submitted = true);
                    await ref.read(roomServiceProvider).submitLoboVoto(
                        widget.roomId, room.rondaActual, me!.id, _selectedId!);
                  }
                : null,
            child: const Text('Votar víctima'),
          ),
        ],
      );
    }

    // Turno de la Bruja
    if (fase == FaseNoche.brujaActua && me?.rol == Role.bruja) {
      final nightActionsAsync = ref.watch(nightActionsProvider(
          (roomId: widget.roomId, ronda: room.rondaActual)));

      return nightActionsAsync.when(
        data: (na) {
          final victima = na?.loboVictima;
          final victimaNombre = victima != null
              ? players.where((p) => p.id == victima).firstOrNull?.nombre ?? victima
              : 'desconocida';

          if (_submitted) {
            return _AccionPanel(
              titulo: 'Bruja — Pociones usadas',
              children: [
                const Text('Has confirmado tu decisión.',
                    style: TextStyle(color: Colors.white70)),
              ],
            );
          }

          return SingleChildScrollView(
            child: _AccionPanel(
              titulo: 'Bruja — Usa tus pociones',
              descripcion: 'Los lobos han elegido a: $victimaNombre',
              children: [
                CheckboxListTile(
                  value: _usaVida,
                  onChanged: (v) => setState(() {
                    _usaVida = v ?? false;
                    if (_usaVida) _brujaVidaTarget = victima;
                  }),
                  title: Text('Usar poción de VIDA (salvar a $victimaNombre)',
                      style: const TextStyle(color: Colors.greenAccent, fontSize: 13)),
                  activeColor: Colors.green,
                ),
                if (_usaMuerte) ...[
                  const SizedBox(height: 8),
                  const Text('¿A quién matar?',
                      style: TextStyle(color: Colors.white54, fontSize: 13)),
                  PlayerGrid(
                    players: vivos.where((p) => p.id != victima || !_usaVida).toList(),
                    selectedId: _brujaMuerteTarget,
                    onSelect: (p) => setState(() => _brujaMuerteTarget = p.id),
                  ),
                ],
                CheckboxListTile(
                  value: _usaMuerte,
                  onChanged: (v) => setState(() {
                    _usaMuerte = v ?? false;
                    if (!_usaMuerte) _brujaMuerteTarget = null;
                  }),
                  title: const Text('Usar poción de MUERTE (matar a otro jugador)',
                      style: TextStyle(color: Colors.redAccent, fontSize: 13)),
                  activeColor: Colors.red,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    setState(() => _submitted = true);
                    await ref.read(roomServiceProvider).submitBrujaAccion(
                      widget.roomId,
                      room.rondaActual,
                      _usaVida ? _brujaVidaTarget : null,
                      _usaMuerte ? _brujaMuerteTarget : null,
                    );
                  },
                  child: const Text('Confirmar decisión'),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text('$e'),
      );
    }

    // Turno del Cazador
    if (fase == FaseNoche.cazadorActua && me?.rol == Role.cazador) {
      return _AccionPanel(
        titulo: 'Cazador — Dispara tu última bala',
        descripcion: 'Has muerto. Antes de irte, debes eliminar a otro jugador.',
        children: [
          PlayerGrid(
            players: vivosNoYo,
            selectedId: _selectedId,
            onSelect: (p) => setState(() => _selectedId = p.id),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: (_selectedId != null && !_submitted)
                ? () async {
                    setState(() => _submitted = true);
                    await ref.read(roomServiceProvider).submitCazadorDisparo(
                        widget.roomId, room.rondaActual, _selectedId!);
                  }
                : null,
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Disparar'),
          ),
        ],
      );
    }

    // Pantalla de espera para los que no tienen turno
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🌙', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 24),
          const Text(
            'Es de noche...',
            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            room.faseNoche != null ? 'Fase: ${_faseNombre(room.faseNoche!)}' : 'Resolviendo...',
            style: const TextStyle(color: Colors.white38, fontSize: 14),
          ),
          const SizedBox(height: 32),
          const CircularProgressIndicator(color: Color(0xFF7B3FBF)),
        ],
      ),
    );
  }

  String _faseNombre(FaseNoche f) {
    switch (f) {
      case FaseNoche.cupidoActua: return 'Cupido actúa';
      case FaseNoche.videnteActua: return 'La Vidente investiga';
      case FaseNoche.lobosActuan: return 'Los Lobos eligen';
      case FaseNoche.brujaActua: return 'La Bruja decide';
      case FaseNoche.cazadorActua: return 'El Cazador dispara';
      case FaseNoche.resolucion: return 'Resolución';
    }
  }
}

class _AccionPanel extends StatelessWidget {
  final String titulo;
  final String? descripcion;
  final List<Widget> children;

  const _AccionPanel({required this.titulo, this.descripcion, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(titulo,
            style: const TextStyle(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        if (descripcion != null) ...[
          const SizedBox(height: 8),
          Text(descripcion!,
              style: const TextStyle(color: Colors.white54, fontSize: 13)),
        ],
        const SizedBox(height: 20),
        ...children,
      ],
    );
  }
}

class _AmanecerPanel extends StatelessWidget {
  final String roomId;
  final int ronda;
  final WidgetRef ref;

  const _AmanecerPanel({required this.roomId, required this.ronda, required this.ref});

  @override
  Widget build(BuildContext context) {
    final eventosAsync = ref.watch(eventosProvider(roomId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('☀️ Amanecer',
            style: TextStyle(
                color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Expanded(
          child: eventosAsync.when(
            data: (eventos) {
              if (eventos.isEmpty) {
                return const Center(
                    child: Text('Nadie murió esta noche.',
                        style: TextStyle(color: Colors.greenAccent)));
              }
              final ultimo = eventos.first;
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A2E),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ultimo.descripcion,
                        style: const TextStyle(color: Colors.white, fontSize: 15)),
                    if (ultimo.muertos.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text('Muertos esta noche:',
                          style: TextStyle(color: Colors.white54, fontSize: 12)),
                      ...ultimo.muertos.map((id) => Text('• $id',
                          style: const TextStyle(color: Colors.redAccent))),
                    ],
                  ],
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('$e'),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Debatid en voz alta. La votación comenzará pronto.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white38, fontSize: 13),
        ),
      ],
    );
  }
}

class _VotacionPanel extends ConsumerStatefulWidget {
  final String roomId;
  final int ronda;
  final List<Player> players;
  final Player? me;
  final WidgetRef ref;

  const _VotacionPanel({
    required this.roomId,
    required this.ronda,
    required this.players,
    required this.me,
    required this.ref,
  });

  @override
  ConsumerState<_VotacionPanel> createState() => _VotacionPanelState();
}

class _VotacionPanelState extends ConsumerState<_VotacionPanel> {
  String? _selectedId;
  bool _voted = false;

  @override
  Widget build(BuildContext context) {
    final me = widget.me;
    final vivos = widget.players.where((p) => p.vivo).toList();
    final votosAsync = ref.watch(votosProvider((roomId: widget.roomId, ronda: widget.ronda)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Votación — ¿A quién linchar?',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('Vota públicamente. El más votado es eliminado.',
            style: TextStyle(color: Colors.white54, fontSize: 13)),
        const SizedBox(height: 20),
        Expanded(
          child: votosAsync.when(
            data: (votos) {
              final conteo = <String, int>{};
              for (final v in votos.values) {
                conteo[v] = (conteo[v] ?? 0) + 1;
              }
              return ListView(
                children: vivos.map((p) {
                  final disabled = p.id == me?.id || !me!.vivo;
                  final votoCount = conteo[p.id] ?? 0;
                  final yoVotePor = votos[me?.id] == p.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      tileColor: yoVotePor
                          ? const Color(0xFF7B3FBF).withOpacity(0.2)
                          : const Color(0xFF1A1A2E),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF2A2A4A),
                        child: Text(p.nombre[0].toUpperCase(),
                            style: const TextStyle(color: Colors.white)),
                      ),
                      title: Text(p.nombre,
                          style: const TextStyle(color: Colors.white)),
                      subtitle: votoCount > 0
                          ? Text('$votoCount voto${votoCount > 1 ? 's' : ''}',
                              style: const TextStyle(color: Colors.orangeAccent))
                          : null,
                      trailing: disabled
                          ? null
                          : (_voted
                              ? null
                              : FilledButton(
                                  onPressed: () async {
                                    setState(() {
                                      _selectedId = p.id;
                                      _voted = true;
                                    });
                                    await ref.read(roomServiceProvider).submitVoto(
                                        widget.roomId, widget.ronda, me!.id, p.id);
                                  },
                                  style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF7B3FBF)),
                                  child: const Text('Votar'),
                                )),
                    ),
                  );
                }).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('$e'),
          ),
        ),
        if (!me!.vivo)
          const Text('Estás muerto — solo puedes observar.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 13)),
      ],
    );
  }
}

class _DarkScaffold extends StatelessWidget {
  final Widget child;
  const _DarkScaffold({required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      body: child,
    );
  }
}
