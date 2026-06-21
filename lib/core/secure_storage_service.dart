import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SecureStorageService {
  static final SecureStorageService instance = SecureStorageService._internal();
  SecureStorageService._internal();

  final _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  // Fallback in-memory and SharedPreferences storage if secure storage fails
  final Map<String, String> _memoryCache = {};

  Future<void> write(String key, String value) async {
    try {
      await _secureStorage.write(key: key, value: value);
    } catch (e) {
      // Fallback
      _memoryCache[key] = value;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('fallback_secure_$key', value);
    }
  }

  Future<String?> read(String key) async {
    try {
      return await _secureStorage.read(key: key);
    } catch (e) {
      // Fallback
      if (_memoryCache.containsKey(key)) {
        return _memoryCache[key];
      }
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('fallback_secure_$key');
    }
  }

  Future<void> delete(String key) async {
    try {
      await _secureStorage.delete(key: key);
    } catch (e) {
      // Fallback
      _memoryCache.remove(key);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('fallback_secure_$key');
    }
  }

  Future<void> clearAll() async {
    try {
      await _secureStorage.deleteAll();
    } catch (e) {
      // Fallback
      _memoryCache.clear();
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys().where((k) => k.startsWith('fallback_secure_'));
      for (final k in keys) {
        await prefs.remove(k);
      }
    }
  }
}
