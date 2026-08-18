import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/player.dart';
import '../models/room.dart';
import '../models/night_actions.dart';
import '../models/game_event.dart';
import '../services/room_service.dart';
import '../services/functions_service.dart';

final roomServiceProvider = Provider<RoomService>((ref) => RoomService());
final functionsServiceProvider = Provider<FunctionsService>((ref) => FunctionsService());

// ID de sala activa (se setea al crear o unirse)
final activeRoomIdProvider = StateProvider<String?>((ref) => null);

// Stream de la sala activa
final roomProvider = StreamProvider.family<Room?, String>((ref, roomId) {
  return ref.watch(roomServiceProvider).watchRoom(roomId);
});

// Stream de jugadores de la sala activa
final playersProvider = StreamProvider.family<List<Player>, String>((ref, roomId) {
  return ref.watch(roomServiceProvider).watchPlayers(roomId);
});

// Stream de votos del linchamiento
final votosProvider = StreamProvider.family<Map<String, String>, ({String roomId, int ronda})>(
  (ref, args) {
    return ref.watch(roomServiceProvider).watchVotos(args.roomId, args.ronda);
  },
);

// Stream de votos segunda vuelta
final votosSegundaProvider =
    StreamProvider.family<Map<String, String>, ({String roomId, int ronda})>(
  (ref, args) {
    return ref.watch(roomServiceProvider).watchVotosSegundaVuelta(args.roomId, args.ronda);
  },
);

// Stream de acciones nocturnas
final nightActionsProvider =
    StreamProvider.family<NightActions?, ({String roomId, int ronda})>(
  (ref, args) {
    return ref.watch(roomServiceProvider).watchNightActions(args.roomId, args.ronda);
  },
);

// Stream de eventos
final eventosProvider = StreamProvider.family<List<GameEvent>, String>((ref, roomId) {
  return ref.watch(roomServiceProvider).watchEventos(roomId);
});

// Jugador propio (derivado de players + uid)
final myPlayerProvider =
    Provider.family<Player?, ({String roomId, String uid})>((ref, args) {
  final players = ref.watch(playersProvider(args.roomId)).value ?? [];
  try {
    return players.firstWhere((p) => p.id == args.uid);
  } catch (_) {
    return null;
  }
});
