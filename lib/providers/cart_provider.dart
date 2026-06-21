import 'package:flutter/material.dart';
import '../data/models/product_model.dart';
import '../data/models/cart_model.dart';
import '../core/storage_service.dart';

class CartProvider extends ChangeNotifier {
  List<CartItem> _items = [];

  List<CartItem> get items => _items;

  int get totalItems => _items.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal => _items.fold(0.0, (sum, item) => sum + item.subtotal);

  double get total => subtotal;

  CartProvider() {
    _loadCart();
  }

  Future<void> _loadCart() async {
    _items = await StorageService.instance.loadCart();
    notifyListeners();
  }

  Future<void> _saveCart() async {
    await StorageService.instance.saveCart(_items);
    notifyListeners();
  }

  // UC-05: Agregar producto al carrito
  // Retorna un mensaje descriptivo si falla, o null si tiene éxito.
  String? addItem(Product product, {int quantity = 1}) {
    if (product.stock <= 0) {
      return 'Producto agotado. No hay stock disponible.';
    }

    final index = _items.indexWhere((item) => item.product.id == product.id);

    if (index != -1) {
      final currentQty = _items[index].quantity;
      if (currentQty + quantity > product.stock) {
        return 'No puedes agregar más. Stock disponible: ${product.stock}';
      }
      _items[index].quantity += quantity;
    } else {
      if (quantity > product.stock) {
        return 'No puedes agregar más. Stock disponible: ${product.stock}';
      }
      _items.add(CartItem(product: product, quantity: quantity));
    }

    _saveCart();
    return null;
  }

  // UC-07: Modificar cantidad
  String? updateQuantity(String productId, int newQuantity) {
    final index = _items.indexWhere((item) => item.product.id == productId);
    if (index == -1) return 'El producto no está en el carrito.';

    final product = _items[index].product;

    if (newQuantity <= 0) {
      _items.removeAt(index);
      _saveCart();
      return null;
    }

    if (newQuantity > product.stock) {
      return 'No hay suficiente stock. Límite disponible: ${product.stock}';
    }

    _items[index].quantity = newQuantity;
    _saveCart();
    return null;
  }

  // UC-08: Eliminar producto del carrito
  void removeItem(String productId) {
    _items.removeWhere((item) => item.product.id == productId);
    _saveCart();
  }

  // UC-09: Vaciar carrito completo
  void clearCart() {
    _items.clear();
    _saveCart();
  }

  // Verifica el stock de todos los items en el carrito antes del checkout
  List<Product> verifyCartStock() {
    final List<Product> outOfStockProducts = [];
    for (var item in _items) {
      if (item.quantity > item.product.stock) {
        outOfStockProducts.add(item.product);
      }
    }
    return outOfStockProducts;
  }
}
