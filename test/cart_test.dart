import 'package:flutter_test/flutter_test.dart';
import 'package:retro_restaurante/models/producto.dart';
import 'package:retro_restaurante/state/cart_provider.dart';

void main() {
  Producto producto(int id, double precio) => Producto.fromJson({
        'id': id,
        'nombre': 'Plato $id',
        'precio': precio,
        'estado': true,
        'categoria_producto_id': 1,
      });

  test('suma cantidades y total, y arma el JSON de items', () {
    final cart = CartProvider();
    final hamburguesa = producto(1, 25000);
    final limonada = producto(2, 6000);

    cart
      ..agregar(hamburguesa)
      ..agregar(hamburguesa)
      ..agregar(limonada)
      ..nota(1, 'sin cebolla');

    expect(cart.totalUnidades, 3);
    expect(cart.total, 56000);
    expect(cart.toItemsJson(), [
      {'id': 1, 'cantidad': 2, 'observacion': 'sin cebolla'},
      {'id': 2, 'cantidad': 1},
    ]);

    cart.quitar(limonada);
    expect(cart.cantidadDe(2), 0);
    expect(cart.vacio, isFalse);
  });
}
