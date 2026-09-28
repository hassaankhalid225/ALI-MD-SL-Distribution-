import 'dart:async';
import 'dart:developer' as dev;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/isar_service.dart';
import 'api_client.dart';

class NetworkMonitor extends StateNotifier<bool> {
  final ApiClient _apiClient;
  Timer? _timer;
  bool _isChecking = false;

  NetworkMonitor(this._apiClient) : super(true) {
    _startPeriodicCheck();
    checkConnection();
  }

  void _startPeriodicCheck() {
    _timer?.cancel();
    // Poll the backend health endpoint every 10 seconds
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      checkConnection();
    });
  }

  /// Actively checks server connectivity and returns true if online
  Future<bool> checkConnection() async {
    if (_isChecking) return state;
    _isChecking = true;
    try {
      final healthy = await _apiClient.checkHealth();
      if (mounted) {
        state = healthy;
      }
      return healthy;
    } catch (e) {
      dev.log('NetworkMonitor check failed: $e', name: 'NetworkMonitor');
      if (mounted) {
        state = false;
      }
      return false;
    } finally {
      _isChecking = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final networkMonitorProvider = StateNotifierProvider<NetworkMonitor, bool>((ref) {
  final apiClient = ref.watch(dbServiceProvider).apiClient;
  return NetworkMonitor(apiClient);
});
