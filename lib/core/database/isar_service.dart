import 'dart:developer' as dev;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/product/data/models/category_model.dart';
import '../../features/product/data/models/product_model.dart';
import '../../features/client/data/models/client_model.dart';
import '../../features/billing/data/models/invoice_model.dart';
import '../../features/settings/data/models/app_settings_model.dart';
import '../network/api_client.dart';

class LocalDatabaseService {
  final ApiClient _apiClient;

  final List<DBCategory> _categories = [];
  final List<DBProduct> _products = [];
  final List<DBClient> _clients = [];
  final List<DBInvoice> _invoices = [];
  AppSettings _settings = AppSettings();

  bool _initialized = false;

  LocalDatabaseService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  ApiClient get apiClient => _apiClient;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await syncFromBackend();
  }

  /// Syncs all live records from the PostgreSQL production backend
  Future<void> syncFromBackend() async {
    try {
      dev.log('Connecting to live backend: ${_apiClient.baseUrl}...', name: 'DatabaseService');

      // 1. Settings
      try {
        final serverSettings = await _apiClient.getSettings();
        _settings = serverSettings;
      } catch (e) {
        dev.log('Notice loading settings from server: $e', name: 'DatabaseService');
      }

      // 2. Categories
      try {
        final serverCats = await _apiClient.getCategories();
        _categories.clear();
        _categories.addAll(serverCats);
      } catch (e) {
        dev.log('Notice loading categories: $e', name: 'DatabaseService');
      }

      // 3. Products
      try {
        final serverProds = await _apiClient.getProducts();
        _products.clear();
        _products.addAll(serverProds);
      } catch (e) {
        dev.log('Notice loading products: $e', name: 'DatabaseService');
      }

      // 4. Clients
      try {
        final serverClients = await _apiClient.getClients();
        _clients.clear();
        _clients.addAll(serverClients);
      } catch (e) {
        dev.log('Notice loading clients: $e', name: 'DatabaseService');
      }

      // 5. Invoices
      try {
        final serverInvoices = await _apiClient.getInvoices();
        _invoices.clear();
        _invoices.addAll(serverInvoices);
      } catch (e) {
        dev.log('Notice loading invoices: $e', name: 'DatabaseService');
      }

      dev.log(
        'Synced with live backend: ${_categories.length} categories, ${_products.length} products, ${_clients.length} clients, ${_invoices.length} invoices',
        name: 'DatabaseService',
      );
    } catch (e) {
      dev.log('Backend sync error: $e', name: 'DatabaseService');
    }
  }

  // --- CATEGORIES CRUD ---
  List<DBCategory> getCategories() => List.unmodifiable(_categories);

  DBCategory? getCategoryById(int id) {
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<DBCategory> addCategory(String name, {String? description}) async {
    try {
      final created = await _apiClient.addCategory(name, description: description);
      _categories.add(created);
      return created;
    } catch (e) {
      dev.log('Error adding category to server: $e', name: 'DatabaseService');
      final newId = _categories.isEmpty ? 1 : (_categories.map((c) => c.id).reduce((a, b) => a > b ? a : b) + 1);
      final fallback = DBCategory(id: newId, name: name.trim(), description: description?.trim());
      _categories.add(fallback);
      return fallback;
    }
  }

  Future<DBCategory> updateCategory(int id, String name, {String? description}) async {
    try {
      final updated = await _apiClient.updateCategory(id, name, description: description);
      final index = _categories.indexWhere((c) => c.id == id);
      if (index != -1) {
        _categories[index] = updated;
      }
      return updated;
    } catch (e) {
      dev.log('Error updating category on server: $e', name: 'DatabaseService');
      final cat = getCategoryById(id);
      if (cat == null) throw Exception('Category with ID $id not found.');
      cat.name = name.trim();
      cat.description = description?.trim();
      return cat;
    }
  }

  Future<void> deleteCategory(int id) async {
    try {
      await _apiClient.deleteCategory(id);
    } catch (e) {
      dev.log('Error deleting category on server: $e', name: 'DatabaseService');
    }
    _categories.removeWhere((c) => c.id == id);
  }

  // --- PRODUCTS CRUD ---
  List<DBProduct> getProducts() => List.unmodifiable(_products);

  List<DBProduct> getProductsByCategory(int? categoryId) {
    if (categoryId == null) return getProducts();
    return _products.where((p) => p.category?.id == categoryId).toList();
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
    try {
      final created = await _apiClient.addProduct(
        name: name,
        price: price,
        purchasePrice: purchasePrice,
        sku: sku,
        company: company,
        category: category,
        quantity: quantity,
      );
      _products.add(created);
      return created;
    } catch (e) {
      dev.log('Error adding product to server: $e', name: 'DatabaseService');
      final newId = _products.isEmpty ? 1 : (_products.map((p) => p.id).reduce((a, b) => a > b ? a : b) + 1);
      final fallback = DBProduct(
        id: newId,
        name: name.trim(),
        price: price,
        purchasePrice: purchasePrice,
        sku: sku?.trim(),
        company: company?.trim(),
        category: category,
        quantity: quantity,
        previousQuantity: quantity,
        newQuantity: quantity,
      );
      _products.add(fallback);
      return fallback;
    }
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
    try {
      final updated = await _apiClient.updateProduct(
        id: id,
        name: name,
        price: price,
        purchasePrice: purchasePrice,
        sku: sku,
        company: company,
        category: category,
        quantity: quantity,
      );
      final index = _products.indexWhere((p) => p.id == id);
      if (index != -1) {
        _products[index] = updated;
      }
      return updated;
    } catch (e) {
      dev.log('Error updating product on server: $e', name: 'DatabaseService');
      final index = _products.indexWhere((p) => p.id == id);
      if (index == -1) throw Exception('Product with ID $id not found.');
      final old = _products[index];
      final updated = DBProduct(
        id: id,
        name: name.trim(),
        price: price,
        purchasePrice: purchasePrice,
        sku: sku?.trim(),
        company: company?.trim(),
        category: category,
        quantity: quantity,
        previousQuantity: old.previousQuantity,
        newQuantity: quantity,
      );
      _products[index] = updated;
      return updated;
    }
  }

  Future<void> deleteProduct(int id) async {
    try {
      await _apiClient.deleteProduct(id);
    } catch (e) {
      dev.log('Error deleting product on server: $e', name: 'DatabaseService');
    }
    _products.removeWhere((p) => p.id == id);
  }

  // --- CLIENTS CRUD & SEARCH ---
  List<DBClient> getClients() => List.unmodifiable(_clients);

  DBClient? getClientByPhone(String phone) {
    final formatted = phone.trim();
    try {
      return _clients.firstWhere((c) => c.phoneNumber == formatted);
    } catch (_) {
      return null;
    }
  }

  List<DBClient> searchClients(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return getClients();
    return _clients.where((c) {
      final text = [
        c.name,
        c.phoneNumber,
        c.streetName,
        c.streetNumber,
        c.postalCode,
        c.city,
        c.province,
        c.fullAddress,
        c.shopName ?? '',
        c.cnic ?? '',
        c.email ?? '',
      ].join(' ').toLowerCase();
      return text.contains(q);
    }).toList();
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
    try {
      final created = await _apiClient.registerClient(
        name: name,
        phoneNumber: phoneNumber,
        streetName: streetName,
        streetNumber: streetNumber,
        postalCode: postalCode,
        city: city,
        province: province,
        email: email,
        cnic: cnic,
        shopName: shopName,
        balance: balance,
        notes: notes,
      );
      _clients.add(created);
      return created;
    } catch (e) {
      dev.log('Error registering client on server: $e', name: 'DatabaseService');
      final newId = _clients.isEmpty ? 1 : (_clients.map((c) => c.id).reduce((a, b) => a > b ? a : b) + 1);
      final fallback = DBClient(
        id: newId,
        name: name.trim(),
        phoneNumber: phoneNumber.trim(),
        streetName: streetName.trim(),
        streetNumber: streetNumber.trim(),
        postalCode: postalCode.trim(),
        city: city.trim(),
        province: province.trim(),
        email: email?.trim(),
        cnic: cnic?.trim(),
        shopName: shopName?.trim(),
        balance: balance,
        notes: notes?.trim(),
      );
      _clients.add(fallback);
      return fallback;
    }
  }

  Future<DBClient> updateClient(DBClient client) async {
    try {
      final updated = await _apiClient.updateClient(client);
      final index = _clients.indexWhere((c) => c.id == client.id);
      if (index != -1) {
        _clients[index] = updated;
      }
      for (final inv in _invoices) {
        if (inv.client?.id == client.id) {
          inv.client = updated;
        }
      }
      return updated;
    } catch (e) {
      dev.log('Error updating client on server: $e', name: 'DatabaseService');
      final index = _clients.indexWhere((c) => c.id == client.id);
      if (index != -1) {
        _clients[index] = client;
      }
      return client;
    }
  }

  Future<DBClient?> updateClientBalance(int clientId, double newBalance) async {
    try {
      final updated = await _apiClient.updateClientBalance(clientId, newBalance);
      final index = _clients.indexWhere((c) => c.id == clientId);
      if (index != -1) {
        _clients[index] = updated;
      }
      return updated;
    } catch (e) {
      dev.log('Error updating client balance on server: $e', name: 'DatabaseService');
      final index = _clients.indexWhere((c) => c.id == clientId);
      if (index == -1) return null;
      _clients[index].balance = newBalance;
      return _clients[index];
    }
  }

  Future<DBClient?> recordClientPayment(int clientId, double amount) async {
    try {
      final updated = await _apiClient.recordClientPayment(clientId, amount);
      final index = _clients.indexWhere((c) => c.id == clientId);
      if (index != -1) {
        _clients[index] = updated;
      }
      return updated;
    } catch (e) {
      dev.log('Error recording client payment on server: $e', name: 'DatabaseService');
      final index = _clients.indexWhere((c) => c.id == clientId);
      if (index == -1) return null;
      final current = _clients[index].balance;
      final updatedVal = (current - amount).clamp(0.0, double.infinity);
      _clients[index].balance = updatedVal;
      return _clients[index];
    }
  }

  // --- INVOICES CRUD ---
  List<DBInvoice> getInvoices() {
    final list = List<DBInvoice>.from(_invoices);
    list.sort((a, b) => b.issueDate.compareTo(a.issueDate));
    return list;
  }

  List<DBInvoice> getPendingInvoices() {
    return _invoices.where((inv) => inv.status == 'pending').toList()
      ..sort((a, b) => b.issueDate.compareTo(a.issueDate));
  }

  List<DBInvoice> getInvoicesForClient(int clientId) {
    return _invoices.where((inv) => inv.client?.id == clientId).toList()
      ..sort((a, b) => b.issueDate.compareTo(a.issueDate));
  }

  List<DBInvoice> searchInvoices(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return getInvoices();
    return _invoices.where((inv) {
      final matchNum = inv.invoiceNumber.toLowerCase().contains(q);
      final matchTicket = inv.ticketNumber?.toLowerCase().contains(q) ?? false;
      final matchClient = inv.client?.name.toLowerCase().contains(q) ?? false;
      final matchPhone = inv.client?.phoneNumber.contains(q) ?? false;
      return matchNum || matchTicket || matchClient || matchPhone;
    }).toList();
  }

  int getNextDailySequence(DateTime date) {
    final targetDateStr = date.toIso8601String().substring(0, 10);
    final todayInvoices = _invoices.where((inv) {
      return inv.issueDate.toIso8601String().substring(0, 10) == targetDateStr;
    }).toList();
    return todayInvoices.length + 1;
  }

  /// Calculates the next sequence for the given section letter (A to Z).
  /// Starts from 0 when section is empty or new.
  int getNextSectionSequence(String section) {
    final cleanSection = section.trim().toUpperCase().isEmpty ? 'A' : section.trim().toUpperCase();
    final matching = _invoices.where((inv) {
      if (inv.section.toUpperCase() == cleanSection) return true;
      if (inv.invoiceNumber.toUpperCase().startsWith('$cleanSection-')) return true;
      return false;
    }).toList();

    if (matching.isEmpty) {
      return 0; // Starts from 0
    }

    int maxSeq = -1;
    for (final inv in matching) {
      if (inv.sectionSequence > maxSeq) {
        maxSeq = inv.sectionSequence;
      }
      final parts = inv.invoiceNumber.split('-');
      if (parts.length >= 2) {
        final parsed = int.tryParse(parts.last);
        if (parsed != null && parsed > maxSeq) {
          maxSeq = parsed;
        }
      }
    }

    return maxSeq + 1;
  }

  /// Total invoices created under this specific section
  int getInvoiceCountForSection(String section) {
    final cleanSection = section.trim().toUpperCase().isEmpty ? 'A' : section.trim().toUpperCase();
    return _invoices.where((inv) {
      return inv.section.toUpperCase() == cleanSection ||
          inv.invoiceNumber.toUpperCase().startsWith('$cleanSection-');
    }).length;
  }

  /// Returns all invoices belonging to a specific section, sorted by newest first
  List<DBInvoice> getInvoicesForSection(String section) {
    final cleanSection = section.trim().toUpperCase().isEmpty ? 'A' : section.trim().toUpperCase();
    return _invoices.where((inv) {
      return inv.section.toUpperCase() == cleanSection ||
          inv.invoiceNumber.toUpperCase().startsWith('$cleanSection-');
    }).toList()
      ..sort((a, b) => b.issueDate.compareTo(a.issueDate));
  }

  int getNextTicketSequence() {
    final completed = _invoices.where((inv) => inv.ticketNumber != null).length;
    return completed + 1;
  }

  void deductStockForInvoice(DBInvoice invoice) {
    for (final item in invoice.items) {
      final pIndex = _products.indexWhere(
        (p) => p.name.trim().toLowerCase() == item.productName.trim().toLowerCase(),
      );
      if (pIndex != -1) {
        _products[pIndex].previousQuantity = _products[pIndex].quantity;
        _products[pIndex].quantity -= item.quantity;
        _products[pIndex].newQuantity = _products[pIndex].quantity;
      }
    }
  }

  Future<DBInvoice> createInvoice(DBInvoice invoice) async {
    try {
      final created = await _apiClient.createInvoice(invoice);
      _invoices.insert(0, created);
      // Stock and client balances are updated automatically in PostgreSQL, sync them!
      _refreshProductsAndClientsSilently();
      return created;
    } catch (e) {
      dev.log('Error creating invoice on server: $e', name: 'DatabaseService');
      if (invoice.id == 0) {
        invoice.id = _invoices.isEmpty ? 1 : (_invoices.map((i) => i.id).reduce((a, b) => a > b ? a : b) + 1);
      }
      _invoices.insert(0, invoice);
      if (invoice.status == 'completed') {
        deductStockForInvoice(invoice);
      }
      return invoice;
    }
  }

  Future<DBInvoice> updateInvoice(DBInvoice invoice) async {
    try {
      final updated = await _apiClient.updateInvoice(invoice);
      final index = _invoices.indexWhere((i) => i.id == invoice.id);
      if (index != -1) {
        _invoices[index] = updated;
      }
      _refreshProductsAndClientsSilently();
      return updated;
    } catch (e) {
      dev.log('Error updating invoice on server: $e', name: 'DatabaseService');
      final index = _invoices.indexWhere((i) => i.id == invoice.id);
      if (index == -1) throw Exception('Invoice with ID ${invoice.id} not found.');
      _invoices[index] = invoice;
      return invoice;
    }
  }

  void _refreshProductsAndClientsSilently() async {
    try {
      final freshProds = await _apiClient.getProducts();
      _products.clear();
      _products.addAll(freshProds);
      final freshClients = await _apiClient.getClients();
      _clients.clear();
      _clients.addAll(freshClients);
    } catch (_) {}
  }

  // --- SETTINGS CRUD ---
  AppSettings getSettings() => _settings;

  Future<void> updateSettings(AppSettings newSettings) async {
    try {
      final updated = await _apiClient.updateSettings(newSettings);
      _settings = updated;
    } catch (e) {
      dev.log('Error updating settings on server: $e', name: 'DatabaseService');
      _settings = newSettings;
    }
  }
}

final dbServiceProvider = Provider<LocalDatabaseService>((ref) {
  return LocalDatabaseService();
});
