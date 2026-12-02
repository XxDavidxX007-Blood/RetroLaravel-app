import '../core/format.dart';

class Mesa {
  Mesa({required this.id, required this.numero, required this.capacidad, this.ubicacion, this.estado});

  final int id;
  final int numero;
  final int capacidad;
  final String? ubicacion;
  final String? estado;

  String get etiqueta => 'Mesa $numero · $capacidad pers.${ubicacion != null ? ' · $ubicacion' : ''}';

  factory Mesa.fromJson(Map<String, dynamic> j) => Mesa(
        id: j['id'] as int,
        numero: toInt(j['numero_mesa']),
        capacidad: toInt(j['capacidad']),
        ubicacion: j['ubicacion'] as String?,
        estado: j['estado'] as String?,
      );
}

class Reserva {
  Reserva({
    required this.id,
    this.clienteId,
    this.clienteNombre,
    this.clienteTelefono,
    required this.mesaId,
    this.mesa,
    required this.fecha,
    required this.hora,
    required this.personas,
    this.observaciones,
    required this.estadoReservaId,
    this.estado,
  });

  final int id;
  final int? clienteId;
  final String? clienteNombre;
  final String? clienteTelefono;
  final int mesaId;
  final Mesa? mesa;
  final String fecha; // yyyy-MM-dd
  final String hora; // HH:mm
  final int personas;
  final String? observaciones;
  final int estadoReservaId;
  final String? estado;

  factory Reserva.fromJson(Map<String, dynamic> j) {
    final cliente = j['cliente'] is Map ? (j['cliente'] as Map).cast<String, dynamic>() : null;
    return Reserva(
      id: j['id'] as int,
      clienteId: j['cliente_id'] as int?,
      clienteNombre: cliente?['nombre'] as String?,
      clienteTelefono: cliente?['telefono'] as String?,
      mesaId: toInt(j['mesa_id']),
      mesa: j['mesa'] is Map ? Mesa.fromJson((j['mesa'] as Map).cast()) : null,
      fecha: (j['fecha_reserva'] ?? '').toString(),
      hora: (j['hora_reserva'] ?? '').toString(),
      personas: toInt(j['cantidad_personas']),
      observaciones: j['observaciones'] as String?,
      estadoReservaId: toInt(j['estado_reserva_id']),
      estado: j['estado'] as String?,
    );
  }
}
