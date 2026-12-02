import '../core/api_client.dart';
import '../models/otros.dart';
import '../models/pedido.dart';
import '../models/producto.dart';
import '../models/reserva.dart';
import '../models/user.dart';

/// Endpoints del panel del personal: /api/v1/admin/*
class AdminService {
  AdminService(this.api);
  final ApiClient api;

  // ===== Pedidos y domicilios =====
  /// [modulo] = 'pedidos' (mesa / para llevar) o 'domicilios'.
  Future<PageResult<Pedido>> pedidos(String modulo, {int page = 1, String? estado, String? search, String? fecha}) async =>
      PageResult.from(
        await api.get('/admin/$modulo', query: {'page': page, 'estado': estado, 'search': search, 'fecha': fecha}),
        Pedido.fromJson,
      );

  Future<Pedido> pedido(String modulo, int id) async => Pedido.fromJson((await api.get('/admin/$modulo/$id')).dataMap);

  Future<String> cambiarEstadoPedido(String modulo, int id, int estadoId) async =>
      (await api.patch('/admin/$modulo/$id/estado', {'estado_pedido_id': estadoId})).message;

  Future<String> cancelarPedido(String modulo, int id) async => (await api.delete('/admin/$modulo/$id')).message;

  Future<String> crearDomicilio(Map<String, dynamic> datos) async => (await api.post('/admin/domicilios', datos)).message;

  // ===== Reservas =====
  Future<PageResult<Reserva>> reservas({int page = 1, String tab = 'todas', String? search}) async =>
      PageResult.from(await api.get('/admin/reservas', query: {'page': page, 'tab': tab, 'search': search}), Reserva.fromJson);

  Future<String> guardarReserva(int? id, Map<String, dynamic> datos) async {
    final r = id == null ? await api.post('/admin/reservas', datos) : await api.put('/admin/reservas/$id', datos);
    return r.message;
  }

  Future<String> eliminarReserva(int id) async => (await api.delete('/admin/reservas/$id')).message;

  // ===== Inventario =====
  Future<PageResult<Producto>> inventario({int page = 1, String? search, String? filtroStock}) async =>
      PageResult.from(
        await api.get('/admin/inventario', query: {'page': page, 'search': search, 'filtro_stock': filtroStock}),
        Producto.fromJson,
      );

  Future<String> movimientoStock(int productoId, String tipo, int cantidad, String? motivo) async =>
      (await api.post('/admin/inventario/$productoId/movimientos', {'tipo': tipo, 'cantidad': cantidad, 'motivo': motivo})).message;

  Future<List<MovimientoInventario>> historial(int productoId) async =>
      (await api.get('/admin/inventario/$productoId/historial')).dataList.map(MovimientoInventario.fromJson).toList();

  Future<String> crearProductoInventario(Map<String, dynamic> datos) async => (await api.post('/admin/inventario', datos)).message;

  Future<String> actualizarInventario(int productoId, Map<String, dynamic> datos) async =>
      (await api.put('/admin/inventario/$productoId', datos)).message;

  Future<String> eliminarProductoInventario(int productoId) async => (await api.delete('/admin/inventario/$productoId')).message;

  // ===== Menú =====
  Future<PageResult<Producto>> menu({int page = 1, String? search, String? visibilidad}) async =>
      PageResult.from(
        await api.get('/admin/menu', query: {'page': page, 'search': search, 'visibilidad': visibilidad}),
        Producto.fromJson,
      );

  /// Crea o edita un plato. [foto] son los bytes de la imagen elegida en la galería o la cámara.
  Future<String> guardarPlato(int? id, Map<String, String> campos, {List<int>? foto, String? nombreFoto}) async {
    final path = id == null ? '/admin/menu' : '/admin/menu/$id';
    return (await api.multipart(path, campos, fileField: foto != null ? 'imagen' : null, bytes: foto, filename: nombreFoto)).message;
  }

  Future<String> toggleVisibilidadPlato(int id) async => (await api.patch('/admin/menu/$id/estado')).message;

  Future<String> eliminarPlato(int id) async => (await api.delete('/admin/menu/$id')).message;

  // ===== Usuarios =====
  Future<PageResult<User>> usuarios({int page = 1, String? search, int? roleId}) async =>
      PageResult.from(await api.get('/admin/usuarios', query: {'page': page, 'search': search, 'role_id': roleId}), User.fromJson);

  Future<String> guardarUsuario(int? id, Map<String, dynamic> datos) async {
    final r = id == null ? await api.post('/admin/usuarios', datos) : await api.put('/admin/usuarios/$id', datos);
    return r.message;
  }

  Future<String> toggleEstadoUsuario(int id) async => (await api.patch('/admin/usuarios/$id/estado')).message;

  Future<String> eliminarUsuario(int id) async => (await api.delete('/admin/usuarios/$id')).message;

  // ===== Reportes =====
  Future<Map<String, dynamic>> metricas() async => (await api.get('/admin/reportes/metricas')).dataMap;

  Future<PageResult<Reporte>> reportes({int page = 1}) async =>
      PageResult.from(await api.get('/admin/reportes', query: {'page': page}), Reporte.fromJson);

  Future<Reporte> generarReporte(String filtro) async =>
      Reporte.fromJson((await api.post('/admin/reportes', {'filtro': filtro, 'formato': 'pantalla'})).dataMap);

  Future<Reporte> reporte(int id) async => Reporte.fromJson((await api.get('/admin/reportes/$id')).dataMap);

  Future<String> eliminarReporte(int id) async => (await api.delete('/admin/reportes/$id')).message;

  /// URL directa del CSV (requiere el header Authorization).
  Uri csvUri(int id) => api.uri('/admin/reportes/$id/csv');
}
