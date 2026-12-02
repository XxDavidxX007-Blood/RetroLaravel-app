import '../core/format.dart';

class DetallePedido {
  DetallePedido({required this.productoId, this.producto, this.imagenUrl, required this.cantidad, required this.precioUnitario, required this.subtotal});

  final int productoId;
  final String? producto;
  final String? imagenUrl;
  final int cantidad;
  final double precioUnitario;
  final double subtotal;

  factory DetallePedido.fromJson(Map<String, dynamic> j) => DetallePedido(
        productoId: toInt(j['producto_id']),
        producto: j['producto'] as String?,
        imagenUrl: j['producto_imagen_url'] as String?,
        cantidad: toInt(j['cantidad']),
        precioUnitario: toDouble(j['precio_unitario']),
        subtotal: toDouble(j['subtotal']),
      );
}

class Pedido {
  Pedido({
    required this.id,
    required this.codigo,
    required this.tipoPedidoId,
    this.tipo,
    required this.estadoPedidoId,
    this.estado,
    required this.total,
    this.observaciones,
    this.direccion,
    this.clienteNombre,
    this.clienteTelefono,
    this.detalles = const [],
    this.createdAt,
  });

  final int id;
  final String codigo;
  final int tipoPedidoId;
  final String? tipo;
  final int estadoPedidoId;
  final String? estado;
  final double total;
  final String? observaciones;
  final String? direccion;
  final String? clienteNombre;
  final String? clienteTelefono;
  final List<DetallePedido> detalles;
  final DateTime? createdAt;

  bool get pendiente => (estado ?? '').toLowerCase().contains('pendiente');
  bool get cancelado => (estado ?? '').toLowerCase().contains('cancelado');

  factory Pedido.fromJson(Map<String, dynamic> j) {
    final cliente = j['cliente'] is Map ? (j['cliente'] as Map).cast<String, dynamic>() : null;
    return Pedido(
      id: j['id'] as int,
      codigo: (j['codigo'] ?? '#${j['id']}').toString(),
      tipoPedidoId: toInt(j['tipo_pedido_id']),
      tipo: j['tipo'] as String?,
      estadoPedidoId: toInt(j['estado_pedido_id']),
      estado: j['estado'] as String?,
      total: toDouble(j['total']),
      observaciones: j['observaciones'] as String?,
      direccion: j['direccion'] as String?,
      clienteNombre: cliente?['nombre'] as String?,
      clienteTelefono: cliente?['telefono'] as String?,
      detalles: (j['detalles'] as List? ?? const [])
          .map((e) => DetallePedido.fromJson((e as Map).cast()))
          .toList(),
      createdAt: parseFecha(j['created_at']),
    );
  }
}
