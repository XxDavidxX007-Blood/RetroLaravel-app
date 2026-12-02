import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/otros.dart';
import '../../models/user.dart';
import '../../services/admin_service.dart';
import '../../services/cliente_service.dart';
import '../../state/auth_provider.dart';
import '../../widgets/estado_conexion.dart';
import '../../widgets/paginated_list.dart';
import '../../widgets/ui.dart';
import 'admin_home_screen.dart';

class UsuariosScreen extends StatefulWidget {
  const UsuariosScreen({super.key});

  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen> {
  final _lista = PaginatedListController();
  List<Opcion> _roles = [];
  int? _roleId;
  String _search = '';

  @override
  void initState() {
    super.initState();
    context.read<ClienteService>().catalogos().then((c) {
      if (mounted) setState(() => _roles = c.roles);
    }).catchError((_) {});
  }

  Future<void> _formulario([User? u]) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => UsuarioForm(usuario: u, roles: _roles)));
    if (ok == true) _lista.reload();
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<AdminService>();
    final yo = context.read<AuthProvider>().user!;

    return Scaffold(
      appBar: AppBar(
        leading: const MenuButton(),
        title: const Text('Usuarios'),
        actions: const [ServerConfigButton()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(104),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: TextField(
                decoration: const InputDecoration(hintText: 'Buscar nombre, correo o teléfono', prefixIcon: Icon(Icons.search), isDense: true),
                onSubmitted: (v) {
                  _search = v.trim();
                  _lista.reload();
                },
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
                for (final r in [Opcion(0, 'Todos'), ..._roles])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(r.nombre),
                      selected: (_roleId ?? 0) == r.id,
                      onSelected: (_) {
                        setState(() => _roleId = r.id == 0 ? null : r.id);
                        _lista.reload();
                      },
                    ),
                  ),
              ]),
            ),
          ]),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(onPressed: _formulario, icon: const Icon(Icons.person_add), label: const Text('Usuario')),
      body: PaginatedList<User>(
        controller: _lista,
        syncOn: const {},
        emptyIcon: Icons.people_outline,
        emptyText: 'No hay usuarios con este filtro.',
        fetch: (page) => service.usuarios(page: page, search: _search, roleId: _roleId),
        itemBuilder: (ctx, u) => Card(
          child: ListTile(
            leading: CircleAvatar(child: Text(u.name.isNotEmpty ? u.name[0].toUpperCase() : '?')),
            title: Text(u.nombreCompleto),
            subtitle: Text('${u.email}\n${u.rol ?? ''}${u.telefono != null ? ' · ${u.telefono}' : ''}'),
            isThreeLine: true,
            onTap: () => _formulario(u),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              EstadoChip(u.estado),
              if (u.id != yo.id)
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'estado') {
                      if (await ejecutar(context, () => service.toggleEstadoUsuario(u.id))) _lista.reload();
                    } else if (await confirmar(context, 'Eliminar usuario', '¿Eliminar a ${u.nombreCompleto}? Esta acción no se puede deshacer.', accion: 'Eliminar', peligro: true) && context.mounted) {
                      if (await ejecutar(context, () => service.eliminarUsuario(u.id))) _lista.reload();
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'estado', child: Text(u.activo ? 'Desactivar' : 'Activar')),
                    const PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
                  ],
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

class UsuarioForm extends StatefulWidget {
  const UsuarioForm({super.key, this.usuario, required this.roles});
  final User? usuario;
  final List<Opcion> roles;

  @override
  State<UsuarioForm> createState() => _UsuarioFormState();
}

class _UsuarioFormState extends State<UsuarioForm> {
  final _form = GlobalKey<FormState>();
  late final u = widget.usuario;
  late final _nombre = TextEditingController(text: u?.name ?? '');
  late final _apellidos = TextEditingController(text: u?.apellidos ?? '');
  late final _email = TextEditingController(text: u?.email ?? '');
  late final _telefono = TextEditingController(text: u?.telefono ?? '');
  final _password = TextEditingController();
  late int? _roleId = u?.roleId;
  late String _estado = u?.estado ?? 'Activo';
  bool _guardando = false;

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    final ok = await ejecutar(
      context,
      () => context.read<AdminService>().guardarUsuario(u?.id, {
        'name': _nombre.text.trim(),
        'apellidos': _apellidos.text.trim(),
        'email': _email.text.trim(),
        'telefono': _telefono.text.trim(),
        'role_id': _roleId,
        'estado': _estado,
        if (_password.text.isNotEmpty) 'password': _password.text,
      }),
    );
    if (mounted) setState(() => _guardando = false);
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(u == null ? 'Nuevo usuario' : 'Editar usuario')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(controller: _nombre, decoration: const InputDecoration(labelText: 'Nombre'), validator: (v) => v == null || v.trim().isEmpty ? 'Obligatorio' : null),
          const SizedBox(height: 12),
          TextFormField(controller: _apellidos, decoration: const InputDecoration(labelText: 'Apellidos')),
          const SizedBox(height: 12),
          TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Correo'), validator: (v) => v == null || !v.contains('@') ? 'Correo inválido' : null),
          const SizedBox(height: 12),
          TextFormField(controller: _telefono, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono')),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: widget.roles.any((r) => r.id == _roleId) ? _roleId : null,
            decoration: const InputDecoration(labelText: 'Rol'),
            items: widget.roles.map((r) => DropdownMenuItem(value: r.id, child: Text(r.nombre))).toList(),
            onChanged: (v) => setState(() => _roleId = v),
            validator: (v) => v == null ? 'Selecciona un rol' : null,
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'Activo', label: Text('Activo')), ButtonSegment(value: 'Inactivo', label: Text('Inactivo'))],
            selected: {_estado},
            onSelectionChanged: (s) => setState(() => _estado = s.first),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            obscureText: true,
            decoration: InputDecoration(labelText: u == null ? 'Contraseña' : 'Nueva contraseña (opcional)'),
            validator: (v) {
              if (u == null && (v == null || v.length < 6)) return 'Mínimo 6 caracteres';
              if (v != null && v.isNotEmpty && v.length < 6) return 'Mínimo 6 caracteres';
              return null;
            },
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: _guardando ? null : _guardar, child: const Text('Guardar')),
        ]),
      ),
    );
  }
}
