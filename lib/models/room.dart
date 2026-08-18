enum GameEstado {
  lobby,
  repartoRoles,
  noche,
  dia,
  votacion,
  finalizado,
}

enum FaseNoche {
  cupidoActua,
  videnteActua,
  lobosActuan,
  brujaActua,
  cazadorActua,
  resolucion,
}

enum GanadorBando {
  aldeanos,
  lobos,
  enamorados,
}

extension GameEstadoExt on GameEstado {
  String toJson() => name;
  static GameEstado fromJson(String v) =>
      GameEstado.values.firstWhere((e) => e.name == v);
}

extension FaseNocheExt on FaseNoche {
  String toJson() => name;
  static FaseNoche fromJson(String v) =>
      FaseNoche.values.firstWhere((e) => e.name == v, orElse: () => FaseNoche.resolucion);
}

extension GanadorBandoExt on GanadorBando {
  String toJson() => name;
  static GanadorBando fromJson(String v) =>
      GanadorBando.values.firstWhere((e) => e.name == v);

  String get nombre {
    switch (this) {
      case GanadorBando.aldeanos:
        return 'Aldeanos';
      case GanadorBando.lobos:
        return 'Hombres Lobo';
      case GanadorBando.enamorados:
        return 'Enamorados';
    }
  }
}

class RoomConfig {
  final int tiempoDiscusion;
  final int tiempoVotacion;
  final int tiempoAccionNocturna;
  final int tiempoReconexion;
  final int rondasDesconexionMax;

  const RoomConfig({
    this.tiempoDiscusion = 180,
    this.tiempoVotacion = 60,
    this.tiempoAccionNocturna = 60,
    this.tiempoReconexion = 60,
    this.rondasDesconexionMax = 2,
  });

  factory RoomConfig.fromMap(Map<String, dynamic> m) => RoomConfig(
        tiempoDiscusion: m['tiempoDiscusion'] ?? 180,
        tiempoVotacion: m['tiempoVotacion'] ?? 60,
        tiempoAccionNocturna: m['tiempoAccionNocturna'] ?? 60,
        tiempoReconexion: m['tiempoReconexion'] ?? 60,
        rondasDesconexionMax: m['rondasDesconexionMax'] ?? 2,
      );

  Map<String, dynamic> toMap() => {
        'tiempoDiscusion': tiempoDiscusion,
        'tiempoVotacion': tiempoVotacion,
        'tiempoAccionNocturna': tiempoAccionNocturna,
        'tiempoReconexion': tiempoReconexion,
        'rondasDesconexionMax': rondasDesconexionMax,
      };
}

class Room {
  final String id;
  final String codigo;
  final GameEstado estado;
  final int rondaActual;
  final FaseNoche? faseNoche;
  final String anfitrionId;
  final RoomConfig config;
  final GanadorBando? ganador;
  final List<String> jugadoresIds;
  final DateTime? faseExpira;

  const Room({
    required this.id,
    required this.codigo,
    required this.estado,
    required this.rondaActual,
    required this.anfitrionId,
    required this.config,
    required this.jugadoresIds,
    this.faseNoche,
    this.ganador,
    this.faseExpira,
  });

  factory Room.fromFirestore(Map<String, dynamic> data, String id) {
    return Room(
      id: id,
      codigo: data['codigo'] ?? '',
      estado: GameEstadoExt.fromJson(data['estado'] ?? 'lobby'),
      rondaActual: data['rondaActual'] ?? 0,
      faseNoche: data['faseNoche'] != null
          ? FaseNocheExt.fromJson(data['faseNoche'])
          : null,
      anfitrionId: data['anfitrionId'] ?? '',
      config: data['config'] != null
          ? RoomConfig.fromMap(Map<String, dynamic>.from(data['config']))
          : const RoomConfig(),
      ganador: data['ganador'] != null
          ? GanadorBandoExt.fromJson(data['ganador'])
          : null,
      jugadoresIds: List<String>.from(data['jugadoresIds'] ?? []),
      faseExpira: data['faseExpira'] != null
          ? (data['faseExpira'] as dynamic).toDate()
          : null,
    );
  }
}
