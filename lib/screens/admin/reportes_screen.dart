import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/otros.dart';
import '../../models/producto.dart';
import '../../services/admin_service.dart';
import '../../services/cliente_service.dart';
import '../../widgets/estado_conexion.dart';
import '../../widgets/paginated_list.dart';
import '../../widgets/ui.dart';
import 'admin_home_screen.dart';

class ReportesScreen extends StatefulWidget {
  const ReportesScreen({super.key});

  @override
  State<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> {
  final _lista = PaginatedListController();
  List<Categoria> _categorias = [];
  String _filtro = 'todo';
  bool _generando = false;

  @override
  void initState() {
    super.initState();
    context.read<ClienteService>().categorias().then((c) {
      if (mounted) setState(() => _categorias = c);
    }).catchError((_) {});
  }

  Future<void> _generar() async {
    setState(() => _generando = true);
    try {
      final r = await context.read<AdminService>().generarReporte(_filtro);
      if (!mounted) return;
      _lista.reload();
      _ver(r);
    } catch (e) {
      if (mounted) mostrarMensaje(context, mensajeDeError(e), error: true);
    } finally {
      if (mounted) setState(() => _generando = false);
    }
  }

  void _ver(Reporte r) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        builder: (ctx, scroll) => FutureBuilder<Reporte>(
          future: r.items.isNotEmpty ? Future.value(r) : context.read<AdminService>().reporte(r.id),
          builder: (ctx, snap) {
            if (snap.hasError) return Center(child: Text(mensajeDeError(snap.error!)));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final rep = snap.data!;
            return ListView(controller: scroll, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
              Text('Reporte #${rep.id}', style: Theme.of(ctx).textTheme.headlineSmall),
              Text('${rep.filtro} · ${fechaHora(rep.createdAt)} · ${rep.generadoPor}'),
              const SizedBox(height: 8),
              Text('${rep.totalProductos} productos · Valor total ${dinero(rep.valorTotal)}', style: const TextStyle(fontWeight: FontWeight.bold)),
              const Divider(),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(columns: const [
                  DataColumn(label: Text('Producto')),
                  DataColumn(label: Text('Categoría')),
                  DataColumn(label: Text('Precio'), numeric: true),
                  DataColumn(label: Text('Stock'), numeric: true),
                  DataColumn(label: Text('Subtotal'), numeric: true),
                ], rows: rep.items
                    .map((i) => DataRow(cells: [
                          DataCell(Text('${i['nombre']}')),
                          DataCell(Text('${i['categoria']}')),
                          DataCell(Text(dinero(toDouble(i['precio'])))),
                          DataCell(Text('${i['stock']}')),
                          DataCell(Text(dinero(toDouble(i['valor_subtotal'])))),
                        ]))
                    .toList()),
              ),
              const SizedBox(height: 16),
              Text('CSV: ${context.read<AdminService>().csvUri(rep.id)}', style: Theme.of(ctx).textTheme.bodySmall),
              const SizedBox(height: 24),
            ]);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<AdminService>();
    final opciones = [
      ('todo', 'Todo el inventario'),
      ('stock_bajo', 'Stock bajo'),
      ('sin_stock', 'Sin stock'),
      ..._categorias.map((c) => ('cat_${c.id}', 'Categoría: ${c.nombre}')),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: const MenuButton(),
        title: const Text('Reportes'),
        actions: const [ServerConfigButton()],
      ),
      body: PaginatedList<Reporte>(
        controller: _lista,
        syncOn: const {},
        emptyIcon: Icons.bar_chart,
        emptyText: 'Aún no se han generado reportes.',
        header: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Generar reporte de inventario', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _filtro,
                decoration: const InputDecoration(labelText: 'Filtro'),
                items: opciones.map((o) => DropdownMenuItem(value: o.$1, child: Text(o.$2))).toList(),
                onChanged: (v) => setState(() => _filtro = v ?? 'todo'),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: _generando ? null : _generar, icon: const Icon(Icons.playlist_add_check), label: const Text('Generar')),
            ]),
          ),
        ),
        fetch: (page) => service.reportes(page: page),
        itemBuilder: (ctx, r) => Card(
          child: ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text('#${r.id} · ${r.filtro}'),
            subtitle: Text('${fechaHora(r.createdAt)} · ${r.totalProductos} productos · ${dinero(r.valorTotal)}'),
            onTap: () => _ver(r),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirmar(context, 'Eliminar reporte', '¿Eliminar el reporte #${r.id} del historial?', accion: 'Eliminar', peligro: true) && context.mounted) {
                  if (await ejecutar(context, () => service.eliminarReporte(r.id))) _lista.reload();
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}
