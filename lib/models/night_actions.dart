class NightActions {
  final int ronda;
  final String? loboVictima;
  final String? brujaVida;
  final String? brujaMuerte;
  final String? cazadorDisparo;
  final String? cupidoEnamorado1;
  final String? cupidoEnamorado2;
  final String? videnteObjetivo;
  final bool? videnteResultado;
  final List<String> muertosNoche;

  const NightActions({
    required this.ronda,
    this.loboVictima,
    this.brujaVida,
    this.brujaMuerte,
    this.cazadorDisparo,
    this.cupidoEnamorado1,
    this.cupidoEnamorado2,
    this.videnteObjetivo,
    this.videnteResultado,
    this.muertosNoche = const [],
  });

  factory NightActions.fromFirestore(Map<String, dynamic> data, int ronda) {
    return NightActions(
      ronda: ronda,
      loboVictima: data['loboVictima'],
      brujaVida: data['brujaVida'],
      brujaMuerte: data['brujaMuerte'],
      cazadorDisparo: data['cazadorDisparo'],
      cupidoEnamorado1: data['cupidoEnamorado1'],
      cupidoEnamorado2: data['cupidoEnamorado2'],
      videnteObjetivo: data['videnteObjetivo'],
      videnteResultado: data['videnteResultado'],
      muertosNoche: List<String>.from(data['muertosNoche'] ?? []),
    );
  }
}
