import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/user_model.dart';
import '../core/auth_service.dart';
import '../core/secure_storage_service.dart';
import '../core/biometric_service.dart';
import '../core/connection_service.dart';

class AuthProvider extends ChangeNotifier {
  User? _currentUser;
  bool _isLoading = false;
  String? _authError;
  bool _isBiometricEnabled = false;
  bool _isBiometricsAvailable = false;

  User? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get authError => _authError;
  bool get isBiometricEnabled => _isBiometricEnabled;
  bool get isBiometricsAvailable => _isBiometricsAvailable;

  final _secureStorage = SecureStorageService.instance;
  final _biometricService = BiometricService.instance;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    _isBiometricsAvailable = await _biometricService.isBiometricsAvailable();
    notifyListeners();
  }

  // Se llama en main.dart después de que ConnectionService esté listo
  void initializeService(ConnectionService connection) {
    AuthService.instance.init(connection);
    checkSavedSession();
  }

  Future<void> checkSavedSession() async {
    _isLoading = true;
    notifyListeners();

    try {
      final token = await _secureStorage.read('access_token');
      final prefs = await SharedPreferences.getInstance();
      _isBiometricEnabled = prefs.getBool('biometrics_enabled') ?? false;

      if (token != null) {
        final userJson = prefs.getString('current_user_profile');
        if (userJson != null) {
          final userMap = jsonDecode(userJson) as Map<String, dynamic>;
          final cachedUser = User.fromJson(userMap);
          
          // Recargar el usuario del "backend" para obtener su estado actual (ej. si fue bloqueado o verificado)
          final users = await _getBackendUsers();
          try {
            final freshUser = users.firstWhere((u) => u.id == cachedUser.id);
            if (!freshUser.isLocked && freshUser.isVerified) {
              _currentUser = freshUser;
            } else {
              // Si la cuenta se bloqueó o no está verificada, invalidamos la sesión
              await logout();
            }
          } catch (_) {
            _currentUser = cachedUser;
          }
        }
      }
    } catch (_) {
      _currentUser = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<List<User>> _getBackendUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final usersJson = prefs.getString('cached_users');
    if (usersJson == null) return [];
    try {
      final List<dynamic> decoded = jsonDecode(usersJson);
      return decoded.map((u) => User.fromJson(u as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _authError = null;
    notifyListeners();

    try {
      final response = await AuthService.instance.login(email, password);
      
      final User user = response['user'] as User;
      final String accessToken = response['accessToken'] as String;
      final String refreshToken = response['refreshToken'] as String;

      await _secureStorage.write('access_token', accessToken);
      await _secureStorage.write('refresh_token', refreshToken);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('current_user_profile', jsonEncode(user.toJson()));

      _currentUser = user;
      _authError = null;
      return true;
    } on AuthException catch (e) {
      _authError = e.message;
      rethrow;
    } on SocketException catch (e) {
      _authError = e.message;
      rethrow;
    } catch (e) {
      _authError = 'Ocurrió un error inesperado. Intenta de nuevo.';
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> register(String fullName, String email, String password) async {
    _isLoading = true;
    _authError = null;
    notifyListeners();

    try {
      await AuthService.instance.register(fullName, email, password);
    } on AuthException catch (e) {
      _authError = e.message;
      rethrow;
    } on SocketException catch (e) {
      _authError = e.message;
      rethrow;
    } catch (e) {
      _authError = 'Error al registrar el usuario.';
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> socialLogin(String provider) async {
    _isLoading = true;
    _authError = null;
    notifyListeners();

    try {
      // Simular selección de cuenta
      final String name = provider == 'google' ? 'Google User' : 'Apple User';
      final String email = provider == 'google' ? 'google.user@gmail.com' : 'apple.user@icloud.com';

      final response = await AuthService.instance.socialLogin(provider, name, email);
      
      final User user = response['user'] as User;
      final String accessToken = response['accessToken'] as String;
      final String refreshToken = response['refreshToken'] as String;

      await _secureStorage.write('access_token', accessToken);
      await _secureStorage.write('refresh_token', refreshToken);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('current_user_profile', jsonEncode(user.toJson()));

      _currentUser = user;
      return true;
    } on SocketException catch (e) {
      _authError = e.message;
      rethrow;
    } catch (e) {
      _authError = 'Error al iniciar sesión con $provider.';
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> verifyEmail(String email) async {
    _isLoading = true;
    notifyListeners();
    try {
      await AuthService.instance.simulateVerification(email);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> recoverPassword(String email) async {
    _isLoading = true;
    notifyListeners();
    try {
      await AuthService.instance.unlockAccount(email);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _secureStorage.clearAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('current_user_profile');
    _currentUser = null;
    notifyListeners();
  }

  Future<bool> toggleBiometrics(bool enabled) async {
    if (enabled) {
      // Para activar, requerimos autenticar una vez primero
      final authenticated = await _biometricService.authenticate(
        reason: 'Confirma tu identidad para activar el inicio de sesión biométrico.',
      );
      if (authenticated) {
        _isBiometricEnabled = true;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('biometrics_enabled', true);
        notifyListeners();
        return true;
      }
      return false;
    } else {
      _isBiometricEnabled = false;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('biometrics_enabled', false);
      notifyListeners();
      return true;
    }
  }

  Future<bool> attemptBiometricLogin() async {
    if (!_isBiometricEnabled || !_isBiometricsAvailable) return false;

    final authenticated = await _biometricService.authenticate(
      reason: 'Inicia sesión de forma rápida y segura.',
    );

    if (authenticated) {
      _isLoading = true;
      notifyListeners();

      try {
        final prefs = await SharedPreferences.getInstance();
        final userJson = prefs.getString('current_user_profile');
        
        if (userJson != null) {
          final userMap = jsonDecode(userJson) as Map<String, dynamic>;
          final user = User.fromJson(userMap);
          
          // Validar contra base de datos simulada que la cuenta no se haya bloqueado
          final users = await _getBackendUsers();
          final freshUser = users.firstWhere((u) => u.id == user.id);
          
          if (freshUser.isLocked) {
            _authError = 'Tu cuenta ha sido bloqueada. Inicia sesión con contraseña para ver detalles.';
            _isLoading = false;
            notifyListeners();
            return false;
          }

          _currentUser = freshUser;
          _authError = null;
          return true;
        }
      } catch (_) {
        _authError = 'Error al recuperar la sesión biométrica. Usa tu contraseña.';
      } finally {
        _isLoading = false;
        notifyListeners();
      }
    }
    return false;
  }
}
