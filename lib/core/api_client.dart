import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show ValueNotifier, kIsWeb;
import 'package:http/http.dart' as http;

import 'config.dart';
import 'red_local.dart';

/// Error devuelto por la API con el formato { success:false, message, errors? }.
class ApiException implements Exception {
  ApiException(this.message, {this.status, this.errors = const {}, this.servidor});

  final String message;
  final int? status;
  final Map<String, List<String>> errors;
  final String? servidor;

  /// true cuando no hubo respuesta (sin red, servidor apagado, firewall o tiempo agotado).
  bool get sinConexion => status == null;

  bool get isUnauthorized => status == 401;
  bool get isValidation => status == 422;

  /// Mensaje listo para mostrar: el primer error de validación o el mensaje general.
  String get displayMessage {
    if (errors.isNotEmpty) {
      final first = errors.values.firstWhere((e) => e.isNotEmpty, orElse: () => const []);
      if (first.isNotEmpty) return first.first;
    }
    return message;
  }

  @override
  String toString() => displayMessage;
}

/// Respuesta exitosa: { success:true, data, message, meta? } + campos extra (resumen, total_no_leidas…).
class ApiResult {
  ApiResult(this.raw);

  final Map<String, dynamic> raw;

  dynamic get data => raw['data'];
  String get message => (raw['message'] ?? '').toString();
  Map<String, dynamic>? get meta => raw['meta'] as Map<String, dynamic>?;

  Map<String, dynamic> get dataMap => (data as Map).cast<String, dynamic>();
  List<Map<String, dynamic>> get dataList =>
      (data as List? ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList();
}

/// Página de resultados paginados de la API.
class PageResult<T> {
  PageResult({required this.items, required this.currentPage, required this.lastPage, required this.total, this.extra = const {}});

  final List<T> items;
  final int currentPage;
  final int lastPage;
  final int total;
  final Map<String, dynamic> extra;

  bool get hasMore => currentPage < lastPage;

  factory PageResult.from(ApiResult r, T Function(Map<String, dynamic>) parse) {
    final meta = r.meta ?? const {};
    return PageResult(
      items: r.dataList.map(parse).toList(),
      currentPage: (meta['current_page'] ?? 1) as int,
      lastPage: (meta['last_page'] ?? 1) as int,
      total: (meta['total'] ?? r.dataList.length) as int,
      extra: r.raw,
    );
  }
}

/// Cliente HTTP único de la app. Agrega el token Bearer y traduce errores.
class ApiClient {
  ApiClient(this.config, {http.Client? client}) : _http = client ?? http.Client();

  final AppConfig config;
  final http.Client _http;
  String? token;

  /// Estado de la conexión con el servidor, para mostrar avisos en la interfaz.
  final ValueNotifier<bool> enLinea = ValueNotifier(true);

  /// Se llama cuando la API responde 401 con una sesión iniciada (token vencido o revocado).
  void Function()? onUnauthorized;

  static const _timeout = Duration(seconds: 15);
  static const _timeoutPrueba = Duration(seconds: 3);
  static const _timeoutEscaneo = Duration(milliseconds: 700);

  Future<bool>? _buscando;

  /// Deduplica búsquedas simultáneas: primero prueba las URLs conocidas y,
  /// si ninguna responde, escanea la subred Wi-Fi local.
  Future<bool> descubrirServidor({bool escanearSubred = true}) {
    final enCurso = _buscando;
    if (enCurso != null) return enCurso;

    final future = _ejecutarDescubrimiento(escanearSubred: escanearSubred);
    _buscando = future;
    future.whenComplete(() {
      if (identical(_buscando, future)) _buscando = null;
    });
    return future;
  }

  Future<bool> _ejecutarDescubrimiento({required bool escanearSubred}) async {
    final conocidos = config.candidatos;
    final hallado = await _probarListaEnParalelo(conocidos, _timeoutPrueba);
    if (hallado != null) {
      if (hallado != config.baseUrl) await config.saveBaseUrl(hallado);
      enLinea.value = true;
      return true;
    }

    if (escanearSubred && !kIsWeb) {
      final halladoSubred = await _escanearSubredLocal(conocidos.toSet());
      if (halladoSubred != null) {
        if (halladoSubred != config.baseUrl) await config.saveBaseUrl(halladoSubred);
        enLinea.value = true;
        return true;
      }
    }

    enLinea.value = false;
    return false;
  }

  Future<String?> _probarListaEnParalelo(List<String> urls, Duration timeout) async {
    if (urls.isEmpty) return null;
    final encontrado = Completer<String?>();
    var pendientes = urls.length;
    for (final base in urls) {
      _esServidorValido(base, timeout).then((ok) {
        if (ok && !encontrado.isCompleted) encontrado.complete(base);
      }).whenComplete(() {
        pendientes--;
        if (pendientes == 0 && !encontrado.isCompleted) encontrado.complete(null);
      });
    }
    return encontrado.future;
  }

  Future<String?> _escanearSubredLocal(Set<String> yaProbadas) async {
    final ips = await ipsSubredLocal();
    if (ips.isEmpty) return null;

    final actual = Uri.tryParse(config.baseUrl);
    final puertos = <int>{
      if (actual != null && actual.hasPort) actual.port,
      8001,
      8000,
    }.toList();

    final objetivos = <String>[];
    for (final port in puertos) {
      for (final ip in ips) {
        final base = 'http://$ip:$port/api/v1';
        if (!yaProbadas.contains(base)) objetivos.add(base);
      }
    }

    const tamanoLote = 64;
    for (var i = 0; i < objetivos.length; i += tamanoLote) {
      final fin = (i + tamanoLote) > objetivos.length ? objetivos.length : i + tamanoLote;
      final lote = objetivos.sublist(i, fin);
      final encontrado = await _probarListaEnParalelo(lote, _timeoutEscaneo);
      if (encontrado != null) return encontrado;
    }
    return null;
  }

