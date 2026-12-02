import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/producto.dart';
import '../../services/cliente_service.dart';
import '../../state/auth_provider.dart';
import '../../state/cart_provider.dart';
import '../../widgets/brand.dart';
import '../../widgets/estado_conexion.dart';
import '../../widgets/paginated_list.dart';
import 'carrito_screen.dart';
import 'producto_detalle_screen.dart';

class CatalogoScreen extends StatefulWidget {
  const CatalogoScreen({super.key, required this.onPedidoCreado});
  final VoidCallback onPedidoCreado;

  @override
  State<CatalogoScreen> createState() => _CatalogoScreenState();
}

class _CatalogoScreenState extends State<CatalogoScreen> {
  final _lista = PaginatedListController();
  List<Categoria> _categorias = [];
  int? _categoriaId;
  String _search = '';
  Timer? _debounce;
  late final ApiClient _api = context.read<ApiClient>();
  late final AppConfig _config = context.read<AppConfig>();
  bool _estabaEnLinea = true;

  @override
  void initState() {
    super.initState();
    _estabaEnLinea = _api.enLinea.value;
    _api.enLinea.addListener(_onLineaCambio);
    _config.baseUrlNotifier.addListener(_cargarCategorias);
    _cargarCategorias();
  }

  void _onLineaCambio() {
    final enLinea = _api.enLinea.value;
    if (enLinea && !_estabaEnLinea && _categorias.isEmpty) {
      _cargarCategorias();
    }
    _estabaEnLinea = enLinea;
  }

  void _cargarCategorias() {
    context.read<ClienteService>().categorias().then((c) {
      if (mounted) setState(() => _categorias = c);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _api.enLinea.removeListener(_onLineaCambio);
    _config.baseUrlNotifier.removeListener(_cargarCategorias);
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _abrirCarrito() async {
    final creado = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const CarritoScreen()));
    if (creado == true) widget.onPedidoCreado();
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final service = context.read<ClienteService>();
    final nombre = context.read<AuthProvider>().user?.name.split(' ').first ?? '';

    final encabezado = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Hola, ${nombre.isEmpty ? 'bienvenido' : nombre}', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: RetroColors.goldLight)),
        Text('¿Qué se te antoja hoy?', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(hintText: 'Buscar plato…', prefixIcon: Icon(Icons.search), isDense: true),
          onChanged: (v) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 400), () {
              setState(() => _search = v.trim());
              _lista.reload();
            });
          },
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            _chip('Todas', null),
            ..._categorias.map((c) => _chip(c.nombre, c.id)),
          ]),
        ),
      ]),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          SizedBox(width: 30, height: 30, child: RetroLogo(size: 30, conTexto: false)),
          SizedBox(width: 10),
          Text('Nuestro menú'),
        ]),
        actions: const [ServerConfigButton()],
      ),
      body: PaginatedList<Producto>(
        controller: _lista,
        syncOn: const {'producto'},
        header: encabezado,
        gridMaxExtent: 240,
        gridAspectRatio: 0.70,
        emptyIcon: Icons.no_food_outlined,
        emptyText: 'No encontramos platos con ese filtro.',
        fetch: (page) => service.productos(page: page, search: _search, categoriaId: _categoriaId),
        itemBuilder: (ctx, p) => ProductoCard(producto: p),
      ),
      floatingActionButton: AnimatedScale(
        scale: cart.vacio ? 0 : 1,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutBack,
        child: FloatingActionButton.extended(
          heroTag: 'carrito',
          onPressed: cart.vacio ? null : _abrirCarrito,
          icon: Badge(
            backgroundColor: RetroColors.vino,
            label: ContadorAnimado('${cart.totalUnidades}', style: const TextStyle(color: Colors.white, fontSize: 11)),
            child: const Icon(Icons.shopping_bag_outlined),
          ),
          label: ContadorAnimado('Ver pedido · ${dinero(cart.total)}', style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  Widget _chip(String label, int? id) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: _categoriaId == id,
          onSelected: (_) {
            setState(() => _categoriaId = id);
            _lista.reload();
          },
        ),
      );
}

/// Tarjeta con foto grande, precio y botón animado para agregar al carrito.
class ProductoCard extends StatelessWidget {
  const ProductoCard({super.key, required this.producto});
  final Producto producto;

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final cantidad = cart.cantidadDe(producto.id);
    final t = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context, PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 450),
          pageBuilder: (_, a, _) => FadeTransition(opacity: a, child: ProductoDetalleScreen(producto: producto)),
        )),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: Stack(fit: StackFit.expand, children: [
              Hero(tag: 'foto-${producto.id}', child: FotoProducto(url: producto.imagenUrl)),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xAA000000)], stops: [0.55, 1]),
                ),
              ),
              if (producto.categoria != null)
                Positioned(
                  left: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20), border: Border.all(color: RetroColors.gold.withValues(alpha: 0.5))),
                    child: Text(producto.categoria!.nombre, style: const TextStyle(color: RetroColors.goldLight, fontSize: 10, fontWeight: FontWeight.w600)),
                  ),
                ),
              if (producto.agotado)
                Container(
                  color: Colors.black54,
                  alignment: Alignment.center,
                  child: const Text('AGOTADO', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 2)),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(producto.nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Row(children: [
                Expanded(child: Text(dinero(producto.precio), style: const TextStyle(color: RetroColors.gold, fontWeight: FontWeight.w800))),
                if (!producto.agotado) BotonCantidad(producto: producto, cantidad: cantidad),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// "+" que se convierte en un selector de cantidad con animación.
class BotonCantidad extends StatelessWidget {
  const BotonCantidad({super.key, required this.producto, required this.cantidad});
  final Producto producto;
  final int cantidad;

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartProvider>();
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
      child: cantidad == 0
          ? IconButton.filled(
              key: const ValueKey('agregar'),
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(backgroundColor: RetroColors.gold, foregroundColor: RetroColors.negro),
              onPressed: () => cart.agregar(producto),
              icon: const Icon(Icons.add),
            )
          : Container(
              key: const ValueKey('cantidad'),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), border: Border.all(color: RetroColors.gold)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                InkWell(onTap: () => cart.quitar(producto), child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.remove, size: 18))),
                ContadorAnimado('$cantidad', style: const TextStyle(fontWeight: FontWeight.w800)),
                InkWell(onTap: () => cart.agregar(producto), child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.add, size: 18))),
              ]),
            ),
    );
  }
}
