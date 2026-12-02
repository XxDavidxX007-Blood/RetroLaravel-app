import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/config.dart';
import '../screens/auth/server_config_screen.dart';

/// Botón visible para la barra superior que muestra el estado del servidor y abre su configuración.
class ServerConfigButton extends StatelessWidget {
  const ServerConfigButton({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.read<ApiClient>();
    final config = context.read<AppConfig>();

    return AnimatedBuilder(
      animation: Listenable.merge([api.enLinea, config.baseUrlNotifier]),
      builder: (context, _) {
        final ok = api.enLinea.value;
        return IconButton(
          tooltip: 'Servidor (${config.servidorLegible})',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ServerConfigScreen()),
          ),
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.settings_ethernet),
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: ok ? Colors.green : Colors.redAccent,
                    shape: BoxShape.circle,
                    border: Border.all(color: Theme.of(context).colorScheme.surface, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Indicador de conexión para el login: busca el servidor y muestra si está disponible.
class EstadoConexion extends StatefulWidget {
  const EstadoConexion({super.key});

  @override
  State<EstadoConexion> createState() => _EstadoConexionState();
}

class _EstadoConexionState extends State<EstadoConexion> {
  late final ApiClient _api = context.read<ApiClient>();
  late final AppConfig _config = context.read<AppConfig>();
  bool _buscando = true;
  bool _ok = false;

  @override
  void initState() {
    super.initState();
    _config.baseUrlNotifier.addListener(_onConfigCambio);
    _probar();
  }

  @override
  void dispose() {
    _config.baseUrlNotifier.removeListener(_onConfigCambio);
    super.dispose();
  }

  void _onConfigCambio() {
    if (mounted && !_buscando) {
      setState(() => _ok = _api.enLinea.value);
    }
  }

  Future<void> _probar() async {
    setState(() => _buscando = true);
    final ok = await _api.descubrirServidor();
    if (mounted) {
      setState(() {
        _buscando = false;
        _ok = ok;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final servidor = _config.servidorLegible;
    final (color, icono, texto) = _buscando
        ? (Colors.amber, Icons.wifi_find, 'Buscando el servidor…')
        : _ok
            ? (Colors.green, Icons.check_circle, 'Conectado a $servidor')
            : (Colors.redAccent, Icons.wifi_off, 'Sin conexión con $servidor');

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          if (_buscando)
            SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: color))
          else
            Icon(icono, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(texto, style: TextStyle(color: color, fontWeight: FontWeight.w600))),
          if (!_buscando && !_ok) TextButton(onPressed: _probar, child: const Text('Reintentar')),
        ]),
        if (!_buscando && !_ok) ...[
          const SizedBox(height: 4),
          const Text(
            'Verifica que el celular esté en la misma red Wi-Fi que el PC y que el servidor esté encendido.',
            style: TextStyle(fontSize: 12),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.settings_ethernet, size: 18),
              label: const Text('Cambiar dirección del servidor'),
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const ServerConfigScreen()));
                _probar();
              },
            ),
          ),
        ],
      ]),
    );
  }
}

/// Franja superior que aparece si se pierde la conexión y reintenta sola cada 5 segundos.
class AvisoSinConexion extends StatefulWidget {
  const AvisoSinConexion({super.key, required this.child});
  final Widget child;

  @override
  State<AvisoSinConexion> createState() => _AvisoSinConexionState();
}

class _AvisoSinConexionState extends State<AvisoSinConexion> {
  Timer? _timer;
  late final ApiClient _api = context.read<ApiClient>();
  late final AppConfig _config = context.read<AppConfig>();

  @override
  void initState() {
    super.initState();
    _api.enLinea.addListener(_cambio);
    _cambio();
  }

  void _cambio() {
    if (!_api.enLinea.value) {
      _timer ??= Timer.periodic(const Duration(seconds: 5), (_) => _api.descubrirServidor());
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _api.enLinea.removeListener(_cambio);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      AnimatedBuilder(
        animation: Listenable.merge([_api.enLinea, _config.baseUrlNotifier]),
        builder: (context, _) {
          final enLinea = _api.enLinea.value;
          return AnimatedSize(
            duration: const Duration(milliseconds: 300),
            child: enLinea
                ? const SizedBox(width: double.infinity)
                : Material(
                    color: Colors.red.shade800,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: Row(children: [
                          const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Sin conexión con ${_config.servidorLegible} · reintentando…',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12.5),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _api.descubrirServidor(),
                            style: TextButton.styleFrom(foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 8)),
                            child: const Text('Reintentar'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ServerConfigScreen())),
                            style: TextButton.styleFrom(foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 8)),
                            child: const Text('Cambiar IP'),
                          ),
                        ]),
                      ),
                    ),
                  ),
          );
        },
      ),
      Expanded(child: widget.child),
    ]);
  }
}
