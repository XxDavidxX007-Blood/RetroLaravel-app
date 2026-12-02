import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show ValueNotifier;

import 'config.dart';

/// Error devuelto por la API con el formato { success:false, message, errors? }.
class ApiException implements Exception {
  ApiException(this.message, {this.status, this.errors = const {}});

  final String message;
  final int? status;
  final Map<String, List<String>> errors;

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

  Future<void>? _buscando;

  /// Prueba todas las direcciones conocidas a la vez y se queda con la primera que responde.
  /// Devuelve true si encontró un servidor.
  Future<bool> descubrirServidor() async {
    if (_buscando != null) {
      await _buscando;
      return enLinea.value;
    }
    final completer = Completer<void>();
    _buscando = completer.future;
    try {
      final encontrado = Completer<String?>();
      var pendientes = config.candidatos.length;
      for (final base in config.candidatos) {
        _http
            .get(Uri.parse('$base/health'), headers: const {'Accept': 'application/json'})
            .timeout(_timeoutPrueba)
            .then((r) {
          if (r.statusCode == 200 && r.body.contains('"success":true') && !encontrado.isCompleted) encontrado.complete(base);
        }).catchError((_) {}).whenComplete(() {
          pendientes--;
          if (pendientes == 0 && !encontrado.isCompleted) encontrado.complete(null);
        });
      }
      final base = await encontrado.future;
      if (base != null) {
        if (base != config.baseUrl) await config.saveBaseUrl(base);
        enLinea.value = true;
        return true;
      }
      enLinea.value = false;
      return false;
    } finally {
      completer.complete();
      _buscando = null;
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

  Future<ApiResult> post(String path, [Map<String, dynamic>? body]) =>
      _send(() => _http.post(uri(path), headers: _headers, body: jsonEncode(body ?? {})));

  Future<ApiResult> put(String path, [Map<String, dynamic>? body]) =>
      _send(() => _http.put(uri(path), headers: _headers, body: jsonEncode(body ?? {})));

  Future<ApiResult> patch(String path, [Map<String, dynamic>? body]) =>
      _send(() => _http.patch(uri(path), headers: _headers, body: jsonEncode(body ?? {})));

  Future<ApiResult> delete(String path) => _send(() => _http.delete(uri(path), headers: _headers));

  /// Envío multipart (fotos de perfil, imágenes de platos). Funciona en móvil y web (bytes).
  Future<ApiResult> multipart(String path, Map<String, String> fields, {String? fileField, List<int>? bytes, String? filename}) {
    return _send(() async {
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
    http.Response res;
    try {
      res = await request().timeout(_timeout);
      enLinea.value = true;
    } on TimeoutException {
      enLinea.value = false;
      throw ApiException(
        'El servidor ${config.servidorLegible} no respondió. Revisa que el celular esté en la misma red WiFi que el PC '
        'y que el servidor esté encendido.',
      );
    } catch (_) {
      enLinea.value = false;
      throw ApiException(
        'No se pudo conectar con ${config.servidorLegible}. Enciende el servidor en el PC (./iniciar.sh) '
        'o cambia la dirección en Servidor.',
      );
    }

    Map<String, dynamic> body;
    try {
      body = (jsonDecode(utf8.decode(res.bodyBytes)) as Map).cast<String, dynamic>();
    } catch (_) {
      throw ApiException('Respuesta inválida del servidor (HTTP ${res.statusCode}).', status: res.statusCode);
    }

    if (res.statusCode >= 400 || body['success'] == false) {
      final errors = <String, List<String>>{};
      final rawErrors = body['errors'];
      if (rawErrors is Map) {
        rawErrors.forEach((k, v) => errors[k.toString()] = (v as List).map((e) => e.toString()).toList());
      }
      final ex = ApiException(
        (body['message'] ?? 'Error ${res.statusCode}').toString(),
        status: res.statusCode,
        errors: errors,
      );
      if (ex.isUnauthorized && token != null) onUnauthorized?.call();
      throw ex;
    }

    return ApiResult(body);
  }
}
