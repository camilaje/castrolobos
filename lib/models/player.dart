import 'role.dart';

class Player {
  final String id;
  final String nombre;
  final Role? rol;
  final bool vivo;
  final String? enamoradoDe;
  final bool esAlguacil;
  final bool desconectado;
  final int rondasDesconectado;
  final DateTime? ultimaVez;

  const Player({
    required this.id,
    required this.nombre,
    this.rol,
    this.vivo = true,
    this.enamoradoDe,
    this.esAlguacil = false,
    this.desconectado = false,
    this.rondasDesconectado = 0,
    this.ultimaVez,
  });

  factory Player.fromFirestore(Map<String, dynamic> data, String id) {
    return Player(
      id: id,
      nombre: data['nombre'] ?? '',
      rol: data['rol'] != null ? RoleExtension.fromJson(data['rol']) : null,
      vivo: data['vivo'] ?? true,
      enamoradoDe: data['enamoradoDe'],
      esAlguacil: data['esAlguacil'] ?? false,
      desconectado: data['desconectado'] ?? false,
      rondasDesconectado: data['rondasDesconectado'] ?? 0,
      ultimaVez: data['ultimaVez'] != null
          ? (data['ultimaVez'] as dynamic).toDate()
          : null,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'nombre': nombre,
        'vivo': vivo,
        'enamoradoDe': enamoradoDe,
        'esAlguacil': esAlguacil,
        'desconectado': desconectado,
        'rondasDesconectado': rondasDesconectado,
        'ultimaVez': ultimaVez,
      };

  Player copyWith({
    String? nombre,
    Role? rol,
    bool? vivo,
    String? enamoradoDe,
    bool clearEnamorado = false,
    bool? esAlguacil,
    bool? desconectado,
    int? rondasDesconectado,
    DateTime? ultimaVez,
  }) {
    return Player(
      id: id,
      nombre: nombre ?? this.nombre,
      rol: rol ?? this.rol,
      vivo: vivo ?? this.vivo,
      enamoradoDe: clearEnamorado ? null : (enamoradoDe ?? this.enamoradoDe),
      esAlguacil: esAlguacil ?? this.esAlguacil,
      desconectado: desconectado ?? this.desconectado,
      rondasDesconectado: rondasDesconectado ?? this.rondasDesconectado,
      ultimaVez: ultimaVez ?? this.ultimaVez,
    );
  }
}
