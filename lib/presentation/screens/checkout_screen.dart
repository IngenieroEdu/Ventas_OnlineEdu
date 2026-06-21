import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/checkout_provider.dart';
import '../../core/theme.dart';
import '../widgets/connectivity_banner.dart';
import 'order_success_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final String _shippingAddress = 'Av. de la Constitución 456, Buenos Aires, ARG';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CheckoutProvider>(context, listen: false).resetCheckout();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cartProvider = Provider.of<CartProvider>(context);
    final catalogProvider = Provider.of<CatalogProvider>(context);
    final checkoutProvider = Provider.of<CheckoutProvider>(context);

    if (checkoutProvider.state == CheckoutState.success) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const OrderSuccessScreen()),
        );
      });
    }

    return WillPopScope(
      onWillPop: () async {
        return await _confirmCancelCheckout(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Checkout'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              if (await _confirmCancelCheckout(context)) {
                if (mounted) Navigator.pop(context);
              }
            },
          ),
        ),
        body: Column(
          children: [
            const ConnectivityBanner(),

            // Simulador de Error de Pago
            Container(
              color: theme.colorScheme.primary.withOpacity(0.05),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.payment_outlined, size: 16, color: Colors.grey),
                      SizedBox(width: 8),
                      Text('Simulación de Pago:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Row(
                    children: [
                      const Text('Simular Error', style: TextStyle(fontSize: 11)),
                      const SizedBox(width: 4),
                      SizedBox(
                        height: 28,
                        child: Switch(
                          value: checkoutProvider.simulatePaymentError,
                          activeColor: theme.colorScheme.error,
                          onChanged: (val) {
                            checkoutProvider.toggleSimulatePaymentError(val);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Expanded(
              child: checkoutProvider.state == CheckoutState.processingPayment ||
                      checkoutProvider.state == CheckoutState.stockVerification
                  ? _buildProcessingView(checkoutProvider.state)
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Resumen de Envío
                          Text(
                            'Dirección de Envío',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Row(
                                children: [
                                  Icon(Icons.location_on_outlined, color: theme.colorScheme.primary),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      _shippingAddress,
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // 2. Método de Pago (UC-11)
                          Text(
                            'Seleccionar Método de Pago',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          _buildPaymentMethodTile(
                            context,
                            method: PaymentMethod.googlePay,
                            title: 'Google Pay',
                            icon: Icons.android_outlined,
                            color: Colors.green.shade700,
                            selected: checkoutProvider.selectedMethod == PaymentMethod.googlePay,
                          ),
                          const SizedBox(height: 24),

                          // 3. Resumen de Compra
                          Text(
                            'Resumen de Pedido',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('Artículos (${cartProvider.totalItems})'),
                                      Text('\$${cartProvider.subtotal.toStringAsFixed(2)}'),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  const Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('Envío'),
                                      Text('Gratis', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                  const Divider(height: 24),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Total a Pagar',
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                      ),
                                      Text(
                                        '\$${cartProvider.total.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Mensajes de Error (UC-19)
                          if (checkoutProvider.state == CheckoutState.error && checkoutProvider.errorMessage != null)
                            Container(
                              padding: const EdgeInsets.all(12),
                              margin: const EdgeInsets.only(bottom: 24),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.error.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: theme.colorScheme.error.withOpacity(0.3)),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.error_outline, color: theme.colorScheme.error),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      checkoutProvider.errorMessage!,
                                      style: TextStyle(color: theme.colorScheme.error, fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
        bottomNavigationBar: checkoutProvider.state == CheckoutState.processingPayment ||
                checkoutProvider.state == CheckoutState.stockVerification
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: checkoutProvider.selectedMethod == PaymentMethod.none
                          ? null
                          : () => _showSimulatedPaymentSheet(
                                context,
                                cartProvider,
                                catalogProvider,
                                checkoutProvider,
                              ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: checkoutProvider.selectedMethod == PaymentMethod.googlePay
                            ? Colors.green.shade800
                            : theme.colorScheme.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(
                        checkoutProvider.selectedMethod == PaymentMethod.googlePay
                            ? 'Pagar con Google Pay'
                            : 'Selecciona método de pago',
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildPaymentMethodTile(
    BuildContext context, {
    required PaymentMethod method,
    required String title,
    required IconData icon,
    required Color color,
    required bool selected,
  }) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () {
        Provider.of<CheckoutProvider>(context, listen: false).selectPaymentMethod(method);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(
            color: selected ? theme.colorScheme.primary : theme.dividerColor.withOpacity(0.2),
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
          color: selected ? theme.colorScheme.primary.withOpacity(0.04) : null,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
            Radio<PaymentMethod>(
              value: method,
              groupValue: Provider.of<CheckoutProvider>(context).selectedMethod,
              activeColor: theme.colorScheme.primary,
              onChanged: (val) {
                if (val != null) {
                  Provider.of<CheckoutProvider>(context, listen: false).selectPaymentMethod(val);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProcessingView(CheckoutState state) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 24),
          Text(
            state == CheckoutState.stockVerification
                ? 'Verificando inventario...'
                : 'Procesando pago seguro...',
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
          ),
          const SizedBox(height: 8),
          const Text(
            'Por favor, no cierres la aplicación',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmCancelCheckout(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cancelar pago?'),
        content: const Text('¿Estás seguro de que deseas salir del checkout? Tus artículos se mantendrán en el carrito.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No, continuar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Sí, salir'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showSimulatedPaymentSheet(
    BuildContext context,
    CartProvider cartProvider,
    CatalogProvider catalogProvider,
    CheckoutProvider checkoutProvider,
  ) {
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.circular(28),
            ),
          ),
          padding: const EdgeInsets.all(24),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Icon(
                      Icons.android_outlined,
                      color: Colors.green.shade700,
                      size: 28,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Google Pay',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Comercio: E-Commerce Hub',
                  style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6), fontSize: 13),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total a cargar:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    Text(
                      '\$${cartProvider.total.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ],
                ),
                const Divider(height: 32),
                const Text('Tarjeta de Pago:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.credit_card_outlined, size: 36),
                  title: const Text('Visa Débito (•••• 9876)'),
                  subtitle: const Text('Vence 12/30'),
                  trailing: Icon(Icons.chevron_right_outlined, color: theme.dividerColor),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      checkoutProvider.processPayment(
                        cartProvider: cartProvider,
                        catalogProvider: catalogProvider,
                        shippingAddress: _shippingAddress,
                      );
                    },
                    icon: const Icon(Icons.fingerprint),
                    label: const Text('Confirmar con Huella'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      backgroundColor: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
