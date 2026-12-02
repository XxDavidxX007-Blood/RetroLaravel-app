import 'package:material_ui/material_ui.dart';

import '../models/producto.dart';

class CartItem {
  CartItem(this.producto, {this.cantidad = 1, this.observacion = ''});
  final Producto producto;
  int cantidad;
  String observacion;

  double get subtotal => producto.precio * cantidad;
}

/// Carrito de compras del cliente (en memoria).
class CartProvider extends ChangeNotifier {
  final Map<int, CartItem> _items = {};

  List<CartItem> get items => _items.values.toList();
  int get totalUnidades => _items.values.fold(0, (s, i) => s + i.cantidad);
  double get total => _items.values.fold(0, (s, i) => s + i.subtotal);
  bool get vacio => _items.isEmpty;
  int cantidadDe(int productoId) => _items[productoId]?.cantidad ?? 0;

  void agregar(Producto p) {
    _items.update(p.id, (i) => i..cantidad += 1, ifAbsent: () => CartItem(p));
    notifyListeners();
  }

  void quitar(Producto p) {
    final item = _items[p.id];
    if (item == null) return;
    if (item.cantidad <= 1) {
      _items.remove(p.id);
    } else {
      item.cantidad -= 1;
    }
    notifyListeners();
  }

  void nota(int productoId, String texto) {
    _items[productoId]?.observacion = texto;
  }

  void eliminar(int productoId) {
    _items.remove(productoId);
    notifyListeners();
  }

  void vaciar() {
    _items.clear();
    notifyListeners();
  }

  List<Map<String, dynamic>> toItemsJson() => _items.values
      .map((i) => {
            'id': i.producto.id,
            'cantidad': i.cantidad,
            if (i.observacion.trim().isNotEmpty) 'observacion': i.observacion.trim(),
          })
      .toList();
}
