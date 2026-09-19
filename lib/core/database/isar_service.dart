import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/product/data/models/category_model.dart';
import '../../features/product/data/models/product_model.dart';
import '../../features/client/data/models/client_model.dart';
import '../../features/billing/data/models/invoice_model.dart';
import '../../features/settings/data/models/app_settings_model.dart';
import 'seed_service.dart';

class LocalDatabaseService {
  final List<DBCategory> _categories = [];
  final List<DBProduct> _products = [];
  final List<DBClient> _clients = [];
  final List<DBInvoice> _invoices = [];
  AppSettings _settings = AppSettings();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await SeedService.seedIfEmpty(this);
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
    final newId = _categories.isEmpty ? 1 : (_categories.map((c) => c.id).reduce((a, b) => a > b ? a : b) + 1);
    final category = DBCategory(id: newId, name: name.trim(), description: description?.trim());
    _categories.add(category);
    return category;
  }

  Future<DBCategory> updateCategory(int id, String name, {String? description}) async {
    final cat = getCategoryById(id);
    if (cat == null) throw Exception('Category with ID $id not found.');
    cat.name = name.trim();
    cat.description = description?.trim();
    return cat;
  }

  Future<void> deleteCategory(int id) async {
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
    final newId = _products.isEmpty ? 1 : (_products.map((p) => p.id).reduce((a, b) => a > b ? a : b) + 1);
    final product = DBProduct(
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
    _products.add(product);
    return product;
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

  Future<void> deleteProduct(int id) async {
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
    final cleanPhone = phoneNumber.trim();
    if (getClientByPhone(cleanPhone) != null) {
      throw Exception('A customer with the phone number "$cleanPhone" already exists.');
    }
    final newId = _clients.isEmpty ? 1 : (_clients.map((c) => c.id).reduce((a, b) => a > b ? a : b) + 1);
    final client = DBClient(
      id: newId,
      name: name.trim(),
      phoneNumber: cleanPhone,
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
    _clients.add(client);
    return client;
  }

  Future<DBClient> updateClient(DBClient client) async {
    final index = _clients.indexWhere((c) => c.id == client.id);
    if (index == -1) {
      throw Exception('Customer with ID ${client.id} not found.');
    }
    final cleanPhone = client.phoneNumber.trim();
    final conflict = _clients.any(
      (c) => c.id != client.id && c.phoneNumber.trim().toLowerCase() == cleanPhone.toLowerCase(),
    );
    if (conflict) {
      throw Exception('Another customer with phone number "$cleanPhone" already exists.');
    }
    _clients[index] = client;
    for (final inv in _invoices) {
      if (inv.client?.id == client.id) {
        inv.client = client;
      }
    }
    return client;
  }

  Future<DBClient?> updateClientBalance(int clientId, double newBalance) async {
    final index = _clients.indexWhere((c) => c.id == clientId);
    if (index == -1) return null;
    _clients[index].balance = newBalance;
    return _clients[index];
  }

  Future<DBClient?> recordClientPayment(int clientId, double amount) async {
    final index = _clients.indexWhere((c) => c.id == clientId);
    if (index == -1) return null;
    final current = _clients[index].balance;
    final updated = (current - amount).clamp(0.0, double.infinity);
    _clients[index].balance = updated;
    return _clients[index];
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
      return 0; // Starts from 0!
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
    if (invoice.id == 0) {
      invoice.id = _invoices.isEmpty ? 1 : (_invoices.map((i) => i.id).reduce((a, b) => a > b ? a : b) + 1);
    }
    _invoices.add(invoice);
    if (invoice.status == 'completed') {
      deductStockForInvoice(invoice);
    }
    return invoice;
  }

  Future<DBInvoice> updateInvoice(DBInvoice invoice) async {
    final index = _invoices.indexWhere((i) => i.id == invoice.id);
    if (index == -1) throw Exception('Factura con ID ${invoice.id} no encontrada.');
    final wasCompleted = _invoices[index].status == 'completed';
    _invoices[index] = invoice;
    if (!wasCompleted && invoice.status == 'completed') {
      deductStockForInvoice(invoice);
    }
    return invoice;
  }

  // --- SETTINGS CRUD ---
  AppSettings getSettings() => _settings;

  Future<void> updateSettings(AppSettings newSettings) async {
    _settings = newSettings;
  }
}

final dbServiceProvider = Provider<LocalDatabaseService>((ref) {
  return LocalDatabaseService();
});
