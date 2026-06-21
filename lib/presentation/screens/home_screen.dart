import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/cart_provider.dart';
import '../../core/connection_service.dart';
import '../../core/storage_service.dart';
import '../../providers/auth_provider.dart';
import '../widgets/connectivity_banner.dart';
import '../widgets/empty_state.dart';
import '../widgets/product_card.dart';
import 'cart_screen.dart';
import 'admin_screen.dart';
import 'orders_history_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onThemeToggle;
  final bool isDarkTheme;

  const HomeScreen({
    super.key,
    required this.onThemeToggle,
    required this.isDarkTheme,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _gdprAccepted = true;

  @override
  void initState() {
    super.initState();
    _checkGdpr();
  }

  Future<void> _checkGdpr() async {
    final accepted = await StorageService.instance.getGdprAccepted();
    if (mounted) {
      setState(() {
        _gdprAccepted = accepted;
      });
    }
  }

  Future<void> _acceptGdpr() async {
    await StorageService.instance.setGdprAccepted(true);
    if (mounted) {
      setState(() {
        _gdprAccepted = true;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final catalogProvider = Provider.of<CatalogProvider>(context);
    final cartProvider = Provider.of<CartProvider>(context);
    final connectionService = Provider.of<ConnectionService>(context);
    final authProvider = Provider.of<AuthProvider>(context);

    final screenWidth = MediaQuery.of(context).size.width;
    int crossAxisCount = 2;
    if (screenWidth > 900) {
      crossAxisCount = 4;
    } else if (screenWidth > 600) {
      crossAxisCount = 3;
    }

    return Scaffold(
      drawer: _buildDrawer(context, authProvider, theme),
      appBar: AppBar(
        title: const Text('Ventas OnlineEdu'),
        actions: [
          IconButton(
            icon: Icon(widget.isDarkTheme ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            tooltip: 'Cambiar Tema',
            onPressed: widget.onThemeToggle,
          ),
          IconButton(
            icon: const Icon(Icons.history_outlined),
            tooltip: 'Mis Pedidos',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const OrdersHistoryScreen()),
              );
            },
          ),
          if (authProvider.currentUser?.role == 'admin')
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_outlined),
              tooltip: 'Administración',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AdminScreen()),
                );
              },
            ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart_outlined),
                tooltip: 'Ver Carrito',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CartScreen()),
                  );
                },
              ),
              if (cartProvider.totalItems > 0)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.error,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      '${cartProvider.totalItems}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          const ConnectivityBanner(),

          // Simulador de Conectividad para Testing
          Container(
            color: theme.colorScheme.primary.withOpacity(0.05),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.developer_mode_outlined, size: 16, color: Colors.grey),
                    SizedBox(width: 8),
                    Text('Simulador de pruebas:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ),
                Row(
                  children: [
                    const Text('Simular Offline', style: TextStyle(fontSize: 11)),
                    const SizedBox(width: 4),
                    SizedBox(
                      height: 28,
                      child: Switch(
                        value: connectionService.simulatedOffline,
                        activeColor: theme.colorScheme.error,
                        onChanged: (val) {
                          connectionService.toggleSimulateOffline(val);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Banner GDPR (RNF-08)
          if (!_gdprAccepted)
            Container(
              color: theme.colorScheme.primary.withOpacity(0.08),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.privacy_tip_outlined, color: theme.colorScheme.primary, size: 20),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Esta aplicación almacena datos locales del carrito y pedidos bajo cumplimiento GDPR.',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                  TextButton(
                    onPressed: _acceptGdpr,
                    child: const Text('Entendido', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),

          // Buscador (UC-02)
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar productos por nombre o descripción...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          catalogProvider.updateSearchQuery('');
                          setState(() {});
                        },
                      )
                    : null,
              ),
              onChanged: (query) {
                setState(() {});
                catalogProvider.updateSearchQuery(query);
              },
            ),
          ),

          // Filtros de Categoría (UC-03)
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: catalogProvider.categories.length,
              itemBuilder: (context, index) {
                final category = catalogProvider.categories[index];
                final isSelected = catalogProvider.selectedCategory == category;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (_) {
                      catalogProvider.selectCategory(category);
                    },
                    selectedColor: theme.colorScheme.primary.withOpacity(0.15),
                    checkmarkColor: theme.colorScheme.primary,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),

          // Catálogo de Productos
          Expanded(
            child: catalogProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : catalogProvider.products.isEmpty
                    ? EmptyState(
                        icon: Icons.search_off_outlined,
                        title: 'No se encontraron productos',
                        description: 'Prueba a cambiar el término de búsqueda o selecciona otra categoría.',
                        actionText: 'Limpiar Filtros',
                        onActionPressed: () {
                          _searchController.clear();
                          catalogProvider.updateSearchQuery('');
                          catalogProvider.selectCategory('Todos');
                        },
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          childAspectRatio: 0.68,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: catalogProvider.products.length,
                        itemBuilder: (context, index) {
                          final product = catalogProvider.products[index];
                          return ProductCard(
                            key: ValueKey(product.id),
                            product: product,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, AuthProvider authProvider, ThemeData theme) {
    final user = authProvider.currentUser;
    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [theme.colorScheme.primary, theme.colorScheme.primary.withOpacity(0.7)],
              ),
            ),
            currentAccountPicture: CircleAvatar(
              backgroundColor: theme.colorScheme.surface,
              child: Text(
                user?.fullName.isNotEmpty == true ? user!.fullName[0].toUpperCase() : 'U',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
              ),
            ),
            accountName: Text(user?.fullName ?? 'Usuario'),
            accountEmail: Text(user?.email ?? ''),
          ),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Rol del Sistema'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: user?.role == 'admin' ? Colors.orange.shade100 : Colors.blue.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                user?.role == 'admin' ? 'Administrador' : 'Cliente',
                style: TextStyle(
                  color: user?.role == 'admin' ? Colors.orange.shade800 : Colors.blue.shade800,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          if (authProvider.isBiometricsAvailable)
            SwitchListTile(
              secondary: const Icon(Icons.fingerprint),
              title: const Text('Acceso Biométrico'),
              subtitle: const Text('Iniciar sesión con huella o rostro'),
              value: authProvider.isBiometricEnabled,
              onChanged: (bool value) async {
                final success = await authProvider.toggleBiometrics(value);
                if (!success && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('No se pudo configurar la autenticación biométrica.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
            ),
          const Spacer(),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Cerrar Sesión', style: TextStyle(color: Colors.red)),
            onTap: () {
              Navigator.pop(context); // Cerrar drawer
              authProvider.logout();
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
