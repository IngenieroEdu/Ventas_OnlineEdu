import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:image_picker/image_picker.dart';
import '../../providers/catalog_provider.dart';
import '../../data/models/product_model.dart';
import '../../providers/auth_provider.dart';
import '../widgets/connectivity_banner.dart';
import '../widgets/product_image.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _imageUrlController = TextEditingController();
  String _selectedCategory = 'Electrónica';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _imageUrlController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  void _submitProductForm(CatalogProvider catalogProvider) {
    if (_formKey.currentState!.validate()) {
      final newProduct = Product(
        id: 'product_${const Uuid().v4()}',
        name: _nameController.text.trim(),
        description: _descController.text.trim(),
        price: double.parse(_priceController.text.trim()),
        stock: int.parse(_stockController.text.trim()),
        category: _selectedCategory,
        imageUrl: _imageUrlController.text.trim().isNotEmpty
            ? _imageUrlController.text.trim()
            : 'https://images.unsplash.com/photo-1526738549149-8e07eca6c147?auto=format&fit=crop&w=500&q=80',
        specifications: {
          'Marca': 'Genérico Premium',
          'Garantía': '12 meses',
          'Creado por': 'Administrador',
        },
      );

      catalogProvider.addProduct(newProduct);

      _nameController.clear();
      _descController.clear();
      _priceController.clear();
      _stockController.clear();
      _imageUrlController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nuevo producto agregado con éxito al catálogo.'),
          backgroundColor: Colors.green,
        ),
      );

      _tabController.animateTo(0);
    }
  }

  Future<void> _pickImage(BuildContext context) async {
    final picker = ImagePicker();
    
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        final theme = Theme.of(context);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Seleccionar Imagen de Producto',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                    child: Icon(Icons.camera_alt_outlined, color: theme.colorScheme.primary),
                  ),
                  title: const Text('Tomar Foto con Cámara'),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                    child: Icon(Icons.photo_library_outlined, color: theme.colorScheme.primary),
                  ),
                  title: const Text('Elegir de Galería'),
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source != null) {
      try {
        final XFile? pickedFile = await picker.pickImage(
          source: source,
          maxWidth: 1024,
          maxHeight: 1024,
          imageQuality: 85,
        );
        
        if (pickedFile != null) {
          setState(() {
            _imageUrlController.text = pickedFile.path;
          });
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al seleccionar la imagen: $e'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final catalogProvider = Provider.of<CatalogProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);

    final isAuthorized = authProvider.currentUser?.role == 'admin';

    if (!isAuthorized) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Acceso Restringido'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.gpp_bad_outlined,
                  size: 80,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 24),
                Text(
                  'Acceso Denegado',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'No tienes los permisos necesarios para acceder al Panel de Administración de esta tienda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Volver a la Tienda'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de Administración'),
        actions: [
          IconButton(
            icon: const Icon(Icons.restore_outlined),
            tooltip: 'Restablecer Catálogo',
            onPressed: () => _showResetConfirmationDialog(context, catalogProvider),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Gestionar Stock'),
            Tab(icon: Icon(Icons.add_box_outlined), text: 'Agregar Producto'),
          ],
        ),
      ),
      body: Column(
        children: [
          const ConnectivityBanner(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildInventoryManager(catalogProvider, theme),
                _buildAddProductForm(catalogProvider, theme),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryManager(CatalogProvider catalogProvider, ThemeData theme) {
    final products = catalogProvider.products;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Text(
            'Inventario del Catálogo (${products.length} productos en lista)',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              final isAgotado = product.stock <= 0;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: ProductImage(
                          imageUrl: product.imageUrl,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isAgotado ? 'Agotado (0 unidades)' : 'Stock: ${product.stock} unidades',
                              style: TextStyle(
                                color: isAgotado ? theme.colorScheme.error : Colors.green,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline, color: Colors.grey),
                            onPressed: () {
                              if (product.stock > 0) {
                                catalogProvider.updateStock(product.id, product.stock - 1);
                              }
                            },
                          ),
                          Text(
                            '${product.stock}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline, color: Colors.grey),
                            onPressed: () {
                              catalogProvider.updateStock(product.id, product.stock + 1);
                            },
                          ),
                          if (isAgotado)
                            IconButton(
                              icon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
                              tooltip: 'Eliminar Producto Agotado',
                              onPressed: () {
                                _showDeleteConfirmationDialog(context, catalogProvider, product);
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAddProductForm(CatalogProvider catalogProvider, ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Añadir Nuevo Producto al Catálogo',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nombre del Producto',
                prefixIcon: Icon(Icons.title_outlined),
              ),
              validator: (val) => val == null || val.isEmpty ? 'Por favor ingresa el nombre.' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Categoría',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: ['Electrónica', 'Ropa', 'Hogar', 'Deportes', 'Libros'].map((cat) {
                return DropdownMenuItem<String>(
                  value: cat,
                  child: Text(cat),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _selectedCategory = val;
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Precio (\$ USD)',
                prefixIcon: Icon(Icons.attach_money_outlined),
              ),
              validator: (val) {
                if (val == null || val.isEmpty) return 'Ingresa el precio.';
                if (double.tryParse(val) == null) return 'Ingresa un número válido.';
                if (double.parse(val) <= 0) return 'El precio debe ser mayor a 0.';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _stockController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Cantidad en Stock',
                prefixIcon: Icon(Icons.warehouse_outlined),
              ),
              validator: (val) {
                if (val == null || val.isEmpty) return 'Ingresa el stock.';
                if (int.tryParse(val) == null) return 'Ingresa un número entero.';
                if (int.parse(val) < 0) return 'El stock no puede ser negativo.';
                return null;
              },
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _imageUrlController,
                    decoration: InputDecoration(
                      labelText: 'URL o Ruta de la Imagen',
                      hintText: 'https://images.unsplash.com/... o ruta local',
                      prefixIcon: const Icon(Icons.image_outlined),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_imageUrlController.text.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.clear, size: 20),
                              onPressed: () {
                                _imageUrlController.clear();
                              },
                            ),
                          IconButton(
                            icon: const Icon(Icons.add_a_photo_outlined, size: 20),
                            tooltip: 'Seleccionar desde Celular',
                            onPressed: () => _pickImage(context),
                          ),
                          IconButton(
                            icon: const Icon(Icons.content_paste, size: 20),
                            tooltip: 'Pegar desde el Portapapeles',
                            onPressed: () async {
                              final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
                              if (clipboardData != null && clipboardData.text != null) {
                                _imageUrlController.text = clipboardData.text!;
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    validator: (val) => val == null || val.trim().isEmpty ? 'Por favor ingresa la URL o selecciona una imagen.' : null,
                  ),
                ),
                const SizedBox(width: 16),
                _buildImagePreview(theme),
              ],
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => _pickImage(context),
              icon: const Icon(Icons.add_a_photo_outlined, size: 18),
              label: const Text('Subir Imagen desde el Celular (Cámara / Galería)'),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Descripción del Producto',
                prefixIcon: Icon(Icons.description_outlined),
                alignLabelWithHint: true,
              ),
              validator: (val) => val == null || val.isEmpty ? 'Ingresa una descripción.' : null,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _submitProductForm(catalogProvider),
                child: const Text('Agregar Producto al Catálogo'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmationDialog(BuildContext context, CatalogProvider catalogProvider, Product product) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Eliminar Producto'),
          content: Text('¿Estás seguro de que deseas eliminar "${product.name}" del catálogo permanentemente? Esta acción no se puede deshacer.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                catalogProvider.deleteProduct(product.id);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('"${product.name}" ha sido eliminado del catálogo.'),
                    backgroundColor: Colors.red,
                  ),
                );
              },
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );
  }

  void _showResetConfirmationDialog(BuildContext context, CatalogProvider catalogProvider) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Restablecer Catálogo'),
          content: const Text(
            '¿Estás seguro de que deseas restablecer el catálogo de productos a su estado original?\n\n'
            'Esta acción eliminará todos los cambios realizados y restaurará las imágenes predeterminadas.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(context); // Close dialog
                
                // Show loading indicator
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => const Center(
                    child: CircularProgressIndicator(),
                  ),
                );
                
                await catalogProvider.resetCatalog();
                
                if (context.mounted) {
                  Navigator.pop(context); // Close loading indicator
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Catálogo restablecido con éxito.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              child: const Text('Restablecer'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildImagePreview(ThemeData theme) {
    final url = _imageUrlController.text.trim();
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: ProductImage(
          imageUrl: url,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return url.isEmpty
                ? Icon(Icons.image_outlined, color: Colors.grey.shade400, size: 32)
                : Container(
                    color: Colors.red.shade50,
                    child: const Icon(Icons.broken_image_outlined, color: Colors.red, size: 32),
                  );
          },
        ),
      ),
    );
  }
}