  Future<bool> _esServidorValido(String base, Duration timeout) async {
    try {
      final r = await _http
          .get(Uri.parse('$base/health'), headers: const {'Accept': 'application/json'})
          .timeout(timeout);
      return r.statusCode == 200 && (r.body.contains('"success":true') || r.body.contains('"success": true'));
    } catch (_) {
      return false;
    }
  }

  Uri uri(String path, [Map<String, dynamic>? query]) {
    final q = <String, String>{};
    query?.forEach((k, v) {
      if (v != null && v.toString().isNotEmpty) q[k] = v.toString();
    });
    final base = config.baseUrl;
    return Uri.parse('$base${path.startsWith('/') ? path : '/$path'}').replace(queryParameters: q.isEmpty ? null : q);
  }

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  /// Las consultas se reintentan una vez si se cayó la conexión (buscando de nuevo el servidor).
  Future<ApiResult> get(String path, {Map<String, dynamic>? query}) async {
    try {
      return await _send(() => _http.get(uri(path, query), headers: _headers));
    } on ApiException catch (e) {
      if (!e.sinConexion || !await descubrirServidor()) rethrow;
      return _send(() => _http.get(uri(path, query), headers: _headers));
    }
  }

  Future<ApiResult> _enviarConRedescubrimiento(Future<http.Response> Function() request) async {
    try {
      return await _send(request);
    } on ApiException catch (e) {
      if (!e.sinConexion) rethrow;
      final anterior = config.baseUrl;
      if (!await descubrirServidor() || config.baseUrl == anterior) rethrow;
      return _send(request);
    }
  }

  Future<ApiResult> post(String path, [Map<String, dynamic>? body]) =>
      _enviarConRedescubrimiento(() => _http.post(uri(path), headers: _headers, body: jsonEncode(body ?? {})));

  Future<ApiResult> put(String path, [Map<String, dynamic>? body]) =>
      _enviarConRedescubrimiento(() => _http.put(uri(path), headers: _headers, body: jsonEncode(body ?? {})));

  Future<ApiResult> patch(String path, [Map<String, dynamic>? body]) =>
      _enviarConRedescubrimiento(() => _http.patch(uri(path), headers: _headers, body: jsonEncode(body ?? {})));

  Future<ApiResult> delete(String path) =>
      _enviarConRedescubrimiento(() => _http.delete(uri(path), headers: _headers));

  /// Envío multipart (fotos de perfil, imágenes de platos). Funciona en móvil y web (bytes).
  Future<ApiResult> multipart(String path, Map<String, String> fields, {String? fileField, List<int>? bytes, String? filename}) {
    return _enviarConRedescubrimiento(() async {
      final req = http.MultipartRequest('POST', uri(path))
        ..headers.addAll({'Accept': 'application/json', if (token != null) 'Authorization': 'Bearer $token'})
        ..fields.addAll(fields);
      if (fileField != null && bytes != null) {
        req.files.add(http.MultipartFile.fromBytes(fileField, bytes, filename: filename ?? 'foto.jpg'));
      }
      return http.Response.fromStream(await _http.send(req));
    });
  }

  Future<ApiResult> _send(Future<http.Response> Function() request) async {
    final destino = config.servidorLegible;
    http.Response res;
    try {
      res = await request().timeout(_timeout);
      enLinea.value = true;
    } on TimeoutException {
      enLinea.value = false;
      throw ApiException(
        'El servidor $destino tardó demasiado en responder. Revisa que el celular esté en la misma red Wi-Fi '
        'y que el servidor esté encendido.',
        servidor: destino,
      );
    } catch (e) {
      enLinea.value = false;
      final detalle = describirErrorRed(e);
      final motivo = detalle != null ? ' ($detalle)' : '';
      throw ApiException(
        'No se pudo conectar con $destino$motivo. Enciende el servidor en el PC o cambia la dirección en Servidor.',
        servidor: destino,
      );
    }

    Map<String, dynamic> body;
    try {
      body = (jsonDecode(utf8.decode(res.bodyBytes)) as Map).cast<String, dynamic>();
    } catch (_) {
      throw ApiException(
        'Respuesta inválida de $destino (HTTP ${res.statusCode}).',
        status: res.statusCode,
        servidor: destino,
      );
    }

    if (res.statusCode >= 400 || body['success'] == false) {
      final errors = <String, List<String>>{};
      final rawErrors = body['errors'];
      if (rawErrors is Map) {
        rawErrors.forEach((k, v) => errors[k.toString()] = (v as List).map((e) => e.toString()).toList());
      }
      final rawMsg = (body['message'] ?? '').toString().trim();
      final ex = ApiException(
        rawMsg.isNotEmpty ? rawMsg : 'Error del servidor $destino (HTTP ${res.statusCode}).',
        status: res.statusCode,
        errors: errors,
        servidor: destino,
      );
      if (ex.isUnauthorized && token != null) onUnauthorized?.call();
      throw ex;
    }

    return ApiResult(body);
  }
}
