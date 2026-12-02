import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/auth_provider.dart';
import '../../widgets/ui.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _apellidos = TextEditingController();
  final _email = TextEditingController();
  final _telefono = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _cargando = false;

  Future<void> _registrar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      await context.read<AuthProvider>().register(
            name: _nombre.text.trim(),
            apellidos: _apellidos.text.trim(),
            email: _email.text.trim(),
            telefono: _telefono.text.trim().isEmpty ? null : _telefono.text.trim(),
            password: _password.text,
          );
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) mostrarMensaje(context, mensajeDeError(e), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    String? requerido(String? v) => v == null || v.trim().isEmpty ? 'Campo obligatorio' : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          TextFormField(controller: _nombre, decoration: const InputDecoration(labelText: 'Nombre'), validator: requerido),
          const SizedBox(height: 12),
          TextFormField(controller: _apellidos, decoration: const InputDecoration(labelText: 'Apellidos'), validator: requerido),
          const SizedBox(height: 12),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Correo electrónico'),
            validator: (v) => v == null || !v.contains('@') ? 'Correo inválido' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(controller: _telefono, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono (opcional)')),
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Contraseña'),
            validator: (v) => v == null || v.length < 6 ? 'Mínimo 6 caracteres' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _confirm,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Confirmar contraseña'),
            validator: (v) => v != _password.text ? 'Las contraseñas no coinciden' : null,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _cargando ? null : _registrar,
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
            child: _cargando ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Registrarme'),
          ),
        ]),
      ),
    );
  }
}
