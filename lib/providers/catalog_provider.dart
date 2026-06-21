import 'dart:async';
import 'package:flutter/material.dart';
import '../data/models/product_model.dart';
import '../data/mock_data.dart';
import '../core/storage_service.dart';

class CatalogProvider extends ChangeNotifier {
  List<Product> _allProducts = [];
  List<Product> _filteredProducts = [];
  bool _isLoading = false;
  String _searchQuery = '';
  String _selectedCategory = 'Todos';
  Timer? _debounceTimer;

  List<Product> get products => _filteredProducts;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  List<String> get categories {
    final Set<String> uniqueCats = {'Todos'};
    for (var p in _allProducts) {
      uniqueCats.add(p.category);
    }
    return uniqueCats.toList();
  }

  CatalogProvider() {
    loadCatalog();
  }

  Future<void> loadCatalog() async {
    _isLoading = true;
    notifyListeners();

    // Intenta cargar desde la caché persistente
    List<Product>? cached = await StorageService.instance.loadProducts();
    
    if (cached == null || cached.isEmpty) {
      // Si no hay caché, inicializa con mock data (1000 productos)
      _allProducts = MockData.generateMockProducts();
      await StorageService.instance.saveProducts(_allProducts);
    } else {
      _allProducts = cached;
    }

    _applyFilters();
    _isLoading = false;
    notifyListeners();
  }

  void updateSearchQuery(String query) {
    _searchQuery = query;
    // Debounce de 300ms para optimizar búsqueda en tiempo real
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _applyFilters();
    });
  }

  void selectCategory(String category) {
    _selectedCategory = category;
    _applyFilters();
  }

  void _applyFilters() {
    List<Product> temp = List.from(_allProducts);

    // Filtrar por categoría
    if (_selectedCategory != 'Todos') {
      temp = temp.where((p) => p.category == _selectedCategory).toList();
    }

    // Filtrar por búsqueda
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      temp = temp.where((p) {
        return p.name.toLowerCase().contains(query) ||
            p.description.toLowerCase().contains(query) ||
            p.specifications.values.any((val) => val.toLowerCase().contains(query));
      }).toList();
    }

    _filteredProducts = temp;
    notifyListeners();
  }

  // UC-15: Agregar nuevo producto (Admin)
  Future<void> addProduct(Product product) async {
    _allProducts.insert(0, product); // Agregar al principio del catálogo
    await StorageService.instance.saveProducts(_allProducts);
    _applyFilters();
  }

  // UC-16: Actualizar inventario (Admin)
  Future<void> updateStock(String productId, int newStock) async {
    final index = _allProducts.indexWhere((p) => p.id == productId);
    if (index != -1) {
      _allProducts[index].stock = newStock;
      await StorageService.instance.saveProducts(_allProducts);
      _applyFilters();
    }
  }

  // Eliminar producto (Admin)
  Future<void> deleteProduct(String productId) async {
    _allProducts.removeWhere((p) => p.id == productId);
    await StorageService.instance.saveProducts(_allProducts);
    _applyFilters();
  }

  // Restablecer catálogo original (UC-17)
  Future<void> resetCatalog() async {
    _isLoading = true;
    notifyListeners();

    _allProducts = MockData.generateMockProducts();
    await StorageService.instance.saveProducts(_allProducts);

    _applyFilters();
    _isLoading = false;
    notifyListeners();
  }

  Product? getProductById(String id) {
    try {
      return _allProducts.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
