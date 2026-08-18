import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/role.dart';
import '../providers/auth_provider.dart';
import '../providers/room_provider.dart';

class RoleRevealScreen extends ConsumerStatefulWidget {
  final String roomId;
  const RoleRevealScreen({super.key, required this.roomId});

  @override
  ConsumerState<RoleRevealScreen> createState() => _RoleRevealScreenState();
}

class _RoleRevealScreenState extends ConsumerState<RoleRevealScreen>
    with SingleTickerProviderStateMixin {
  bool _revealed = false;
  late AnimationController _ctrl;
  late Animation<double> _flipAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _flipAnim = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _reveal() {
    setState(() => _revealed = true);
    _ctrl.forward();
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(currentUidProvider);
    final playersAsync = ref.watch(playersProvider(widget.roomId));
    final roomAsync = ref.watch(roomProvider(widget.roomId));

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: playersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('$e')),
            data: (players) {
              final me = players.where((p) => p.id == uid).firstOrNull;
              if (me == null) {
                return const Center(
                    child: Text('No encontrado',
                        style: TextStyle(color: Colors.white)));
              }
              final rol = me.rol;

              return Column(
                children: [
                  const Spacer(),
                  const Text(
                    'Tu rol secreto',
                    style: TextStyle(color: Colors.white54, fontSize: 16),
                  ),
                  const SizedBox(height: 32),
                  GestureDetector(
                    onTap: _revealed ? null : _reveal,
                    child: AnimatedBuilder(
                      animation: _flipAnim,
                      builder: (context, child) {
                        final angle = _flipAnim.value * 3.14159;
                        final showFront = _flipAnim.value < 0.5;
                        return Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.001)
                            ..rotateY(angle),
                          child: showFront
                              ? _CardBack()
                              : Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.identity()..rotateY(3.14159),
                                  child: _CardFront(rol: rol),
                                ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (!_revealed)
                    const Text(
                      'Toca la carta para revelar tu rol',
                      style: TextStyle(color: Colors.white38, fontSize: 14),
                    ),
                  if (_revealed && rol != null) ...[
                    Text(
                      rol.nombre,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      rol.descripcion,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                  const Spacer(),
                  roomAsync.when(
                    data: (room) {
                      if (room == null) return const SizedBox();
                      return FilledButton(
                        onPressed: _revealed
                            ? () => context.go('/sala/${widget.roomId}/juego')
                            : null,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(double.infinity, 52),
                          backgroundColor: const Color(0xFF7B3FBF),
                        ),
                        child: const Text('Entendido, continuar'),
                      );
                    },
                    loading: () => const SizedBox(),
                    error: (_, __) => const SizedBox(),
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

class _CardBack extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      height: 320,
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF7B3FBF), width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7B3FBF).withOpacity(0.3),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: const Center(
        child: Text('🐺', style: TextStyle(fontSize: 72)),
      ),
    );
  }
}

class _CardFront extends StatelessWidget {
  final Role? rol;
  const _CardFront({this.rol});

  Color get _color {
    if (rol == null) return Colors.grey;
    switch (rol!) {
      case Role.hombresLobo:
        return const Color(0xFFB71C1C);
      case Role.vidente:
        return const Color(0xFF1565C0);
      case Role.bruja:
        return const Color(0xFF4A148C);
      case Role.cazador:
        return const Color(0xFF4E342E);
      case Role.cupido:
        return const Color(0xFFC62828);
      case Role.aldeano:
        return const Color(0xFF2E7D32);
    }
  }

  String get _emoji {
    if (rol == null) return '?';
    switch (rol!) {
      case Role.hombresLobo:
        return '🐺';
      case Role.vidente:
        return '🔮';
      case Role.bruja:
        return '🧙‍♀️';
      case Role.cazador:
        return '🏹';
      case Role.cupido:
        return '💘';
      case Role.aldeano:
        return '🧑‍🌾';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      height: 320,
      decoration: BoxDecoration(
        color: _color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: _color.withOpacity(0.5), blurRadius: 20, spreadRadius: 2),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(_emoji, style: const TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          Text(
            rol?.nombre ?? '?',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
