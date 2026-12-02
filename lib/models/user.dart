class User {
  User({
    required this.id,
    required this.name,
    this.apellidos,
    required this.email,
    this.telefono,
    this.fotoUrl,
    required this.estado,
    this.roleId,
    this.rol,
    this.clienteId,
  });

  final int id;
  final String name;
  final String? apellidos;
  final String email;
  final String? telefono;
  final String? fotoUrl;
  final String estado;
  final int? roleId;
  final String? rol;
  final int? clienteId;

  String get nombreCompleto => [name, apellidos ?? ''].where((s) => s.trim().isNotEmpty).join(' ');
  bool get isAdmin => rol == 'Administrador' || roleId == 1;
  bool get isEmpleado => rol == 'Empleado' || roleId == 2;
  bool get isStaff => isAdmin || isEmpleado;
  bool get activo => estado == 'Activo';

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: j['id'] as int,
        name: (j['name'] ?? '').toString(),
        apellidos: j['apellidos'] as String?,
        email: (j['email'] ?? '').toString(),
        telefono: j['telefono'] as String?,
        fotoUrl: j['foto_url'] as String?,
        estado: (j['estado'] ?? 'Activo').toString(),
        roleId: j['role_id'] as int?,
        rol: j['rol'] as String?,
        clienteId: j['cliente_id'] as int?,
      );
}
