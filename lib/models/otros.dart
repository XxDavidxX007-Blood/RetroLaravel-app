import '../core/format.dart';

class Notificacion {
  Notificacion({required this.id, required this.tipo, required this.titulo, required this.mensaje, this.referenciaId, required this.leida, this.createdAt});

  final int id;
  final String tipo;
  final String titulo;
  final String mensaje;
  final int? referenciaId;
  final bool leida;
  final DateTime? createdAt;

  factory Notificacion.fromJson(Map<String, dynamic> j) => Notificacion(
        id: j['id'] as int,
        tipo: (j['tipo'] ?? 'general').toString(),
        titulo: (j['titulo'] ?? '').toString(),
        mensaje: (j['mensaje'] ?? '').toString(),
        referenciaId: j['referencia_id'] as int?,
        leida: j['leida'] == true,
        createdAt: parseFecha(j['created_at']),
      );
}

class Reporte {
  Reporte({required this.id, required this.generadoPor, required this.filtro, required this.formato, required this.totalProductos, required this.valorTotal, this.items = const [], this.createdAt});

  final int id;
  final String generadoPor;
  final String filtro;
  final String formato;
  final int totalProductos;
  final double valorTotal;
  final List<Map<String, dynamic>> items;
  final DateTime? createdAt;

  factory Reporte.fromJson(Map<String, dynamic> j) => Reporte(
        id: j['id'] as int,
        generadoPor: (j['generado_por'] ?? '').toString(),
        filtro: (j['filtro_usado'] ?? '').toString(),
        formato: (j['formato'] ?? '').toString(),
        totalProductos: toInt(j['total_productos']),
        valorTotal: toDouble(j['valor_total']),
        items: (j['items'] as List? ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList(),
        createdAt: parseFecha(j['created_at']),
      );
}

/// Un par id/nombre de los catálogos (estados, tipos, roles).
class Opcion {
  Opcion(this.id, this.nombre);
  final int id;
  final String nombre;
}

class Catalogos {
  Catalogos({required this.estadosPedido, required this.estadosReserva, required this.tiposPedido, required this.roles});

  final List<Opcion> estadosPedido;
  final List<Opcion> estadosReserva;
  final List<Opcion> tiposPedido;
  final List<Opcion> roles;

  static List<Opcion> _lista(dynamic l, String campo) =>
      (l as List? ?? const []).map((e) => Opcion(toInt(e['id']), (e[campo] ?? '').toString())).toList();

  factory Catalogos.fromJson(Map<String, dynamic> j) => Catalogos(
        estadosPedido: _lista(j['estados_pedido'], 'nombre_estado'),
        estadosReserva: _lista(j['estados_reserva'], 'nombre_estado'),
        tiposPedido: _lista(j['tipos_pedido'], 'nombre'),
        roles: _lista(j['roles'], 'nombre'),
      );
}
