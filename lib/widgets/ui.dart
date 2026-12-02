import 'package:material_ui/material_ui.dart';

import '../core/api_client.dart';

void mostrarMensaje(BuildContext context, String mensaje, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(mensaje),
      backgroundColor: error ? Theme.of(context).colorScheme.error : null,
      behavior: SnackBarBehavior.floating,
    ));
}

String mensajeDeError(Object e) => e is ApiException ? e.displayMessage : 'Ocurrió un error inesperado.';

/// Ejecuta una acción mostrando el mensaje de la API (éxito o error). Devuelve true si salió bien.
Future<bool> ejecutar(BuildContext context, Future<String?> Function() accion) async {
  try {
    final msg = await accion();
    if (context.mounted && msg != null && msg.isNotEmpty) mostrarMensaje(context, msg);
    return true;
  } catch (e) {
    if (context.mounted) mostrarMensaje(context, mensajeDeError(e), error: true);
    return false;
  }
}

Future<bool> confirmar(BuildContext context, String titulo, String mensaje, {String accion = 'Confirmar', bool peligro = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: Text(mensaje),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
        FilledButton(
          style: peligro ? FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(accion),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Chip de color según el estado (pedido, reserva, stock, usuario).
class EstadoChip extends StatelessWidget {
  const EstadoChip(this.estado, {super.key});
  final String? estado;

  @override
  Widget build(BuildContext context) {
    final e = (estado ?? '—').toLowerCase();
    final Color color = switch (e) {
      _ when e.contains('pendiente') => Colors.orange,
      _ when e.contains('prepara') => Colors.blue,
      _ when e.contains('listo') || e.contains('confirmada') => Colors.teal,
      _ when e.contains('entregado') || e.contains('completada') || e.contains('activo') && !e.contains('inactivo') => Colors.green,
      _ when e.contains('con_stock') => Colors.green,
      _ when e.contains('stock_bajo') => Colors.orange,
      _ when e.contains('cancel') || e.contains('sin_stock') || e.contains('inactivo') || e.contains('no asisti') => Colors.red,
      _ => Colors.grey,
    };
    final texto = switch (e) {
      'con_stock' => 'Con stock',
      'stock_bajo' => 'Stock bajo',
      'sin_stock' => 'Sin stock',
      _ => estado ?? '—',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(texto, style: TextStyle(color: color.shade700(), fontWeight: FontWeight.w600, fontSize: 12)),
    );
  }
}

extension on Color {
  Color shade700() => Color.lerp(this, Colors.black, 0.25)!;
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icono, required this.texto, this.accion});
  final IconData icono;
  final String texto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icono, size: 64, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          Text(texto, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          if (accion != null) ...[const SizedBox(height: 16), accion!],
        ]),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.mensaje, required this.onRetry});
  final String mensaje;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => EmptyState(
        icono: Icons.cloud_off,
        texto: mensaje,
        accion: OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Reintentar')),
      );
}

/// Tarjeta de métrica para los resúmenes.
class MetricCard extends StatelessWidget {
  const MetricCard({super.key, required this.titulo, required this.valor, required this.icono, this.color});
  final String titulo;
  final String valor;
  final IconData icono;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          CircleAvatar(backgroundColor: c.withValues(alpha: 0.12), child: Icon(icono, color: c)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(valor, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              Text(titulo, style: Theme.of(context).textTheme.bodySmall, maxLines: 2),
            ]),
          ),
        ]),
      ),
    );
  }
}
