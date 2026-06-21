import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

class ConnectionService extends ChangeNotifier {
  bool _isOnline = true;
  bool get isOnline => _isOnline;

  // Permite simular pérdida de conexión manualmente en la UI para pruebas
  bool _simulatedOffline = false;
  bool get simulatedOffline => _simulatedOffline;

  late final StreamSubscription<List<ConnectivityResult>> _subscription;

  ConnectionService() {
    _initConnectivity();
    _subscription = Connectivity().onConnectivityChanged.listen(_updateConnectionStatus);
  }

  Future<void> _initConnectivity() async {
    try {
      final result = await Connectivity().checkConnectivity();
      _updateConnectionStatus(result);
    } catch (_) {
      _isOnline = true;
      notifyListeners();
    }
  }

  void _updateConnectionStatus(List<ConnectivityResult> results) {
    final hasConnection = results.any((result) => result != ConnectivityResult.none);
    _isOnline = hasConnection && !_simulatedOffline;
    notifyListeners();
  }

  void toggleSimulateOffline(bool simulate) {
    _simulatedOffline = simulate;
    if (simulate) {
      _isOnline = false;
    } else {
      _initConnectivity();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
