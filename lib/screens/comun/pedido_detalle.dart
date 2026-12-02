import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../models/pedido.dart';
import '../../widgets/brand.dart';
import '../../widgets/ui.dart';

/// Hoja inferior con el detalle de un pedido. [acciones] se muestran al final.
Future<void> mostrarDetallePedido(BuildContext context, Future<Pedido> Function() cargar, {List<Widget> Function(BuildContext, Pedido)? acciones}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      var future = cargar();
      return StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.95,
          builder: (ctx, scroll) => FutureBuilder<Pedido>(
            future: future,
            builder: (ctx, snap) {
              if (snap.hasError) {
                return ErrorView(
                  mensaje: mensajeDeError(snap.error!),
                  onRetry: () => setModalState(() => future = cargar()),
                );
              }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final p = snap.data!;
          final t = Theme.of(ctx).textTheme;
          return ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
            Row(children: [
              Expanded(child: Text(p.codigo, style: t.headlineSmall?.copyWith(fontWeight: FontWeight.bold))),
              EstadoChip(p.estado),
            ]),
            const SizedBox(height: 4),
            Text('${p.tipo ?? ''} · ${fechaHora(p.createdAt)}', style: t.bodyMedium),
            if (p.clienteNombre != null) ...[
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: Text(p.clienteNombre!),
                subtitle: p.clienteTelefono != null ? Text(p.clienteTelefono!) : null,
              ),
            ],
            if ((p.observaciones ?? '').isNotEmpty)
              ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.notes), title: Text(p.observaciones!)),
            const Divider(),
            ...p.detalles.map((d) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: FotoProducto(url: d.imagenUrl, width: 52, height: 52, radius: 12),
                  title: Text(d.producto ?? 'Producto'),
                  subtitle: Text('${d.cantidad} × ${dinero(d.precioUnitario)}'),
                  trailing: Text(dinero(d.subtotal), style: const TextStyle(fontWeight: FontWeight.w600)),
                )),
            const Divider(),
            Row(children: [
              Expanded(child: Text('Total', style: t.titleMedium)),
              Text(dinero(p.total), style: t.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            ]),
            if (acciones != null) ...[const SizedBox(height: 16), ...acciones(ctx, p)],
          ]);
            },
          ),
        ),
      );
    },
  );
}
