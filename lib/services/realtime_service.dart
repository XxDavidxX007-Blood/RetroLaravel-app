import 'dart:async';
import 'dart:convert';

import 'package:dart_pusher_channels/dart_pusher_channels.dart';

import '../core/config.dart';
import '../models/user.dart';

/// Evento de sincronización. [tipo] = pedido | reserva | producto | tick (refresco periódico).
class SyncEvent {
  SyncEvent(this.tipo, [this.data = const {}]);
  final String tipo;
  final Map<String, dynamic> data;
}

/// Sincronización en tiempo real.
///
/// - Si hay REVERB_APP_KEY configurada: WebSocket con Laravel Reverb (protocolo Pusher),
///   canales privados `private-usuarios.{id}` y `private-restaurante.staff`.
/// - Siempre: un "tick" periódico como respaldo (polling) cuando el WebSocket no está conectado.
class RealtimeService {
  RealtimeService(this.config);

  final AppConfig config;
  final _controller = StreamController<SyncEvent>.broadcast();
  Stream<SyncEvent> get events => _controller.stream;

  PusherChannelsClient? _client;
  StreamSubscription? _connSub;
  final List<StreamSubscription> _subs = [];
  Timer? _timer;
  bool _wsConectado = false;

  bool get conectadoEnVivo => _wsConectado;

  void start(User user, String token) {
    stop();
    _timer = Timer.periodic(AppConfig.pollingInterval, (_) {
      if (!_wsConectado) _controller.add(SyncEvent('tick'));
    });
    if (config.realtimeEnabled) _conectarReverb(user, token);
  }

  void _conectarReverb(User user, String token) {
    try {
      final client = PusherChannelsClient.websocket(
        options: PusherChannelsOptions.fromHost(
          scheme: config.reverbScheme,
          host: config.reverbHost,
          key: config.reverbKey,
          port: config.reverbPort,
          shouldSupplyMetadataQueries: true,
          metadata: PusherChannelsOptionsMetadata.byDefault(),
        ),
        connectionErrorHandler: (exception, trace, refresh) {
          _wsConectado = false;
          Future.delayed(const Duration(seconds: 5), refresh);
        },
      );

      PrivateChannel canal(String nombre) => client.privateChannel(
            nombre,
            authorizationDelegate: EndpointAuthorizableChannelTokenAuthorizationDelegate.forPrivateChannel(
              authorizationEndpoint: config.broadcastingAuthUri,
              headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
            ),
          );

      final canales = <PrivateChannel>[
        canal('private-usuarios.${user.id}'),
        if (user.isStaff) canal('private-restaurante.staff'),
      ];

      // Canal público del menú: fotos, precios, visibilidad y stock de los platos.
      final menu = client.publicChannel('menu');
      _subs.add(menu.bind('producto.actualizado').listen((e) => _emitir('producto', e.data)));

      for (final c in canales) {
        _subs.add(c.bind('pedido.actualizado').listen((e) => _emitir('pedido', e.data)));
        _subs.add(c.bind('reserva.actualizada').listen((e) => _emitir('reserva', e.data)));
      }

      _connSub = client.onConnectionEstablished.listen((_) {
        _wsConectado = true;
        menu.subscribeIfNotUnsubscribed();
        for (final c in canales) {
          c.subscribeIfNotUnsubscribed();
        }
      });

      client.connect();
      _client = client;
    } catch (_) {
      _wsConectado = false; // Se queda el polling.
    }
  }

  void _emitir(String tipo, dynamic raw) {
    Map<String, dynamic> data = const {};
    try {
      if (raw is String && raw.isNotEmpty) data = (jsonDecode(raw) as Map).cast();
      if (raw is Map) data = raw.cast();
    } catch (_) {}
    _controller.add(SyncEvent(tipo, data));
  }

  /// Para que una pantalla fuerce el refresco de las demás tras una acción propia.
  void notificarCambioLocal(String tipo) => _controller.add(SyncEvent(tipo));

  void stop() {
    _timer?.cancel();
    _timer = null;
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _connSub?.cancel();
    _connSub = null;
    _client?.dispose();
    _client = null;
    _wsConectado = false;
  }
}
