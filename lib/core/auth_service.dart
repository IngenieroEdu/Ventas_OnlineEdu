import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/user_model.dart';
import 'connection_service.dart';

class AuthService {
  static final AuthService instance = AuthService._internal();
  AuthService._internal();

  ConnectionService? _connectionService;

  void init(ConnectionService connectionService) {
    _connectionService = connectionService;
    _initDefaultUsers();
  }

  static const String _usersKey = 'cached_users';

  // Default pre-populated users
  final List<User> _defaultUsers = [
    User(
      id: 'admin_1',
      fullName: 'Administrador E-Commerce',
      email: 'admin@ecommerce.com',
      role: 'admin',
      isVerified: true,
    ),
    User(
      id: 'customer_1',
      fullName: 'Juan Pérez',
      email: 'customer@ecommerce.com',
      role: 'customer',
      isVerified: true,
    ),
    User(
      id: 'unverified_1',
      fullName: 'María López (Pendiente)',
      email: 'unverified@ecommerce.com',
      role: 'customer',
      isVerified: false,
    ),
  ];

  Future<void> _initDefaultUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final usersJson = prefs.getString(_usersKey);
    if (usersJson == null) {
      final List<Map<String, dynamic>> list = _defaultUsers.map((u) => u.toJson()).toList();
      await prefs.setString(_usersKey, jsonEncode(list));
    }
  }

  Future<List<User>> _loadUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final usersJson = prefs.getString(_usersKey);
    if (usersJson == null) return _defaultUsers;
    try {
      final List<dynamic> decoded = jsonDecode(usersJson);
      return decoded.map((u) => User.fromJson(u as Map<String, dynamic>)).toList();
    } catch (_) {
      return _defaultUsers;
    }
  }

  Future<void> _saveUsers(List<User> users) async {
    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> list = users.map((u) => u.toJson()).toList();
    await prefs.setString(_usersKey, jsonEncode(list));
  }

  // Check internet connection
  void _checkConnection() {
    if (_connectionService != null && !_connectionService!.isOnline) {
      throw const SocketException('Sin conexión a internet. Verifica tu red e intenta de nuevo.');
    }
  }

  // POST /api/auth/login
  Future<Map<String, dynamic>> login(String email, String password) async {
    _checkConnection();

    // Simular retraso de red
    await Future.delayed(const Duration(milliseconds: 1200));

    final users = await _loadUsers();
    final emailLower = email.trim().toLowerCase();

    User? user;
    try {
      user = users.firstWhere((u) => u.email.toLowerCase() == emailLower);
    } catch (_) {
      // Usuario no encontrado -> 401 Unauthorized
      throw const AuthException('Correo o contraseña incorrectos. Intenta de nuevo.', statusCode: 401);
    }

    if (user.isLocked) {
      throw const AuthException(
        'Tu cuenta ha sido bloqueada por seguridad. Recupera tu acceso desde la opción \'Olvidé mi contraseña\'.',
        statusCode: 423,
      );
    }

    // Validación de contraseña simulada
    // En este backend simulado, las contraseñas válidas son:
    // - admin@ecommerce.com -> Admin123!
    // - customer@ecommerce.com -> Customer123!
    // - unverified@ecommerce.com -> User123!
    // - Para cuentas registradas dinámicamente, la contraseña guardada en el registro
    //   (por simplicidad guardamos y comparamos texto plano o un hash simple simulado)
    final prefs = await SharedPreferences.getInstance();
    final String? storedPassword = prefs.getString('pass_${user.email}');
    final String expectedPassword = storedPassword ?? (
        user.email == 'admin@ecommerce.com' ? 'Admin123!' :
        user.email == 'customer@ecommerce.com' ? 'Customer123!' : 'User123!'
    );

    if (password != expectedPassword) {
      // Contraseña incorrecta
      final updatedAttempts = user.failedLoginAttempts + 1;
      final isNowLocked = updatedAttempts >= 5;
      
      final updatedUser = user.copyWith(
        failedLoginAttempts: updatedAttempts,
        isLocked: isNowLocked,
      );
      
      final index = users.indexWhere((u) => u.id == updatedUser.id);
      if (index != -1) {
        users[index] = updatedUser;
        await _saveUsers(users);
      }

      if (isNowLocked) {
        throw const AuthException(
          'Tu cuenta ha sido bloqueada por seguridad. Recupera tu acceso desde la opción \'Olvidé mi contraseña\'.',
          statusCode: 423,
        );
      } else {
        throw const AuthException('Correo o contraseña incorrectos. Intenta de nuevo.', statusCode: 401);
      }
    }

    if (!user.isVerified) {
      throw const AuthException(
        'Por favor, verifica tu cuenta utilizando el correo de confirmación enviado a tu bandeja de entrada.',
        statusCode: 403,
      );
    }

    // Resetear intentos fallidos tras login exitoso
    if (user.failedLoginAttempts > 0) {
      final updatedUser = user.copyWith(failedLoginAttempts: 0);
      final index = users.indexWhere((u) => u.id == updatedUser.id);
      if (index != -1) {
        users[index] = updatedUser;
        await _saveUsers(users);
      }
      user = updatedUser;
    }

    // Generar tokens JWT simulados
    final accessToken = 'mock-access-token-jwt-${user.id}-${DateTime.now().millisecondsSinceEpoch}';
    final refreshToken = 'mock-refresh-token-jwt-${user.id}-${DateTime.now().millisecondsSinceEpoch}';

    return {
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'user': user,
    };
  }

  // POST /api/auth/register
  Future<void> register(String fullName, String email, String password) async {
    _checkConnection();

    // Simular retraso de red
    await Future.delayed(const Duration(milliseconds: 1500));

    final users = await _loadUsers();
    final emailLower = email.trim().toLowerCase();

    final exists = users.any((u) => u.email.toLowerCase() == emailLower);
    if (exists) {
      // 409 Conflict
      throw const AuthException(
        'Este correo electrónico ya está registrado. ¿Deseas iniciar sesión?',
        statusCode: 409,
      );
    }

    // Crear nuevo usuario pendiente de verificación
    final newUser = User(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      fullName: fullName.trim(),
      email: emailLower,
      role: 'customer',
      isVerified: false,
    );

    users.add(newUser);
    await _saveUsers(users);

    // Guardar contraseña de forma simulada
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pass_$emailLower', password);

    // Simular el envío de correo de verificación
    // (Simulamos un 5% de probabilidad de error de envío para el flujo FA-05)
    final bool emailSendSuccess = DateTime.now().millisecond % 20 != 0;
    if (!emailSendSuccess) {
      throw const AuthException(
        'Tu cuenta fue creada, pero no pudimos enviar el correo de verificación. Puedes solicitar un reenvío desde tu perfil.',
        statusCode: 201, // Created but service notification error
      );
    }
  }

  // Social Login Mock
  Future<Map<String, dynamic>> socialLogin(String provider, String name, String email) async {
    _checkConnection();

    await Future.delayed(const Duration(milliseconds: 1000));

    final users = await _loadUsers();
    final emailLower = email.trim().toLowerCase();

    User? user;
    final index = users.indexWhere((u) => u.email.toLowerCase() == emailLower);

    if (index != -1) {
      user = users[index];
      // Si existía pero no por este provider, lo vinculamos
      if (user.provider != provider) {
        user = user.copyWith(provider: provider, isVerified: true);
        users[index] = user;
        await _saveUsers(users);
      }
    } else {
      // Crear nuevo usuario autenticado socialmente (verificado de inmediato)
      user = User(
        id: '${provider}_${DateTime.now().millisecondsSinceEpoch}',
        fullName: name,
        email: emailLower,
        role: 'customer',
        isVerified: true,
        provider: provider,
      );
      users.add(user);
      await _saveUsers(users);
    }

    final accessToken = 'mock-social-access-token-jwt-${user.id}';
    final refreshToken = 'mock-social-refresh-token-jwt-${user.id}';

    return {
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'user': user,
    };
  }

  // Simulación para verificar cuenta (usado en la interfaz para simular el enlace de verificación)
  Future<void> simulateVerification(String email) async {
    final users = await _loadUsers();
    final emailLower = email.trim().toLowerCase();
    final index = users.indexWhere((u) => u.email.toLowerCase() == emailLower);

    if (index != -1) {
      users[index] = users[index].copyWith(isVerified: true);
      await _saveUsers(users);
    } else {
      throw const AuthException('Usuario no encontrado para verificación.');
    }
  }

  // Desbloquear cuenta (para recuperar contraseña)
  Future<void> unlockAccount(String email) async {
    final users = await _loadUsers();
    final emailLower = email.trim().toLowerCase();
    final index = users.indexWhere((u) => u.email.toLowerCase() == emailLower);

    if (index != -1) {
      users[index] = users[index].copyWith(isLocked: false, failedLoginAttempts: 0);
      await _saveUsers(users);
    }
  }
}

class AuthException implements Exception {
  final String message;
  final int statusCode;

  const AuthException(this.message, {this.statusCode = 400});

  @override
  String toString() => message;
}

class SocketException implements Exception {
  final String message;
  const SocketException(this.message);

  @override
  String toString() => message;
}
