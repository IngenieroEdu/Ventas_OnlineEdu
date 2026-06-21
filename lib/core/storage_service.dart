import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/product_model.dart';
import '../data/models/cart_model.dart';
import '../data/models/order_model.dart';

class StorageService {
  static const String _productsKey = 'cached_products';
  static const String _cartKey = 'cached_cart';
  static const String _ordersKey = 'cached_orders';
  static const String _gdprKey = 'gdpr_accepted';

  // Singleton instance
  static final StorageService instance = StorageService._internal();
  StorageService._internal();

  Future<void> saveProducts(List<Product> products) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = products.map((p) => p.toJson()).toList();
    await prefs.setString(_productsKey, jsonEncode(jsonList));
  }

  Future<List<Product>?> loadProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_productsKey);
    if (jsonStr == null) return null;
    try {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      return decoded.map((p) => Product.fromJson(p as Map<String, dynamic>)).toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCart(List<CartItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = items.map((item) => item.toJson()).toList();
    await prefs.setString(_cartKey, jsonEncode(jsonList));
  }

  Future<List<CartItem>> loadCart() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_cartKey);
    if (jsonStr == null) return [];
    try {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      return decoded.map((item) => CartItem.fromJson(item as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveOrders(List<Order> orders) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = orders.map((o) => o.toJson()).toList();
    await prefs.setString(_ordersKey, jsonEncode(jsonList));
  }

  Future<List<Order>> loadOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_ordersKey);
    if (jsonStr == null) return [];
    try {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      return decoded.map((o) => Order.fromJson(o as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> getGdprAccepted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_gdprKey) ?? false;
  }

  Future<void> setGdprAccepted(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_gdprKey, value);
  }
}
