import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../providers/room_provider.dart';
import '../services/functions_service.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _nombreCtrl = TextEditingController();
  final _codigoCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _codigoCtrl.dispose();
    super.dispose();
  }

  Future<void> _ensureAuth() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      await ref.read(authServiceProvider).signInAnonymously();
    }
  }

  Future<void> _crearSala() async {
    final nombre = _nombreCtrl.text.trim();
    if (nombre.isEmpty) {
      setState(() => _error = 'Ingresa tu nombre');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await _ensureAuth();
      final uid = ref.read(authServiceProvider).uid!;
      final fn = ref.read(functionsServiceProvider);
      final result = await fn.crearSala(nombre: nombre, anfitrionId: uid);
      final roomId = result['roomId'] as String;
      ref.read(activeRoomIdProvider.notifier).state = roomId;
      if (mounted) context.go('/sala/$roomId');
    } catch (e) {
      setState(() => _error = 'Error al crear sala: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _unirse() async {
    final nombre = _nombreCtrl.text.trim();
    final codigo = _codigoCtrl.text.trim().toUpperCase();
    if (nombre.isEmpty || codigo.isEmpty) {
      setState(() => _error = 'Ingresa tu nombre y el código de sala');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await _ensureAuth();
      final uid = ref.read(authServiceProvider).uid!;
      final fn = ref.read(functionsServiceProvider);
      final result = await fn.unirseASala(codigo: codigo, playerId: uid, nombre: nombre);
      final roomId = result['roomId'] as String;
      ref.read(activeRoomIdProvider.notifier).state = roomId;
      if (mounted) context.go('/sala/$roomId');
    } catch (e) {
      setState(() => _error = 'No se pudo unir: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 40),
                  const Text(
                    '🐺',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 72),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Hombres Lobo',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'de Castropol',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.white54),
                  ),
                  const SizedBox(height: 48),
                  TextField(
                    controller: _nombreCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDeco('Tu nombre'),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _codigoCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDeco('Código de sala (para unirte)'),
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 6,
                  ),
                  const SizedBox(height: 8),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(_error!,
                          style: const TextStyle(color: Colors.redAccent)),
                    ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _loading ? null : _unirse,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: const Color(0xFF7B3FBF),
                    ),
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Text('Unirse a sala',
                            style: TextStyle(fontSize: 16)),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _loading ? null : _crearSala,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: Color(0xFF7B3FBF)),
                      foregroundColor: const Color(0xFF7B3FBF),
                    ),
                    child: const Text('Crear nueva sala',
                        style: TextStyle(fontSize: 16)),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white54),
        filled: true,
        fillColor: const Color(0xFF1A1A2E),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF3A3A5C)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF3A3A5C)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF7B3FBF), width: 2),
        ),
        counterStyle: const TextStyle(color: Colors.white38),
      );
}
