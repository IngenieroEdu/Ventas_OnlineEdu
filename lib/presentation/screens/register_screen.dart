import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/auth_service.dart';
import '../widgets/connectivity_banner.dart';

class RegisterScreen extends StatefulWidget {
  final VoidCallback onThemeToggle;
  final bool isDarkTheme;

  const RegisterScreen({
    super.key,
    required this.onThemeToggle,
    required this.isDarkTheme,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _localLoading = false;

  // Estado del flujo de éxito/verificación
  bool _registrationSuccess = false;
  bool _emailSendError = false;
  String _registeredEmail = '';

  // Validaciones en tiempo real de contraseña
  bool _hasMinLength = false;
  bool _hasUppercase = false;
  bool _hasNumber = false;
  bool _hasSpecialChar = false;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_validatePasswordRealTime);
  }

  @override
  void dispose() {
    _passwordController.removeListener(_validatePasswordRealTime);
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _validatePasswordRealTime() {
    final val = _passwordController.text;
    setState(() {
      _hasMinLength = val.length >= 8;
      _hasUppercase = val.contains(RegExp(r'[A-Z]'));
      _hasNumber = val.contains(RegExp(r'[0-9]'));
      _hasSpecialChar = val.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'));
    });
  }

  bool _isPasswordPolicyMet() {
    return _hasMinLength && _hasUppercase && _hasNumber && _hasSpecialChar;
  }

  Future<void> _handleRegister() async {
    // Validar en el cliente (todos los campos obligatorios)
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      _showErrorSnackBar('Todos los campos son obligatorios.');
      return;
    }

    // Email regex validation
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(email)) {
      _showErrorSnackBar('Ingresa un correo electrónico con formato válido.');
      return;
    }

    // Password strength check
    if (!_isPasswordPolicyMet()) {
      _showErrorSnackBar('La contraseña debe cumplir con todos los requisitos de seguridad.');
      return;
    }

    // Passwords match check
    if (password != confirmPassword) {
      _showErrorSnackBar('Las contraseñas no coinciden.');
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _localLoading = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    try {
      await authProvider.register(name, email, password);
      
      // Registro exitoso!
      setState(() {
        _registrationSuccess = true;
        _emailSendError = false;
        _registeredEmail = email;
      });
    } on AuthException catch (e) {
      if (e.statusCode == 201) {
        // FA-05: Error de envío de correo de verificación (pero usuario creado)
        setState(() {
          _registrationSuccess = true;
          _emailSendError = true;
          _registeredEmail = email;
        });
      } else if (e.statusCode == 409) {
        // FA-02: Correo ya registrado
        _showConflictDialog(email);
      } else {
        _showErrorSnackBar(e.message);
      }
    } on SocketException catch (e) {
      // FA-03: Sin conexión a internet
      _showErrorSnackBar(e.message);
    } catch (_) {
      _showErrorSnackBar('Ocurrió un error inesperado en el registro.');
    } finally {
      if (mounted) {
        setState(() => _localLoading = false);
      }
    }
  }

  Future<void> _handleSocialRegister(String provider) async {
    setState(() => _localLoading = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    try {
      final success = await authProvider.socialLogin(provider);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cuenta creada y sesión iniciada con $provider.'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context); // Volver al flujo principal de home
      }
    } on SocketException catch (e) {
      _showErrorSnackBar(e.message);
    } catch (_) {
      _showErrorSnackBar('Error de registro con el proveedor $provider.');
    } finally {
      if (mounted) {
        setState(() => _localLoading = false);
      }
    }
  }

