import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/producto.dart';
import '../../state/cart_provider.dart';
import '../../widgets/brand.dart';

/// Detalle del plato con la foto a pantalla completa (animación Hero desde el catálogo).
class ProductoDetalleScreen extends StatelessWidget {
  const ProductoDetalleScreen({super.key, required this.producto});
  final Producto producto;

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final cantidad = cart.cantidadDe(producto.id);
    final t = Theme.of(context).textTheme;

    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 340,
          pinned: true,
          backgroundColor: RetroColors.negro,
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(fit: StackFit.expand, children: [
              Hero(tag: 'foto-${producto.id}', child: FotoProducto(url: producto.imagenUrl)),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x66000000), Colors.transparent, Color(0xDD0A0A0A)], stops: [0, 0.4, 1]),
                ),
              ),
            ]),
          ),
        ),
        SliverToBoxAdapter(
          child: EntradaAnimada(
            index: 2,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (producto.categoria != null)
                  Text(producto.categoria!.nombre.toUpperCase(), style: t.labelMedium?.copyWith(color: RetroColors.gold, letterSpacing: 2)),
                const SizedBox(height: 6),
                Text(producto.nombre, style: t.headlineMedium),
                const SizedBox(height: 8),
                Text(dinero(producto.precio), style: t.headlineSmall?.copyWith(color: RetroColors.gold)),
                const SizedBox(height: 16),
                Text((producto.descripcion ?? '').isEmpty ? 'Preparado al momento en Retro Restaurant.' : producto.descripcion!, style: t.bodyLarge),
                const SizedBox(height: 16),
                if (producto.inventario != null)
                  Row(children: [
                    Icon(producto.agotado ? Icons.block : Icons.check_circle, color: producto.agotado ? Colors.red : Colors.green, size: 18),
                    const SizedBox(width: 6),
                    Text(producto.agotado ? 'Agotado por ahora' : 'Disponible'),
                  ]),
              ]),
            ),
          ),
        ),
      ]),
      bottomNavigationBar: producto.agotado
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                  onPressed: () {
                    cart.agregar(producto);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text('${producto.nombre} agregado al pedido')));
                  },
                  icon: const Icon(Icons.add_shopping_cart),
                  label: Text(cantidad == 0 ? 'Agregar al pedido' : 'Agregar otro ($cantidad en tu pedido)'),
                ),
              ),
            ),
    );
  }
}
