import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../services/admin_service.dart';
import '../../services/realtime_service.dart';
import '../../widgets/ui.dart';
import 'admin_home_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _m;
  String? _error;
  StreamSubscription? _sync;

  @override
  void initState() {
    super.initState();
    _cargar();
    _sync = context.read<RealtimeService>().events.listen((_) => _cargar());
  }

  @override
  void dispose() {
    _sync?.cancel();
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final m = await context.read<AdminService>().metricas();
      if (mounted) {
        setState(() {
          _m = m;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: const MenuButton(), title: const Text('Dashboard')),
      body: RefreshIndicator(
        onRefresh: _cargar,
        child: _m == null
            ? ListView(children: [
                SizedBox(height: 400, child: _error != null ? ErrorView(mensaje: _error!, onRetry: _cargar) : const Center(child: CircularProgressIndicator())),
              ])
            : _contenido(_m!),
      ),
    );
  }

  Widget _contenido(Map<String, dynamic> m) {
    final stock = (m['estado_stock'] as Map).cast<String, dynamic>();
    final categorias = (m['valor_por_categoria'] as List).cast<Map>();
    final maxValor = categorias.fold<double>(1, (mx, c) => toDouble(c['valor']) > mx ? toDouble(c['valor']) : mx);

    return ListView(padding: const EdgeInsets.all(8), children: [
      GridView.count(
        crossAxisCount: MediaQuery.of(context).size.width > 600 ? 3 : 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 2,
        children: [
          MetricCard(titulo: 'Ventas de hoy', valor: dinero(toDouble(m['ventas_hoy'])), icono: Icons.attach_money, color: Colors.green),
          MetricCard(titulo: 'Pedidos de hoy', valor: '${m['pedidos_hoy']}', icono: Icons.receipt_long, color: Colors.blue),
          MetricCard(titulo: 'Reservas de hoy', valor: '${m['reservas_hoy']}', icono: Icons.event_seat, color: Colors.purple),
          MetricCard(titulo: 'Productos activos', valor: '${m['total_productos']}', icono: Icons.fastfood, color: Colors.orange),
          MetricCard(titulo: 'Valor del inventario', valor: dinero(toDouble(m['valor_total_inventario'])), icono: Icons.inventory_2, color: Colors.teal),
          MetricCard(titulo: 'Usuarios registrados', valor: '${m['usuarios_registrados']}', icono: Icons.people, color: Colors.indigo),
        ],
      ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Estado del stock', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _stockItem('En stock', stock['en_stock'], Colors.green),
              _stockItem('Stock bajo', stock['stock_bajo'], Colors.orange),
              _stockItem('Sin stock', stock['sin_stock'], Colors.red),
            ]),
          ]),
        ),
      ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Valor de inventario por categoría', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (categorias.isEmpty) const Text('Sin datos todavía.'),
            ...categorias.map((c) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [Expanded(child: Text('${c['categoria']}')), Text(dinero(toDouble(c['valor'])))]),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(value: toDouble(c['valor']) / maxValor, minHeight: 8, borderRadius: BorderRadius.circular(4)),
                  ]),
                )),
          ]),
        ),
      ),
    ]);
  }

  Widget _stockItem(String label, dynamic valor, Color color) => Column(children: [
        Text('$valor', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: color, fontWeight: FontWeight.bold)),
        Text(label),
      ]);
}
