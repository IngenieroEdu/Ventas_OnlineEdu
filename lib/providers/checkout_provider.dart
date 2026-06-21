import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../data/models/order_model.dart';
import '../data/models/cart_model.dart';
import '../core/storage_service.dart';
import 'cart_provider.dart';
import 'catalog_provider.dart';

enum PaymentMethod { none, googlePay }
enum CheckoutState { idle, stockVerification, processingPayment, success, error }

class CheckoutProvider extends ChangeNotifier {
  PaymentMethod _selectedMethod = PaymentMethod.none;
  CheckoutState _state = CheckoutState.idle;
  String? _errorMessage;
  List<Order> _orderHistory = [];
  bool _simulatePaymentError = false;

  PaymentMethod get selectedMethod => _selectedMethod;
  CheckoutState get state => _state;
  String? get errorMessage => _errorMessage;
  List<Order> get orderHistory => _orderHistory;
  bool get simulatePaymentError => _simulatePaymentError;

  CheckoutProvider() {
    _loadOrderHistory();
  }

  Future<void> _loadOrderHistory() async {
    _orderHistory = await StorageService.instance.loadOrders();
    notifyListeners();
  }

  void selectPaymentMethod(PaymentMethod method) {
    _selectedMethod = method;
    notifyListeners();
  }

  void toggleSimulatePaymentError(bool value) {
    _simulatePaymentError = value;
    notifyListeners();
  }

  void resetCheckout() {
    _state = CheckoutState.idle;
    _errorMessage = null;
    notifyListeners();
  }

  // UC-12 & UC-13: Procesar pago
  Future<bool> processPayment({
    required CartProvider cartProvider,
    required CatalogProvider catalogProvider,
    required String shippingAddress,
  }) async {
    if (_selectedMethod == PaymentMethod.none) {
      _errorMessage = 'Por favor, selecciona un método de pago.';
      _state = CheckoutState.error;
      notifyListeners();
      return false;
    }

    _state = CheckoutState.stockVerification;
    notifyListeners();

    // Retraso de simulación para verificar stock (UC-10)
    await Future.delayed(const Duration(milliseconds: 800));

    // Verificar stock actual para evitar venta doble
    final outOfStock = cartProvider.verifyCartStock();
    if (outOfStock.isNotEmpty) {
      _errorMessage = 'Stock no disponible: ${outOfStock.map((p) => p.name).join(', ')} ya no tienen suficiente stock. Se actualizó el carrito.';
      _state = CheckoutState.error;
      
      // Actualizar el carrito con el stock disponible máximo
      for (var p in outOfStock) {
        final cachedProduct = catalogProvider.getProductById(p.id);
        if (cachedProduct != null) {
          cartProvider.updateQuantity(p.id, cachedProduct.stock);
        }
      }
      notifyListeners();
      return false;
    }

    _state = CheckoutState.processingPayment;
    notifyListeners();

    // Simular retraso de procesamiento de pago (RNF-03: menos de 5 segundos)
    await Future.delayed(const Duration(milliseconds: 2000));

    // Simular error de pago si está activado (UC-19)
    if (_simulatePaymentError) {
      _errorMessage = 'Pago rechazado: Fondos insuficientes o error de conexión con la entidad financiera.';
      _state = CheckoutState.error;
      notifyListeners();
      return false;
    }

    // Si todo va bien, el pago es exitoso
    // 1. Reducir el stock de cada producto en el CatalogProvider
    for (var item in cartProvider.items) {
      final catalogProduct = catalogProvider.getProductById(item.product.id);
      if (catalogProduct != null) {
        final newStock = catalogProduct.stock - item.quantity;
        await catalogProvider.updateStock(item.product.id, newStock >= 0 ? newStock : 0);
      }
    }

    // 2. Registrar el pedido (UC-17)
    final newOrder = Order(
      id: const Uuid().v4(),
      items: List.from(cartProvider.items),
      total: cartProvider.total,
      date: DateTime.now(),
      paymentMethod: 'Google Pay',
      status: 'Completado',
    );

    _orderHistory.insert(0, newOrder);
    await StorageService.instance.saveOrders(_orderHistory);

    // 3. Vaciar el carrito (UC-12 / UC-13)
    cartProvider.clearCart();

    _state = CheckoutState.success;
    notifyListeners();
    return true;
  }
}
