import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_ecommerce_app/data/models/product_model.dart';
import 'package:flutter_ecommerce_app/providers/catalog_provider.dart';
import 'package:flutter_ecommerce_app/providers/cart_provider.dart';
import 'package:flutter_ecommerce_app/providers/checkout_provider.dart';

void main() {
  SharedPreferences.setMockInitialValues({});

  group('Pruebas Unitarias de Providers', () {
    late CatalogProvider catalogProvider;
    late CartProvider cartProvider;
    late CheckoutProvider checkoutProvider;

    setUp(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      catalogProvider = CatalogProvider();
      cartProvider = CartProvider();
      checkoutProvider = CheckoutProvider();
      cartProvider.clearCart();
    });

    test('CatalogProvider inicializa correctamente con mock data', () async {
      await catalogProvider.loadCatalog();
      expect(catalogProvider.products.isNotEmpty, true);
      expect(catalogProvider.products.length, 1000);
      expect(catalogProvider.categories.contains('Todos'), true);
      expect(catalogProvider.categories.length > 1, true);
    });

    test('CatalogProvider filtra por categoría', () async {
      await catalogProvider.loadCatalog();
      catalogProvider.selectCategory('Electrónica');
      for (var product in catalogProvider.products) {
        expect(product.category, 'Electrónica');
      }
    });

    test('CartProvider agrega productos respetando stock', () async {
      final product = Product(
        id: 'test_id',
        name: 'Test Product',
        description: 'Test Desc',
        price: 10.0,
        imageUrl: 'http://image.com',
        category: 'Test',
        stock: 5,
        specifications: {},
      );

      final error1 = cartProvider.addItem(product, quantity: 2);
      expect(error1, isNull);
      expect(cartProvider.totalItems, 2);
      expect(cartProvider.total, 20.0);

      final error2 = cartProvider.addItem(product, quantity: 4);
      expect(error2, isNotNull);
      expect(cartProvider.totalItems, 2);
    });

    test('CartProvider actualiza cantidades y elimina si llega a 0', () async {
      final product = Product(
        id: 'test_id_2',
        name: 'Test Product 2',
        description: 'Test Desc 2',
        price: 15.0,
        imageUrl: 'http://image.com',
        category: 'Test',
        stock: 10,
        specifications: {},
      );

      cartProvider.addItem(product, quantity: 2);
      expect(cartProvider.totalItems, 2);

      cartProvider.updateQuantity(product.id, 4);
      expect(cartProvider.totalItems, 4);

      cartProvider.updateQuantity(product.id, 0);
      expect(cartProvider.totalItems, 0);
      expect(cartProvider.items.isEmpty, true);
    });

    test('CheckoutProvider procesa pago exitoso', () async {
      final product = Product(
        id: 'test_id_3',
        name: 'Test Product 3',
        description: 'Test Desc 3',
        price: 100.0,
        imageUrl: 'http://image.com',
        category: 'Test',
        stock: 3,
        specifications: {},
      );

      catalogProvider.addProduct(product);
      cartProvider.addItem(product, quantity: 1);

      checkoutProvider.selectPaymentMethod(PaymentMethod.googlePay);

      final success = await checkoutProvider.processPayment(
        cartProvider: cartProvider,
        catalogProvider: catalogProvider,
        shippingAddress: 'Test Address',
      );

      expect(success, true);
      expect(checkoutProvider.state, CheckoutState.success);
      expect(cartProvider.totalItems, 0);
      expect(checkoutProvider.orderHistory.length, 1);
    });
  });
}
