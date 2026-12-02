import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:retro_restaurante/core/api_client.dart';
import 'package:retro_restaurante/core/config.dart';
import 'package:retro_restaurante/models/pedido.dart';

void main() {
  final config = AppConfig.instance..baseUrl = 'http://api.test/api/v1';

  http.Response json(Object body, int status) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

  test('envía el token Bearer y lee {success,data,message,meta}', () async {
    late http.Request enviada;
    final api = ApiClient(config, client: MockClient((req) async {
      enviada = req;
      return json({
        'success': true,
        'data': [
          {'id': 1, 'codigo': '#ORD-00001', 'tipo_pedido_id': 1, 'estado_pedido_id': 1, 'estado': 'Pendiente', 'total': 50000, 'detalles': []}
        ],
        'message': 'OK',
        'meta': {'current_page': 1, 'last_page': 2, 'per_page': 15, 'total': 16},
      }, 200);
    }))
      ..token = 'abc123';

    final page = PageResult.from(await api.get('/mis-pedidos', query: {'tipo': 'local', 'estado': null}), Pedido.fromJson);

    expect(enviada.headers['Authorization'], 'Bearer abc123');
    expect(enviada.url.toString(), 'http://api.test/api/v1/mis-pedidos?tipo=local');
    expect(page.items.single.codigo, '#ORD-00001');
    expect(page.items.single.pendiente, isTrue);
    expect(page.hasMore, isTrue);
  });

  test('convierte errores 422 en ApiException con el primer error de validación', () async {
    final api = ApiClient(config, client: MockClient((_) async => json({
          'success': false,
          'data': null,
          'message': 'Los datos enviados no son válidos.',
          'errors': {
            'direccion': ['La dirección es obligatoria para pedidos a domicilio.']
          },
        }, 422)));

    expect(
      () => api.post('/mis-pedidos', {}),
      throwsA(isA<ApiException>()
          .having((e) => e.isValidation, 'isValidation', true)
          .having((e) => e.displayMessage, 'displayMessage', 'La dirección es obligatoria para pedidos a domicilio.')),
    );
  });

  test('un 401 con sesión iniciada dispara onUnauthorized', () async {
    var llamado = false;
    final api = ApiClient(config, client: MockClient((_) async => json({'success': false, 'data': null, 'message': 'No autenticado.'}, 401)))
      ..token = 'vencido'
      ..onUnauthorized = () => llamado = true;

    await expectLater(api.get('/auth/me'), throwsA(isA<ApiException>()));
    expect(llamado, isTrue);
  });

  test('normaliza la URL del servidor', () {
    expect(AppConfig.normalizar('192.168.1.50:8000/'), 'http://192.168.1.50:8000/api/v1');
    expect(AppConfig.normalizar('https://mi-api.com/api/v1/'), 'https://mi-api.com/api/v1');
  });
}
