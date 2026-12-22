import 'dart:convert';
import 'dart:developer' as dev;
import 'package:http/http.dart' as http;
import '../../features/product/data/models/category_model.dart';
import '../../features/product/data/models/product_model.dart';
import '../../features/client/data/models/client_model.dart';
import '../../features/billing/data/models/invoice_model.dart';
import '../../features/settings/data/models/app_settings_model.dart';

class ApiClient {
  static const String defaultBaseUrl = 'https://ali-md-sl.switch2i.tech/api/v1';
  final String baseUrl;
  final http.Client _client;

  ApiClient({String? baseUrl, http.Client? client})
      : baseUrl = baseUrl ?? defaultBaseUrl,
        _client = client ?? http.Client();

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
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

  /// Saves the order of the categories in the POS bar (ids, first to last).
  Future<void> saveCategoryOrder(List<int> ids) => _saveOrder('/categories/order', ids);

  /// Saves the order of the products of a category (ids, first to last).
  Future<void> saveProductOrder(List<int> ids) => _saveOrder('/products/order', ids);

  Future<void> _saveOrder(String path, List<int> ids) async {
    final res = await _client
        .put(_uri(path), headers: _headers, body: json.encode({'ids': ids}))
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) return;
    // An older server reads "order" as an id and refuses it
    if (res.statusCode == 404 || res.statusCode == 405 || res.statusCode == 422) {
      throw Exception('El servidor no tiene todavía esta función: hay que actualizar (desplegar) el servidor.');
    }
    throw Exception('No se pudo guardar el orden (status: ${res.statusCode}): ${res.body}');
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
          _uri('/clients/$clientId/balance', {'new_balance': newBalance.toString()}),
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
    // The server sends 100 by default; numbering and history need all of them
    final query = <String, dynamic>{'limit': '5000'};
    if (clientId != null) query['client_id'] = clientId.toString();
    if (status != null) query['status'] = status;
    if (section != null) query['section'] = section;

    final res = await _client
        .get(_uri('/invoices/', query), headers: _headers)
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

  Future<DBInvoice> getInvoice(int id) async {
    final res = await _client.get(_uri('/invoices/$id'), headers: _headers).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return DBInvoice.fromJson(data);
    }
    throw Exception('Failed to load invoice (status: ${res.statusCode}): ${res.body}');
  }

  /// Updates only the given fields of an invoice (fields left out stay as they are).
  Future<DBInvoice> updateInvoiceFields(int id, Map<String, dynamic> fields) async {
    final res = await _client
        .put(_uri('/invoices/$id'), headers: _headers, body: json.encode(fields))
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
}
