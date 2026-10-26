import 'dart:convert';
import 'dart:developer' as dev;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/network/api_client.dart';
import '../../data/models/user_model.dart';
import '../../../product/presentation/controllers/product_controller.dart';
import '../../../product/presentation/controllers/category_controller.dart';
import '../../../client/presentation/controllers/client_controller.dart';
import '../../../billing/presentation/controllers/invoice_history_controller.dart';

class AuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final UserModel? user;
  final String? errorMessage;
  final bool isInitialized;

  const AuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.user,
    this.errorMessage,
    this.isInitialized = false,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    UserModel? user,
    String? errorMessage,
    bool? isInitialized,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      errorMessage: errorMessage,
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  final Ref? _ref;
  final ApiClient? _testApiClient;
  final LocalDatabaseService? _testDbService;
  static const String _keyToken = 'auth_token';
  static const String _keyUserJson = 'auth_user_json';
  static const String _keyRememberMe = 'auth_remember_me';

  LocalDatabaseService? get _dbService =>
      _testDbService ?? (_ref != null ? _ref.read(dbServiceProvider) : null);
  ApiClient get _apiClient =>
      _testApiClient ?? _dbService?.apiClient ?? (_ref != null ? _ref.read(dbServiceProvider).apiClient : ApiClient());

  AuthController(dynamic refOrClient, {LocalDatabaseService? dbService})
      : _ref = refOrClient is Ref ? refOrClient : null,
        _testApiClient = refOrClient is ApiClient ? refOrClient : null,
        _testDbService = dbService,
        super(const AuthState()) {
    init();
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rememberMe = prefs.getBool(_keyRememberMe) ?? false;
      final token = prefs.getString(_keyToken);
      final userJsonStr = prefs.getString(_keyUserJson);

      if (rememberMe && token != null && token.isNotEmpty && userJsonStr != null) {
        final userMap = json.decode(userJsonStr) as Map<String, dynamic>;
        final user = UserModel.fromJson(userMap, token: token);
        _apiClient.setAuthToken(token);

        state = AuthState(
          isAuthenticated: true,
          isLoading: false,
          user: user,
          isInitialized: true,
        );
        dev.log('Restored authenticated session for ${user.email}', name: 'AuthController');

        // Sync live data now that valid token is restored
        if (_dbService != null) {
          try {
            await _dbService!.syncFromBackend();
            _refreshFeatureNotifiers();
          } catch (e) {
            dev.log('Notice syncing after session restore: $e', name: 'AuthController');
          }
        }
        return;
      }
    } catch (e) {
      dev.log('Notice initializing session from prefs: $e', name: 'AuthController');
    }

    _apiClient.setAuthToken(null);
    _dbService?.clearAllData();
    state = const AuthState(
      isAuthenticated: false,
      isLoading: false,
      user: null,
      isInitialized: true,
    );
  }

  void _refreshFeatureNotifiers() {
    if (_ref == null) return;
    try {
      _ref.read(productCatalogProvider.notifier).loadProducts();
      _ref.read(categoryListProvider.notifier).loadCategories();
      _ref.read(clientListProvider.notifier).loadClients();
      _ref.read(invoiceHistoryProvider.notifier).loadInvoices();
    } catch (e) {
      dev.log('Notice refreshing feature notifiers: $e', name: 'AuthController');
    }
  }

  Future<bool> login(
    String email,
    String password, {
    bool rememberMe = true,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final user = await _apiClient.login(
        email: email.trim(),
        password: password.trim(),
      );

      final prefs = await SharedPreferences.getInstance();
      if (rememberMe && user.token != null) {
        await prefs.setBool(_keyRememberMe, true);
        await prefs.setString(_keyToken, user.token!);
        await prefs.setString(_keyUserJson, json.encode(user.toJson()));
      } else {
        await prefs.remove(_keyRememberMe);
        await prefs.remove(_keyToken);
        await prefs.remove(_keyUserJson);
      }

      state = AuthState(
        isAuthenticated: true,
        isLoading: false,
        user: user,
        errorMessage: null,
        isInitialized: true,
      );

      // Fetch live records with new authenticated token
      try {
        await _dbService?.syncFromBackend();
        _refreshFeatureNotifiers();
      } catch (syncErr) {
        dev.log('Notice syncing on login: $syncErr', name: 'AuthController');
      }

      return true;
    } catch (e) {
      final message = e.toString().replaceAll('Exception: ', '');
      state = state.copyWith(
        isLoading: false,
        errorMessage: message,
      );
      return false;
    }
  }

  Future<void> logout() async {
    _apiClient.setAuthToken(null);
    _dbService?.clearAllData();
    _refreshFeatureNotifiers();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyToken);
      await prefs.remove(_keyUserJson);
      await prefs.setBool(_keyRememberMe, false);
    } catch (e) {
      dev.log('Notice clearing session prefs: $e', name: 'AuthController');
    }

    state = const AuthState(
      isAuthenticated: false,
      isLoading: false,
      user: null,
      errorMessage: null,
      isInitialized: true,
    );
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(errorMessage: null);
    }
  }
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  final controller = AuthController(ref);
  final dbService = ref.watch(dbServiceProvider);
  dbService.apiClient.onUnauthorized = () {
    controller.logout();
  };
  return controller;
});