  Future<void> _simulateEmailVerification() async {
    setState(() => _localLoading = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    try {
      await authProvider.verifyEmail(_registeredEmail);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Correo verificado con éxito! Ahora puedes iniciar sesión.'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context); // Volver a la pantalla de login
      }
    } catch (_) {
      _showErrorSnackBar('Error al verificar la cuenta.');
    } finally {
      if (mounted) {
        setState(() => _localLoading = false);
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // FA-02: Correo ya registrado
  void _showConflictDialog(String email) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Correo ya registrado'),
          content: Text(
            'El correo electrónico "$email" ya se encuentra registrado en el sistema. ¿Deseas iniciar sesión en su lugar?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // Cerrar diálogo
                Navigator.pop(context); // Regresar a LoginScreen
              },
              child: const Text('Iniciar Sesión'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = widget.isDarkTheme;

    // Gradiente premium
    final backgroundGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [const Color(0xFF0F172A), const Color(0xFF1F1235), const Color(0xFF0F172A)]
          : [const Color(0xFFF3F4F6), const Color(0xFFFAE8FF), const Color(0xFFF3F4F6)],
    );

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              const ConnectivityBanner(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: _registrationSuccess
                          ? _buildVerificationView(theme)
                          : _buildRegisterForm(theme, isDark),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Vista de éxito / Verificación de correo
  Widget _buildVerificationView(ThemeData theme) {
    return Card(
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _emailSendError
                    ? theme.colorScheme.error.withOpacity(0.1)
                    : theme.colorScheme.secondary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _emailSendError ? Icons.warning_amber_rounded : Icons.mark_email_read_outlined,
                size: 64,
                color: _emailSendError ? theme.colorScheme.error : theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _emailSendError ? 'Registro parcial' : '¡Registro exitoso!',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              _emailSendError
                  ? 'Tu cuenta fue creada, pero no pudimos enviar el correo de verificación. Puedes solicitar un reenvío desde tu perfil.'
                  : 'Te hemos enviado un correo de verificación a "$_registeredEmail". Por favor, revisa tu bandeja de entrada para activar tu cuenta.',
              style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.8), fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),

            // Acción para simular la verificación de correo
            ElevatedButton.icon(
              onPressed: _localLoading ? null : _simulateEmailVerification,
              icon: const Icon(Icons.verified_outlined),
              label: const Text('Simular Verificación de Correo'),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.secondary,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                Navigator.pop(context); // Regresa a la pantalla de login sin simular (pendiente de verificar)
              },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              child: const Text('Volver al Login'),
            ),
          ],
        ),
      ),
    );
  }

  // Vista del formulario de registro
  Widget _buildRegisterForm(ThemeData theme, bool isDark) {
    return Card(
      elevation: isDark ? 8 : 2,
      shadowColor: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Text(
                    'Crear Cuenta',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Campo Nombre Completo
              TextFormField(
                controller: _nameController,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nombre Completo',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Ingresa tu nombre completo' : null,
              ),
              const SizedBox(height: 16),

              // Campo Correo
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Correo Electrónico',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Ingresa tu correo';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Campo Contraseña
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                validator: (val) => val == null || val.isEmpty ? 'Ingresa la contraseña' : null,
              ),
              const SizedBox(height: 8),

              // Requisitos de contraseña interactivos
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('La contraseña debe cumplir con:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    _buildRequirementRow('Mínimo 8 caracteres', _hasMinLength, theme),
                    _buildRequirementRow('Al menos una mayúscula', _hasUppercase, theme),
                    _buildRequirementRow('Al menos un número', _hasNumber, theme),
                    _buildRequirementRow('Al menos un carácter especial (!@#\$%^&*)', _hasSpecialChar, theme),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Campo Confirmar Contraseña
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: _obscureConfirmPassword,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _handleRegister(),
                decoration: InputDecoration(
                  labelText: 'Confirmar Contraseña',
                  prefixIcon: const Icon(Icons.lock_reset_outlined),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureConfirmPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Confirma tu contraseña';
                  if (val != _passwordController.text) return 'Las contraseñas no coinciden';
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Botón Registrarse
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _localLoading ? null : _handleRegister,
                  child: _localLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text('Registrarse'),
                ),
              ),
              const SizedBox(height: 20),

              // Registro Social
              const Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('O regístrate con', style: TextStyle(fontSize: 11)),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _localLoading ? null : () => _handleSocialRegister('google'),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.g_mobiledata, size: 28),
                          SizedBox(width: 4),
                          Text('Google', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _localLoading ? null : () => _handleSocialRegister('apple'),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.apple, size: 18),
                          SizedBox(width: 6),
                          Text('Apple', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRequirementRow(String text, bool isMet, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3.0),
      child: Row(
        children: [
          Icon(
            isMet ? Icons.check_circle : Icons.circle_outlined,
            color: isMet ? Colors.green : theme.textTheme.bodyMedium?.color?.withOpacity(0.3),
            size: 14,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              color: isMet ? Colors.green : theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }
}
