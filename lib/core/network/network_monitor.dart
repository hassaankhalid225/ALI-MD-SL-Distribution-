import 'dart:async';
import 'dart:developer' as dev;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/isar_service.dart';
import 'api_client.dart';

class NetworkMonitor extends StateNotifier<bool> {
  final ApiClient _apiClient;
  Timer? _timer;
  bool _isChecking = false;
  DateTime? _lastOnlineAt;

  /// A check this recent counts as proof the server is reachable, so actions
  /// such as a sale do not wait for one more round trip to the server.
  static const recentCheck = Duration(seconds: 15);

  NetworkMonitor(this._apiClient) : super(true) {
    _startPeriodicCheck();
    checkConnection();
  }

  void _startPeriodicCheck() {
    _timer?.cancel();
    // Poll the backend health endpoint every 10 seconds
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      checkConnection(force: true);
    });
  }

  /// Checks server connectivity and returns true if online. Unless [force] is
  /// set, a successful check from the last few seconds is reused.
  Future<bool> checkConnection({bool force = false}) async {
    final last = _lastOnlineAt;
    if (!force && state && last != null && DateTime.now().difference(last) < recentCheck) {
      return true;
    }
    if (_isChecking) return state;
    _isChecking = true;
    try {
      final healthy = await _apiClient.checkHealth();
      _lastOnlineAt = healthy ? DateTime.now() : null;
      if (mounted) {
        state = healthy;
      }
      return healthy;
    } catch (e) {
      dev.log('NetworkMonitor check failed: $e', name: 'NetworkMonitor');
      _lastOnlineAt = null;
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
