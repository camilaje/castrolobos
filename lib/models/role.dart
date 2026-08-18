enum Role {
  aldeano,
  hombresLobo,
  vidente,
  bruja,
  cazador,
  cupido,
}

extension RoleExtension on Role {
  String get nombre {
    switch (this) {
      case Role.aldeano:
        return 'Aldeano';
      case Role.hombresLobo:
        return 'Hombre Lobo';
      case Role.vidente:
        return 'Vidente';
      case Role.bruja:
        return 'Bruja';
      case Role.cazador:
        return 'Cazador';
      case Role.cupido:
        return 'Cupido';
    }
  }

  String get descripcion {
    switch (this) {
      case Role.aldeano:
        return 'No tienes poderes especiales. Usa tu astucia para descubrir a los lobos.';
      case Role.hombresLobo:
        return 'Cada noche eliges a una víctima junto a tus compañeros lobos.';
      case Role.vidente:
        return 'Cada noche descubres en secreto si un jugador es hombre lobo o no.';
      case Role.bruja:
        return 'Tienes una poción de vida y una de muerte, cada una de un solo uso.';
      case Role.cazador:
        return 'Al morir, disparas de inmediato a otro jugador de tu elección.';
      case Role.cupido:
        return 'La primera noche, eliges a dos jugadores que quedan enamorados.';
    }
  }

  bool get esLobo => this == Role.hombresLobo;

  String toJson() => name;

  static Role fromJson(String value) =>
      Role.values.firstWhere((r) => r.name == value);
}
