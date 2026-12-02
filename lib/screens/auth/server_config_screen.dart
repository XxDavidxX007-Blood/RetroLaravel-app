import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../widgets/ui.dart';

/// Permite cambiar la URL de la API y la clave de Reverb sin recompilar.
class ServerConfigScreen extends StatefulWidget {
  const ServerConfigScreen({super.key});

  @override
  State<ServerConfigScreen> createState() => _ServerConfigScreenState();
}

class _ServerConfigScreenState extends State<ServerConfigScreen> {
  late final AppConfig config = context.read<AppConfig>();
  late final _url = TextEditingController(text: config.baseUrl);
  late final _key = TextEditingController(text: config.reverbKey);
  late final _port = TextEditingController(text: '${config.reverbPort}');
  bool _probando = false;

  Future<void> _guardar() async {
    await config.save(baseUrl: _url.text, reverbKey: _key.text, reverbPort: int.tryParse(_port.text) ?? 8080);
    _url.text = config.baseUrl;
    if (mounted) mostrarMensaje(context, 'Configuración guardada. Si tenías sesión, vuelve a ingresar para aplicar el tiempo real.');
  }

  Future<void> _probar() async {
    final api = context.read<ApiClient>();
    await _guardar();
    setState(() => _probando = true);
    try {
      await api.get('/health');
      if (mounted) mostrarMensaje(context, 'Conexión exitosa con ${config.baseUrl}');
    } catch (e) {
      if (mounted) mostrarMensaje(context, mensajeDeError(e), error: true);
    } finally {
      if (mounted) setState(() => _probando = false);
    }
  }

  Future<void> _buscar() async {
    setState(() => _probando = true);
    final api = context.read<ApiClient>();
    final ok = await api.descubrirServidor();
    if (!mounted) return;
    setState(() {
      _probando = false;
      _url.text = config.baseUrl;
    });
    mostrarMensaje(
      context,
      ok ? 'Servidor encontrado en ${config.servidorLegible}' : 'No se encontró el servidor. Revisa que esté encendido y en la misma red.',
      error: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Servidor')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        const Text('URL base de la API Laravel. En el emulador de Android usa 10.0.2.2; en un celular físico usa la IP de tu PC en la red WiFi.'),
        const SizedBox(height: 16),
        TextField(controller: _url, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'URL de la API', hintText: 'http://192.168.1.50:8000/api/v1')),
        const SizedBox(height: 24),
        Text('Tiempo real (Laravel Reverb)', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        const Text('Opcional. Si lo dejas vacío, la app se sincroniza consultando el servidor cada 15 segundos.'),
        const SizedBox(height: 12),
        TextField(controller: _key, decoration: const InputDecoration(labelText: 'REVERB_APP_KEY')),
        const SizedBox(height: 12),
        TextField(controller: _port, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'REVERB_PORT')),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _probando ? null : _buscar,
          icon: const Icon(Icons.travel_explore),
          label: const Text('Buscar el servidor automáticamente'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: _probando ? null : _probar, icon: const Icon(Icons.wifi_tethering), label: const Text('Guardar y probar esta dirección')),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: _guardar, child: const Text('Solo guardar')),
      ]),
    );
  }
}
