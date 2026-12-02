import '../core/format.dart';

class Categoria {
  Categoria({required this.id, required this.nombre, this.descripcion});

  final int id;
  final String nombre;
  final String? descripcion;

  factory Categoria.fromJson(Map<String, dynamic> j) =>
      Categoria(id: j['id'] as int, nombre: (j['nombre'] ?? '').toString(), descripcion: j['descripcion'] as String?);
}

class Inventario {
  Inventario({required this.cantidad, required this.stockMinimo, this.stockMaximo, this.unidad, required this.estadoStock});

  final int cantidad;
  final int stockMinimo;
  final int? stockMaximo;
  final String? unidad;

  /// con_stock | stock_bajo | sin_stock
  final String estadoStock;

  factory Inventario.fromJson(Map<String, dynamic> j) => Inventario(
        cantidad: toInt(j['cantidad']),
        stockMinimo: toInt(j['stock_minimo']),
        stockMaximo: j['stock_maximo'] == null ? null : toInt(j['stock_maximo']),
        unidad: j['unidad'] as String?,
        estadoStock: (j['estado_stock'] ?? 'con_stock').toString(),
      );
}

class Producto {
  Producto({
    required this.id,
    required this.nombre,
    this.descripcion,
    required this.precio,
    this.imagenUrl,
    required this.estado,
    required this.categoriaId,
    this.categoria,
    this.inventario,
  });

  final int id;
  final String nombre;
  final String? descripcion;
  final double precio;
  final String? imagenUrl;
  final bool estado;
  final int categoriaId;
  final Categoria? categoria;
  final Inventario? inventario;

  bool get agotado => inventario != null && inventario!.cantidad <= 0;

  factory Producto.fromJson(Map<String, dynamic> j) => Producto(
        id: j['id'] as int,
        nombre: (j['nombre'] ?? '').toString(),
        descripcion: j['descripcion'] as String?,
        precio: toDouble(j['precio']),
        imagenUrl: j['imagen_url'] as String?,
        estado: j['estado'] == true,
        categoriaId: toInt(j['categoria_producto_id']),
        categoria: j['categoria'] is Map ? Categoria.fromJson((j['categoria'] as Map).cast()) : null,
        inventario: j['inventario'] is Map ? Inventario.fromJson((j['inventario'] as Map).cast()) : null,
      );
}

class MovimientoInventario {
  MovimientoInventario({required this.tipo, required this.cantidad, this.motivo, this.fecha});

  final String tipo;
  final int cantidad;
  final String? motivo;
  final DateTime? fecha;

  bool get esEntrada => tipo.toLowerCase() == 'entrada';

  factory MovimientoInventario.fromJson(Map<String, dynamic> j) => MovimientoInventario(
        tipo: (j['tipo'] ?? '').toString(),
        cantidad: toInt(j['cantidad']),
        motivo: j['motivo'] as String?,
        fecha: parseFecha(j['fecha']),
      );
}
