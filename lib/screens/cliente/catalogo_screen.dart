import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/producto.dart';
import '../../services/cliente_service.dart';
import '../../state/cart_provider.dart';
import '../../widgets/paginated_list.dart';
import 'carrito_screen.dart';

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

  @override
  void initState() {
    super.initState();
    context.read<ClienteService>().categorias().then((c) {
      if (mounted) setState(() => _categorias = c);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final service = context.read<ClienteService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuestro menú'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(112),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: TextField(
                decoration: const InputDecoration(hintText: 'Buscar plato…', prefixIcon: Icon(Icons.search), isDense: true),
                onChanged: (v) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 400), () {
                    setState(() => _search = v.trim());
                    _lista.reload();
                  });
                },
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
                _chip('Todas', null),
                ..._categorias.map((c) => _chip(c.nombre, c.id)),
              ]),
            ),
          ]),
        ),
      ),
      body: PaginatedList<Producto>(
        controller: _lista,
        syncOn: const {},
        emptyIcon: Icons.no_food_outlined,
        emptyText: 'No encontramos platos con ese filtro.',
        fetch: (page) => service.productos(page: page, search: _search, categoriaId: _categoriaId),
        itemBuilder: (ctx, p) => _ProductoCard(producto: p),
      ),
      floatingActionButton: cart.vacio
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                final creado = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const CarritoScreen()));
                if (creado == true) widget.onPedidoCreado();
              },
              icon: Badge(label: Text('${cart.totalUnidades}'), child: const Icon(Icons.shopping_cart)),
              label: Text('Ver pedido · ${dinero(cart.total)}'),
            ),
    );
  }

  Widget _chip(String label, int? id) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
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

class _ProductoCard extends StatelessWidget {
  const _ProductoCard({required this.producto});
  final Producto producto;

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final cantidad = cart.cantidadDe(producto.id);
    final cs = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Row(children: [
        SizedBox(
          width: 96,
          height: 96,
          child: producto.imagenUrl != null
              ? Image.network(producto.imagenUrl!, fit: BoxFit.cover, errorBuilder: (_, _, _) => _placeholder(cs))
              : _placeholder(cs),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(producto.nombre, style: Theme.of(context).textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
              if ((producto.descripcion ?? '').isNotEmpty)
                Text(producto.descripcion!, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(dinero(producto.precio), style: TextStyle(color: cs.primary, fontWeight: FontWeight.bold)),
            ]),
          ),
        ),
        if (producto.agotado)
          const Padding(padding: EdgeInsets.all(12), child: Text('Agotado', style: TextStyle(color: Colors.red)))
        else if (cantidad == 0)
          IconButton.filledTonal(onPressed: () => cart.agregar(producto), icon: const Icon(Icons.add))
        else
          Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(onPressed: () => cart.quitar(producto), icon: const Icon(Icons.remove_circle_outline)),
            Text('$cantidad', style: const TextStyle(fontWeight: FontWeight.bold)),
            IconButton(onPressed: () => cart.agregar(producto), icon: const Icon(Icons.add_circle_outline)),
          ]),
        const SizedBox(width: 4),
      ]),
    );
  }

  Widget _placeholder(ColorScheme cs) => Container(color: cs.surfaceContainerHighest, child: Icon(Icons.fastfood, color: cs.outline));
}
