import 'package:cloud_functions/cloud_functions.dart';

class FunctionsService {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  Future<Map<String, dynamic>> _call(String name, Map<String, dynamic> data) async {
    final result = await _functions.httpsCallable(name).call(data);
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<Map<String, dynamic>> crearSala({
    required String nombre,
    required String anfitrionId,
  }) =>
      _call('crearSala', {'nombre': nombre, 'anfitrionId': anfitrionId});

  Future<Map<String, dynamic>> unirseASala({
    required String codigo,
    required String playerId,
    required String nombre,
  }) =>
      _call('unirseASala', {'codigo': codigo, 'playerId': playerId, 'nombre': nombre});

  Future<void> iniciarPartida({required String roomId}) =>
      _call('iniciarPartida', {'roomId': roomId});

  Future<void> avanzarFase({required String roomId}) =>
      _call('avanzarFase', {'roomId': roomId});

  Future<void> resolverNoche({required String roomId}) =>
      _call('resolverNoche', {'roomId': roomId});

  Future<void> resolverLinchamiento({required String roomId, required int ronda}) =>
      _call('resolverLinchamiento', {'roomId': roomId, 'ronda': ronda});

  Future<void> resolverSegundaVuelta({required String roomId, required int ronda}) =>
      _call('resolverSegundaVuelta', {'roomId': roomId, 'ronda': ronda});

  Future<void> votarAlguacil({
    required String roomId,
    required String votanteId,
    required String candidatoId,
  }) =>
      _call('votarAlguacil', {
        'roomId': roomId,
        'votanteId': votanteId,
        'candidatoId': candidatoId,
      });

  Future<void> nominarSucesorAlguacil({
    required String roomId,
    required String sucesorId,
  }) =>
      _call('nominarSucesorAlguacil', {'roomId': roomId, 'sucesorId': sucesorId});
}
