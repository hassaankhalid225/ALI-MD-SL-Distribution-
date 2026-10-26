import 'dart:convert';
import 'dart:developer' as dev;
import 'package:http/http.dart' as http;
import '../../features/product/data/models/category_model.dart';
import '../../features/product/data/models/product_model.dart';
import '../../features/client/data/models/client_model.dart';
import '../../features/billing/data/models/invoice_model.dart';
import '../../features/settings/data/models/app_settings_model.dart';
import '../../features/auth/data/models/user_model.dart';

class ApiClient {
  static const String defaultBaseUrl = 'https://ali-md-sl.switch2i.tech/api/v1';
  final String baseUrl;
  final http.Client _client;
  String? _authToken;

  ApiClient({String? baseUrl, http.Client? client, String? authToken})
      : baseUrl = baseUrl ?? defaultBaseUrl,
        _client = client ?? http.Client() {
    _authToken = authToken;
  }


  String? get authToken => _authToken;

  void setAuthToken(String? token) {
    _authToken = token;
  }

  void Function()? onUnauthorized;

  void checkAuthError(http.Response res) {
    if (res.statusCode == 401) {
      dev.log('401 Unauthorized received. Triggering onUnauthorized.', name: 'ApiClient');
      onUnauthorized?.call();
    }
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_authToken != null && _authToken!.isNotEmpty)
          'Authorization': 'Bearer $_authToken',
      };


  Uri _uri(String path, [Map<String, dynamic>? queryParameters]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$baseUrl$cleanPath').replace(queryParameters: queryParameters);
  }

  // --- HEALTH CHECK ---
  Future<bool> checkHealth() async {
    try {
      final hostUri = Uri.parse(baseUrl);
      final healthUri = Uri(
        scheme: hostUri.scheme,
        host: hostUri.host,
        port: hostUri.hasPort ? hostUri.port : null,
        path: '/health',
      );
      final res = await _client.get(healthUri).timeout(const Duration(seconds: 10));
      return res.statusCode == 200;
    } catch (e) {
      dev.log('Health check failed: $e', name: 'ApiClient');
      return false;
    }
  }

  // --- SETTINGS ---
  Future<AppSettings> getSettings() async {
    final res = await _client.get(_uri('/settings/'), headers: _headers).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return AppSettings.fromJson(data);
    }
    throw Exception('Failed to load settings (status: ${res.statusCode}): ${res.body}');
  }

  Future<AppSettings> updateSettings(AppSettings settings) async {
    final res = await _client
        .put(
          _uri('/settings/'),
          headers: _headers,
          body: json.encode(settings.toBackendJson()),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return AppSettings.fromJson(data);
    }
    throw Exception('Failed to update settings (status: ${res.statusCode}): ${res.body}');
  }

  // --- CATEGORIES ---
  Future<List<DBCategory>> getCategories() async {
    final res = await _client.get(_uri('/categories/'), headers: _headers).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final list = json.decode(utf8.decode(res.bodyBytes)) as List<dynamic>;
      return list.map((e) => DBCategory.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load categories (status: ${res.statusCode}): ${res.body}');
  }

  Future<DBCategory> addCategory(String name, {String? description}) async {
    final res = await _client
        .post(
          _uri('/categories/'),
          headers: _headers,
          body: json.encode({
            'name': name.trim(),
            'description': description?.trim(),
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200 || res.statusCode == 201) {
      final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return DBCategory.fromJson(data);
    }
    throw Exception('Failed to create category (status: ${res.statusCode}): ${res.body}');
  }

  Future<DBCategory> updateCategory(int id, String name, {String? description}) async {
    final res = await _client
        .put(
          _uri('/categories/$id'),
          headers: _headers,
          body: json.encode({
            'name': name.trim(),
            'description': description?.trim(),
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return DBCategory.fromJson(data);
    }
    throw Exception('Failed to update category (status: ${res.statusCode}): ${res.body}');
  }

  Future<void> deleteCategory(int id) async {
    final res = await _client.delete(_uri('/categories/$id'), headers: _headers).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200 && res.statusCode != 204) {
      throw Exception('Failed to delete category (status: ${res.statusCode}): ${res.body}');
    }
  }

  // --- PRODUCTS ---
  Future<List<DBProduct>> getProducts({int? categoryId}) async {
    final query = <String, String>{
      'limit': '5000',
      if (categoryId != null) 'category_id': categoryId.toString(),
    };
    final res = await _client.get(_uri('/products/', query), headers: _headers).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final list = json.decode(utf8.decode(res.bodyBytes)) as List<dynamic>;
      return list.map((e) => DBProduct.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load products (status: ${res.statusCode}): ${res.body}');
  }

  Future<DBProduct> addProduct({
    required String name,
    required double price,
    double purchasePrice = 0.0,
    String? sku,
    String? company,
    DBCategory? category,
    int quantity = 0,
  }) async {
    final res = await _client
        .post(
          _uri('/products/'),
          headers: _headers,
          body: json.encode({
            'name': name.trim(),
            'price': price,
            'purchase_price': purchasePrice,
            'sku': sku?.trim(),
            'company': company?.trim(),
            'category_id': category?.id,
            'quantity': quantity,
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200 || res.statusCode == 201) {
      final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return DBProduct.fromJson(data);
    }
    throw Exception('Failed to create product (status: ${res.statusCode}): ${res.body}');
  }

  Future<DBProduct> updateProduct({
    required int id,
    required String name,
    required double price,
    double purchasePrice = 0.0,
    String? sku,
    String? company,
    DBCategory? category,
    int quantity = 0,
  }) async {
    final res = await _client
        .put(
          _uri('/products/$id'),
          headers: _headers,
          body: json.encode({
            'name': name.trim(),
            'price': price,
            'purchase_price': purchasePrice,
            'sku': sku?.trim(),
            'company': company?.trim(),
            'category_id': category?.id,
            'quantity': quantity,
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return DBProduct.fromJson(data);
    }
    throw Exception('Failed to update product (status: ${res.statusCode}): ${res.body}');
  }

  Future<void> deleteProduct(int id) async {
    final res = await _client.delete(_uri('/products/$id'), headers: _headers).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200 && res.statusCode != 204) {
      throw Exception('Failed to delete product (status: ${res.statusCode}): ${res.body}');
    }
  }

  // --- CLIENTS ---
  Future<List<DBClient>> getClients() async {
    final res = await _client.get(_uri('/clients/', {'limit': '5000'}), headers: _headers).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final list = json.decode(utf8.decode(res.bodyBytes)) as List<dynamic>;
      return list.map((e) => DBClient.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load clients (status: ${res.statusCode}): ${res.body}');
  }

  Future<List<DBClient>> searchClients(String query) async {
    final res = await _client
        .get(_uri('/clients/search', {'q': query}), headers: _headers)
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final list = json.decode(utf8.decode(res.bodyBytes)) as List<dynamic>;
      return list.map((e) => DBClient.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to search clients (status: ${res.statusCode}): ${res.body}');
  }

  Future<DBClient> registerClient({
    required String name,
    required String phoneNumber,
    required String streetName,
    required String streetNumber,
    required String postalCode,
    required String city,
    required String province,
    String? email,
    String? cnic,
    String? shopName,
    double balance = 0.0,
    String? notes,
  }) async {
    final res = await _client
        .post(
          _uri('/clients/'),
          headers: _headers,
          body: json.encode({
            'name': name.trim(),
            'phone_number': phoneNumber.trim(),
            'street_name': streetName.trim(),
            'street_number': streetNumber.trim(),
            'postal_code': postalCode.trim(),
            'city': city.trim(),
            'province': province.trim(),
            'email': email?.trim(),
            'cnic': cnic?.trim(),
            'shop_name': shopName?.trim(),
            'balance': balance,
            'notes': notes?.trim(),
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200 || res.statusCode == 201) {
      final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return DBClient.fromJson(data);
    }
    throw Exception('Failed to register client (status: ${res.statusCode}): ${res.body}');
  }

  Future<DBClient> updateClient(DBClient client) async {
    final res = await _client
        .put(
          _uri('/clients/${client.id}'),
          headers: _headers,
          body: json.encode(client.toBackendJson()),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return DBClient.fromJson(data);
    }
    throw Exception('Failed to update client (status: ${res.statusCode}): ${res.body}');
  }

  Future<void> deleteClient(int id) async {
    final res = await _client.delete(_uri('/clients/$id'), headers: _headers).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200 && res.statusCode != 204) {
      throw Exception('Failed to delete client (status: ${res.statusCode}): ${res.body}');
    }
  }

  Future<DBClient> updateClientBalance(int clientId, double newBalance) async {
    final res = await _client
        .patch(
          _uri('/clients/$clientId/balance', {'balance': newBalance.toString()}),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return DBClient.fromJson(data);
    }
    throw Exception('Failed to update client balance (status: ${res.statusCode}): ${res.body}');
  }

  Future<DBClient> recordClientPayment(int clientId, double amount) async {
    final res = await _client
        .post(
          _uri('/clients/$clientId/payment', {'amount': amount.toString()}),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return DBClient.fromJson(data);
    }
    throw Exception('Failed to record client payment (status: ${res.statusCode}): ${res.body}');
  }

  // --- INVOICES ---
  Future<List<DBInvoice>> getInvoices({int? clientId, String? status, String? section}) async {
    final query = <String, dynamic>{};
    if (clientId != null) query['client_id'] = clientId.toString();
    if (status != null) query['status'] = status;
    if (section != null) query['section'] = section;

    final res = await _client
        .get(_uri('/invoices/', query.isNotEmpty ? query : null), headers: _headers)
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final list = json.decode(utf8.decode(res.bodyBytes)) as List<dynamic>;
      return list.map((e) => DBInvoice.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load invoices (status: ${res.statusCode}): ${res.body}');
  }

  Future<List<DBInvoice>> getInvoicesForSection(String section) async {
    final clean = section.trim().toUpperCase();
    final res = await _client
        .get(_uri('/invoices/section/$clean'), headers: _headers)
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final list = json.decode(utf8.decode(res.bodyBytes)) as List<dynamic>;
      return list.map((e) => DBInvoice.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load section invoices (status: ${res.statusCode}): ${res.body}');
  }

  Future<int> getNextSectionSequence(String section) async {
    final clean = section.trim().toUpperCase();
    final res = await _client
        .get(_uri('/invoices/sequence/next-section/$clean'), headers: _headers)
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return data['next_section_sequence'] as int? ?? 0;
    }
    return 0;
  }

  Future<DBInvoice> createInvoice(DBInvoice invoice) async {
    final res = await _client
        .post(
          _uri('/invoices/'),
          headers: _headers,
          body: json.encode(invoice.toBackendJson()),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200 || res.statusCode == 201) {
      final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return DBInvoice.fromJson(data);
    }
    throw Exception('Failed to create invoice (status: ${res.statusCode}): ${res.body}');
  }

  Future<DBInvoice> updateInvoice(DBInvoice invoice) async {
    final res = await _client
        .put(
          _uri('/invoices/${invoice.id}'),
          headers: _headers,
          body: json.encode(invoice.toBackendJson()),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return DBInvoice.fromJson(data);
    }
    throw Exception('Failed to update invoice (status: ${res.statusCode}): ${res.body}');
  }

  Future<void> deleteInvoice(int id) async {
    final res = await _client.delete(_uri('/invoices/$id'), headers: _headers).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200 && res.statusCode != 204) {
      throw Exception('Failed to delete invoice (status: ${res.statusCode}): ${res.body}');
    }
  }

  // --- AUTHENTICATION ---
  Future<UserModel> login({required String email, required String password}) async {
    final cleanEmail = email.trim().toLowerCase();
    try {
      final res = await _client
          .post(
            _uri('/auth/login'),
            headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
            body: json.encode({
              'email': cleanEmail,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final token = data['access_token'] as String?;
        final userData = data['user'] as Map<String, dynamic>? ?? {};
        final user = UserModel.fromJson(userData, token: token);
        setAuthToken(token);
        return user;
      } else if (res.statusCode == 401) {
        String errorMsg = 'Correo electrónico o contraseña incorrectos';
        try {
          final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          if (data.containsKey('detail')) {
            errorMsg = data['detail'].toString();
          }
        } catch (_) {}
        throw AuthInvalidCredentialsException(errorMsg);
      } else {
        // Endpoint not found (404) or server starting up -> Check offline system credentials
        if (cleanEmail == 'ali-md@system.com' && password == 'ali123456') {
          dev.log('Granted fallback login for primary system credentials (${res.statusCode})', name: 'ApiClient');
          const offlineToken = 'offline_token_ali_md_authenticated_session';
          setAuthToken(offlineToken);
          return const UserModel(
            id: 1,
            email: 'ali-md@system.com',
            fullName: 'Ali MD Admin',
            role: 'admin',
            isActive: true,
            token: offlineToken,
          );
        }
        throw Exception('Servidor no disponible (${res.statusCode})');
      }
    } on AuthInvalidCredentialsException {
      rethrow;
    } catch (e) {
      // Offline / Network Fallback for POS continuity
      if (cleanEmail == 'ali-md@system.com' && password == 'ali123456') {
        dev.log('Offline / network fallback login granted for primary system credentials', name: 'ApiClient');
        const offlineToken = 'offline_token_ali_md_authenticated_session';
        setAuthToken(offlineToken);
        return const UserModel(
          id: 1,
          email: 'ali-md@system.com',
          fullName: 'Ali MD Admin',
          role: 'admin',
          isActive: true,
          token: offlineToken,
        );
      }

      throw Exception('Error al conectar con el servidor: ${e.toString().replaceAll('Exception: ', '')}');
    }
  }

  Future<UserModel> getCurrentUser() async {
    if (_authToken == null || _authToken!.isEmpty) {
      throw Exception('No active session token');
    }
    if (_authToken == 'offline_token_ali_md_authenticated_session') {
      return const UserModel(
        id: 1,
        email: 'ali-md@system.com',
        fullName: 'Ali MD Admin',
        role: 'admin',
        isActive: true,
        token: 'offline_token_ali_md_authenticated_session',
      );
    }
    final res = await _client.get(_uri('/auth/me'), headers: _headers).timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) {
      final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return UserModel.fromJson(data, token: _authToken);
    }
    throw Exception('Session expired or invalid (${res.statusCode})');
  }
}

class AuthInvalidCredentialsException implements Exception {
  final String message;
  const AuthInvalidCredentialsException(this.message);

  @override
  String toString() => message;
}

