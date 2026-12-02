import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';

/// Error devuelto por la API con el formato { success:false, message, errors? }.
class ApiException implements Exception {
  ApiException(this.message, {this.status, this.errors = const {}});

  final String message;
  final int? status;
  final Map<String, List<String>> errors;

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

  /// Se llama cuando la API responde 401 con una sesión iniciada (token vencido o revocado).
  void Function()? onUnauthorized;

  static const _timeout = Duration(seconds: 20);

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

  Future<ApiResult> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _http.get(uri(path, query), headers: _headers));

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
    } on TimeoutException {
      throw ApiException('El servidor tardó demasiado en responder. Revisa tu conexión.');
    } on http.ClientException {
      throw ApiException('No se pudo conectar con el servidor (${config.baseUrl}). Verifica la URL en Ajustes de servidor.');
    } catch (_) {
      throw ApiException('No se pudo conectar con el servidor (${config.baseUrl}).');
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
