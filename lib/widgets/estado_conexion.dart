import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/config.dart';
import '../screens/auth/server_config_screen.dart';

/// Indicador de conexión para el login: busca el servidor y muestra si está disponible.
class EstadoConexion extends StatefulWidget {
  const EstadoConexion({super.key});

  @override
  State<EstadoConexion> createState() => _EstadoConexionState();
}

class _EstadoConexionState extends State<EstadoConexion> {
  bool _buscando = true;
  bool _ok = false;

  @override
  void initState() {
    super.initState();
    _probar();
  }

  Future<void> _probar() async {
    setState(() => _buscando = true);
    final ok = await context.read<ApiClient>().descubrirServidor();
    if (mounted) {
      setState(() {
        _buscando = false;
        _ok = ok;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final servidor = context.read<AppConfig>().servidorLegible;
    final (color, icono, texto) = _buscando
        ? (Colors.amber, Icons.wifi_find, 'Buscando el servidor…')
        : _ok
            ? (Colors.green, Icons.check_circle, 'Conectado a $servidor')
            : (Colors.redAccent, Icons.wifi_off, 'Sin conexión con el servidor');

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
            'Verifica que el celular esté en la misma red WiFi que el PC y que el servidor esté encendido (./iniciar.sh).',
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

  @override
  void initState() {
    super.initState();
    _api.enLinea.addListener(_cambio);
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
      ValueListenableBuilder<bool>(
        valueListenable: _api.enLinea,
        builder: (context, enLinea, _) => AnimatedSize(
          duration: const Duration(milliseconds: 300),
          child: enLinea
              ? const SizedBox(width: double.infinity)
              : Material(
                  color: Colors.red.shade800,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(children: [
                        const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text('Sin conexión con el servidor · reintentando…', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        ),
                        TextButton(
                          onPressed: () => _api.descubrirServidor(),
                          child: const Text('Reintentar', style: TextStyle(color: Colors.white)),
                        ),
                      ]),
                    ),
                  ),
                ),
        ),
      ),
      Expanded(child: widget.child),
    ]);
  }
}
