import '../core/api_client.dart';
import '../models/otros.dart';
import '../models/pedido.dart';
import '../models/producto.dart';
import '../models/reserva.dart';

/// Endpoints que usa cualquier usuario autenticado (rol Cliente principalmente).
class ClienteService {
  ClienteService(this.api);
  final ApiClient api;

  // ===== Catálogo =====
  Future<List<Categoria>> categorias() async =>
      (await api.get('/categorias')).dataList.map(Categoria.fromJson).toList();

  Future<PageResult<Producto>> productos({int page = 1, String? search, int? categoriaId}) async =>
      PageResult.from(
        await api.get('/productos', query: {'page': page, 'search': search, 'categoria_id': categoriaId}),
        Producto.fromJson,
      );

  Future<List<Mesa>> mesas() async => (await api.get('/mesas')).dataList.map(Mesa.fromJson).toList();

  Future<Catalogos> catalogos() async => Catalogos.fromJson((await api.get('/catalogos')).dataMap);

  // ===== Pedidos =====
  Future<PageResult<Pedido>> misPedidos({int page = 1, String tipo = 'todos', String? estado}) async =>
      PageResult.from(await api.get('/mis-pedidos', query: {'page': page, 'tipo': tipo, 'estado': estado}), Pedido.fromJson);

  Future<Pedido> pedido(int id) async => Pedido.fromJson((await api.get('/mis-pedidos/$id')).dataMap);

  /// [datos] sigue el contrato de POST /mis-pedidos (tipo_pedido, items, dirección, etc.).
  Future<(Pedido, String)> crearPedido(Map<String, dynamic> datos) async {
    final r = await api.post('/mis-pedidos', datos);
    return (Pedido.fromJson(r.dataMap), r.message);
  }

  Future<String> cancelarPedido(int id) async => (await api.post('/mis-pedidos/$id/cancelar')).message;

  // ===== Reservas =====
  Future<PageResult<Reserva>> misReservas({int page = 1}) async =>
      PageResult.from(await api.get('/mis-reservas', query: {'page': page}), Reserva.fromJson);

  Future<String> guardarReserva({int? id, required int mesaId, required String fecha, required String hora, required int personas, String? observaciones}) async {
    final body = {
      'mesa_id': mesaId,
      'fecha_reserva': fecha,
      'hora_reserva': hora,
      'cantidad_personas': personas,
      'observaciones': observaciones,
    };
    final r = id == null ? await api.post('/mis-reservas', body) : await api.put('/mis-reservas/$id', body);
    return r.message;
  }

  Future<String> cancelarReserva(int id) async => (await api.post('/mis-reservas/$id/cancelar')).message;

  Future<String> eliminarReserva(int id) async => (await api.delete('/mis-reservas/$id')).message;

  // ===== Notificaciones =====
  Future<PageResult<Notificacion>> notificaciones({int page = 1, String? filtro}) async =>
      PageResult.from(await api.get('/notificaciones', query: {'page': page, 'filtro': filtro}), Notificacion.fromJson);

  Future<int> noLeidas() async => ((await api.get('/notificaciones/no-leidas')).dataMap['total_no_leidas'] ?? 0) as int;

  Future<void> marcarLeida(int id) => api.post('/notificaciones/$id/leer');

  Future<void> marcarTodasLeidas() => api.post('/notificaciones/leer-todas');

  Future<void> eliminarNotificacion(int id) => api.delete('/notificaciones/$id');
}
