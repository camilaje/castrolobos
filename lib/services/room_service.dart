import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/player.dart';
import '../models/room.dart';
import '../models/night_actions.dart';
import '../models/game_event.dart';

class RoomService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- Sala ---

  Stream<Room?> watchRoom(String roomId) {
    return _db.collection('rooms').doc(roomId).snapshots().map((snap) {
      if (!snap.exists) return null;
      return Room.fromFirestore(snap.data()!, snap.id);
    });
  }

  Future<Room?> getRoomByCodigo(String codigo) async {
    final snap = await _db
        .collection('rooms')
        .where('codigo', isEqualTo: codigo.toUpperCase())
        .where('estado', isEqualTo: 'lobby')
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return Room.fromFirestore(snap.docs.first.data(), snap.docs.first.id);
  }

  // --- Jugadores ---

  Stream<List<Player>> watchPlayers(String roomId) {
    return _db
        .collection('rooms')
        .doc(roomId)
        .collection('players')
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => Player.fromFirestore(d.data(), d.id)).toList());
  }

  Future<Player?> getPlayer(String roomId, String playerId) async {
    final snap = await _db
        .collection('rooms')
        .doc(roomId)
        .collection('players')
        .doc(playerId)
        .get();
    if (!snap.exists) return null;
    return Player.fromFirestore(snap.data()!, snap.id);
  }

  Future<void> updatePresencia(String roomId, String playerId) async {
    await _db
        .collection('rooms')
        .doc(roomId)
        .collection('players')
        .doc(playerId)
        .update({'ultimaVez': FieldValue.serverTimestamp(), 'desconectado': false});
  }

  Future<void> setAlguacil(String roomId, String playerId, bool valor) async {
    final batch = _db.batch();
    // Quitar alguacil anterior
    final snap = await _db
        .collection('rooms')
        .doc(roomId)
        .collection('players')
        .where('esAlguacil', isEqualTo: true)
        .get();
    for (final d in snap.docs) {
      batch.update(d.reference, {'esAlguacil': false});
    }
    batch.update(
      _db.collection('rooms').doc(roomId).collection('players').doc(playerId),
      {'esAlguacil': valor},
    );
    await batch.commit();
  }

  // --- Acciones nocturnas del cliente (votos lobos, vidente, etc.) ---

  Future<void> submitLoboVoto(String roomId, int ronda, String votanteId, String objetivoId) async {
    await _db
        .collection('rooms')
        .doc(roomId)
        .collection('loboVotos')
        .doc('$ronda')
        .collection('votos')
        .doc(votanteId)
        .set({'objetivo': objetivoId, 'ts': FieldValue.serverTimestamp()});
  }

  Future<void> submitVidenteAccion(String roomId, int ronda, String playerId, String objetivoId) async {
    await _db
        .collection('rooms')
        .doc(roomId)
        .collection('nightActions')
        .doc('$ronda')
        .set({'videnteObjetivo': objetivoId}, SetOptions(merge: true));
  }

  Future<void> submitBrujaAccion(
      String roomId, int ronda, String? usaVida, String? usaMuerte) async {
    await _db
        .collection('rooms')
        .doc(roomId)
        .collection('nightActions')
        .doc('$ronda')
        .set({
      if (usaVida != null) 'brujaVida': usaVida,
      if (usaMuerte != null) 'brujaMuerte': usaMuerte,
      'brujaActuo': true,
    }, SetOptions(merge: true));
  }

  Future<void> submitCupidoAccion(
      String roomId, int ronda, String enamorado1, String enamorado2) async {
    await _db
        .collection('rooms')
        .doc(roomId)
        .collection('nightActions')
        .doc('$ronda')
        .set({
      'cupidoEnamorado1': enamorado1,
      'cupidoEnamorado2': enamorado2,
      'cupidoActuo': true,
    }, SetOptions(merge: true));
  }

  Future<void> submitCazadorDisparo(
      String roomId, int ronda, String objetivoId) async {
    await _db
        .collection('rooms')
        .doc(roomId)
        .collection('nightActions')
        .doc('$ronda')
        .set({'cazadorDisparo': objetivoId, 'cazadorActuo': true},
            SetOptions(merge: true));
  }

  // --- Votación de linchamiento ---

  Future<void> submitVoto(
      String roomId, int ronda, String votanteId, String objetivoId) async {
    await _db
        .collection('rooms')
        .doc(roomId)
        .collection('votes')
        .doc('$ronda')
        .collection('votos')
        .doc(votanteId)
        .set({'objetivo': objetivoId, 'ts': FieldValue.serverTimestamp()});
  }

  Stream<Map<String, String>> watchVotos(String roomId, int ronda) {
    return _db
        .collection('rooms')
        .doc(roomId)
        .collection('votes')
        .doc('$ronda')
        .collection('votos')
        .snapshots()
        .map((snap) =>
            {for (final d in snap.docs) d.id: d.data()['objetivo'] as String});
  }

  // --- Acciones nocturnas (resultado) ---

  Stream<NightActions?> watchNightActions(String roomId, int ronda) {
    return _db
        .collection('rooms')
        .doc(roomId)
        .collection('nightActions')
        .doc('$ronda')
        .snapshots()
        .map((snap) {
      if (!snap.exists) return null;
      return NightActions.fromFirestore(snap.data()!, ronda);
    });
  }

  // --- Eventos ---

  Stream<List<GameEvent>> watchEventos(String roomId) {
    return _db
        .collection('rooms')
        .doc(roomId)
        .collection('eventos')
        .orderBy('timestamp', descending: true)
        .limit(20)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => GameEvent.fromFirestore(d.data(), d.id)).toList());
  }

  // --- Votación segunda vuelta ---

  Future<void> submitSegundaVueltaVoto(
      String roomId, int ronda, String votanteId, String objetivoId) async {
    await _db
        .collection('rooms')
        .doc(roomId)
        .collection('votes')
        .doc('${ronda}_segunda')
        .collection('votos')
        .doc(votanteId)
        .set({'objetivo': objetivoId, 'ts': FieldValue.serverTimestamp()});
  }

  Stream<Map<String, String>> watchVotosSegundaVuelta(String roomId, int ronda) {
    return _db
        .collection('rooms')
        .doc(roomId)
        .collection('votes')
        .doc('${ronda}_segunda')
        .collection('votos')
        .snapshots()
        .map((snap) =>
            {for (final d in snap.docs) d.id: d.data()['objetivo'] as String});
  }
}
