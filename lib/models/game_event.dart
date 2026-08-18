enum EventoTipo {
  amanecer,
  linchamiento,
  cambioRonda,
  victoriaBando,
  jugadorSalio,
}

class GameEvent {
  final String id;
  final EventoTipo tipo;
  final String descripcion;
  final List<String> muertos;
  final int ronda;
  final DateTime timestamp;

  const GameEvent({
    required this.id,
    required this.tipo,
    required this.descripcion,
    required this.muertos,
    required this.ronda,
    required this.timestamp,
  });

  factory GameEvent.fromFirestore(Map<String, dynamic> data, String id) {
    return GameEvent(
      id: id,
      tipo: EventoTipo.values.firstWhere(
        (e) => e.name == (data['tipo'] ?? ''),
        orElse: () => EventoTipo.cambioRonda,
      ),
      descripcion: data['descripcion'] ?? '',
      muertos: List<String>.from(data['muertos'] ?? []),
      ronda: data['ronda'] ?? 0,
      timestamp: data['timestamp'] != null
          ? (data['timestamp'] as dynamic).toDate()
          : DateTime.now(),
    );
  }
}
