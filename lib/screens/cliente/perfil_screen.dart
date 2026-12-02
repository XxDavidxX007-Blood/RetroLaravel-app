import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../services/realtime_service.dart';
import '../../state/auth_provider.dart';
import '../../widgets/brand.dart';
import '../../widgets/estado_conexion.dart';
import '../../widgets/selector_foto.dart';
import '../../widgets/ui.dart';
import '../admin/admin_home_screen.dart';
import '../auth/server_config_screen.dart';

/// Perfil del usuario (cliente o personal).
class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  final _form = GlobalKey<FormState>();
  late final _user = context.read<AuthProvider>().user!;
  late final _nombre = TextEditingController(text: _user.name);
  late final _apellidos = TextEditingController(text: _user.apellidos ?? '');
  late final _telefono = TextEditingController(text: _user.telefono ?? '');
  final _password = TextEditingController();
  FotoElegida? _foto;
  bool _guardando = false;

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      final u = await AuthService(context.read<ApiClient>()).actualizarPerfil(
        name: _nombre.text.trim(),
        apellidos: _apellidos.text.trim(),
        telefono: _telefono.text.trim(),
        password: _password.text,
        foto: _foto?.bytes,
        nombreFoto: _foto?.nombre,
      );
      if (!mounted) return;
      context.read<AuthProvider>().actualizarUsuario(u);
      _password.clear();
      setState(() => _foto = null);
      mostrarMensaje(context, 'Perfil actualizado correctamente.');
    } catch (e) {
      if (mounted) mostrarMensaje(context, mensajeDeError(e), error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user!;
    final enVivo = context.read<RealtimeService>().conectadoEnVivo;

    return Scaffold(
      appBar: AppBar(
        leading: MenuButton.si(context),
        title: const Text('Mi perfil'),
        actions: const [ServerConfigButton()],
      ),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Center(
            child: GestureDetector(
              onTap: () async {
                final f = await elegirFoto(context);
                if (f != null) setState(() => _foto = f);
              },
              child: Stack(children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RetroColors.gradienteOro),
                  child: ClipOval(
                    child: SizedBox(
                      width: 96,
                      height: 96,
                      child: _foto != null
                          ? Image.memory(_foto!.bytes, fit: BoxFit.cover)
                          : user.fotoUrl != null
                              ? FotoProducto(url: user.fotoUrl, width: 96, height: 96, icono: Icons.person)
                              : Container(
                                  color: RetroColors.carbon,
                                  alignment: Alignment.center,
                                  child: Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : '?', style: const TextStyle(fontSize: 36, color: RetroColors.gold)),
                                ),
                    ),
                  ),
                ),
                const Positioned(right: 0, bottom: 0, child: CircleAvatar(radius: 15, backgroundColor: RetroColors.gold, child: Icon(Icons.photo_camera, size: 16, color: RetroColors.negro))),
              ]),
            ),
          ),
          if (_foto != null) const Center(child: Padding(padding: EdgeInsets.only(top: 6), child: Text('Nueva foto lista · toca "Guardar cambios"'))),
          const SizedBox(height: 8),
          Center(child: Text(user.email)),
          Center(child: Chip(label: Text(user.rol ?? 'Cliente'))),
          const SizedBox(height: 16),
          TextFormField(controller: _nombre, decoration: const InputDecoration(labelText: 'Nombre'), validator: (v) => v == null || v.trim().isEmpty ? 'Campo obligatorio' : null),
          const SizedBox(height: 12),
          TextFormField(controller: _apellidos, decoration: const InputDecoration(labelText: 'Apellidos')),
          const SizedBox(height: 12),
          TextFormField(controller: _telefono, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono')),
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Nueva contraseña (opcional)'),
            validator: (v) => v != null && v.isNotEmpty && v.length < 6 ? 'Mínimo 6 caracteres' : null,
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: _guardando ? null : _guardar, child: const Text('Guardar cambios')),
          const SizedBox(height: 24),
          ListTile(
            leading: Icon(enVivo ? Icons.bolt : Icons.sync, color: enVivo ? Colors.green : null),
            title: Text(enVivo ? 'Sincronización en tiempo real activa' : 'Sincronización periódica'),
            subtitle: Text(enVivo ? 'Conectado a Laravel Reverb' : 'Los datos se actualizan cada 15 segundos'),
          ),
          ListTile(
            leading: const Icon(Icons.settings_ethernet),
            title: const Text('Servidor'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ServerConfigScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Cerrar sesión', style: TextStyle(color: Colors.red)),
            onTap: () async {
              if (await confirmar(context, 'Cerrar sesión', '¿Quieres salir de tu cuenta?', accion: 'Salir') && context.mounted) {
                await context.read<AuthProvider>().logout();
              }
            },
          ),
        ]),
      ),
    );
  }
}
