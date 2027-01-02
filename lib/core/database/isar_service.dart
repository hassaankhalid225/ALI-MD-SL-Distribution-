import 'dart:developer' as dev;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/product/data/models/category_model.dart';
import '../../features/product/data/models/product_model.dart';
import '../../features/client/data/models/client_model.dart';
import '../../features/billing/data/models/invoice_model.dart';
import '../../features/billing/data/models/invoice_item_model.dart';
import '../../features/settings/data/models/app_settings_model.dart';
import '../network/api_client.dart';

class LocalDatabaseService {
  final ApiClient _apiClient;
  final bool _inMemoryOnly;

  final List<DBCategory> _categories = [];
  final List<DBProduct> _products = [];
  final List<DBClient> _clients = [];
  final List<DBInvoice> _invoices = [];
  AppSettings _settings = AppSettings();

  bool _initialized = false;

  LocalDatabaseService({ApiClient? apiClient, this._inMemoryOnly = false})
      : _apiClient = apiClient ?? ApiClient();

  ApiClient get apiClient => _apiClient;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    if (!_inMemoryOnly) {
      await syncFromBackend();
    }
  }

  /// Syncs all live records from the PostgreSQL production backend
  Future<void> syncFromBackend() async {
    try {
      dev.log('Connecting to live backend: ${_apiClient.baseUrl}...', name: 'DatabaseService');

      // All five lists load at the same time instead of one after another
      await Future.wait([
        _apiClient.getSettings().then((v) => _settings = v).catchError((Object e) {
          dev.log('Notice loading settings from server: $e', name: 'DatabaseService');
          return _settings;
        }),
        _apiClient.getCategories().then(_setCategories).catchError((Object e) {
          dev.log('Notice loading categories: $e', name: 'DatabaseService');
        }),
        _apiClient.getProducts().then(_setProducts).catchError((Object e) {
          dev.log('Notice loading products: $e', name: 'DatabaseService');
        }),
        _apiClient.getClients().then(_setClients).catchError((Object e) {
          dev.log('Notice loading clients: $e', name: 'DatabaseService');
        }),
        _apiClient.getInvoices().then((v) {
          _invoices
            ..clear()
            ..addAll(v);
        }).catchError((Object e) {
          dev.log('Notice loading invoices: $e', name: 'DatabaseService');
        }),
      ]);

      dev.log(
        'Synced with live backend: ${_categories.length} categories, ${_products.length} products, ${_clients.length} clients, ${_invoices.length} invoices',
        name: 'DatabaseService',
      );
    } catch (e) {
      dev.log('Backend sync error: $e', name: 'DatabaseService');
    }
  }

  /// Categories and products are shown in the order saved by the shop
  /// (sortOrder) and, where none was saved, in the order they were created
  /// (id), so the tiles stay in the same place whatever order the server returns.
  static int _categoryOrder(DBCategory a, DBCategory b) {
    final bySort = a.sortOrder.compareTo(b.sortOrder);
    return bySort != 0 ? bySort : a.id.compareTo(b.id);
  }

  void _setCategories(List<DBCategory> list) {
    _categories
      ..clear()
      ..addAll(list)
      ..sort(_categoryOrder);
  }

  void _setProducts(List<DBProduct> list) {
    _products
      ..clear()
      ..addAll(list)
      ..sort((a, b) => a.id.compareTo(b.id));
  }

  void _setClients(List<DBClient> list) {
    _clients
      ..clear()
      ..addAll(list)
      ..sort((a, b) => a.id.compareTo(b.id));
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
    if (_inMemoryOnly) {
      final newId = _categories.isEmpty ? 1 : (_categories.map((c) => c.id).reduce((a, b) => a > b ? a : b) + 1);
      // A new category goes after the others, as on the server
      final last = _categories.fold<int>(0, (m, c) => c.sortOrder > m ? c.sortOrder : m);
      final cat = DBCategory(id: newId, name: name.trim(), description: description?.trim(), sortOrder: last + 1);
      _categories.add(cat);
      return cat;
    }
    try {
      final created = await _apiClient.addCategory(name, description: description);
      _categories.add(created);
      return created;
    } catch (e) {
      dev.log('Error adding category to server: $e', name: 'DatabaseService');
      throw Exception('Error al guardar categoría en el servidor. Verifica tu conexión a Internet: $e');
    }
  }

  Future<DBCategory> updateCategory(int id, String name, {String? description}) async {
    if (_inMemoryOnly) {
      final index = _categories.indexWhere((c) => c.id == id);
      if (index == -1) throw Exception('Category with ID $id not found.');
      final cat = _categories[index];
      cat.name = name.trim();
      cat.description = description?.trim();
      return cat;
    }
    try {
      final updated = await _apiClient.updateCategory(id, name, description: description);
      final index = _categories.indexWhere((c) => c.id == id);
      if (index != -1) {
        _categories[index] = updated;
      }
      return updated;
    } catch (e) {
      dev.log('Error updating category on server: $e', name: 'DatabaseService');
      throw Exception('Error al actualizar categoría en el servidor: $e');
    }
  }

  Future<void> deleteCategory(int id) async {
    if (_inMemoryOnly) {
      _categories.removeWhere((c) => c.id == id);
      return;
    }
    try {
      await _apiClient.deleteCategory(id);
      _categories.removeWhere((c) => c.id == id);
    } catch (e) {
      dev.log('Error deleting category on server: $e', name: 'DatabaseService');
      throw Exception('Error al eliminar categoría en el servidor: $e');
    }
  }

  // --- PRODUCTS CRUD ---
  /// Products as the POS shows them: category by category in the order of
  /// the category bar, and inside each category in its saved order.
  List<DBProduct> getProducts() {
    final categoryPlace = {for (var i = 0; i < _categories.length; i++) _categories[i].id: i};
    int place(DBProduct p) {
      final categoryId = p.category?.id;
      if (categoryId == null) return 1 << 30; // no category: at the end
      return categoryPlace[categoryId] ?? (1 << 29);
    }

    final sorted = List<DBProduct>.of(_products)
      ..sort((a, b) {
        var c = place(a).compareTo(place(b));
        if (c != 0) return c;
        c = a.sortOrder.compareTo(b.sortOrder);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    return List.unmodifiable(sorted);
  }

  List<DBProduct> getProductsByCategory(int? categoryId) {
    if (categoryId == null) return getProducts();
    return getProducts().where((p) => p.category?.id == categoryId).toList();
  }

  /// Saves the order of the categories in the POS bar (ids, first to last).
  Future<void> saveCategoryOrder(List<int> ids) async {
    if (!_inMemoryOnly) await _apiClient.saveCategoryOrder(ids);
    final listed = ids.toSet();
    final ordered = [
      for (final id in ids) ..._categories.where((c) => c.id == id),
      ..._categories.where((c) => !listed.contains(c.id)),
    ];
    for (var i = 0; i < ordered.length; i++) {
      ordered[i].sortOrder = i + 1;
    }
    _categories.sort(_categoryOrder);
  }

  /// Saves the order of the products of a category (ids, first to last).
  Future<void> saveProductOrder(List<int> ids) async {
    if (!_inMemoryOnly) await _apiClient.saveProductOrder(ids);
    for (var i = 0; i < ids.length; i++) {
      for (final p in _products.where((p) => p.id == ids[i])) {
        p.sortOrder = i + 1;
      }
    }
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
    if (_inMemoryOnly) {
      final newId = _products.isEmpty ? 1 : (_products.map((p) => p.id).reduce((a, b) => a > b ? a : b) + 1);
      final p = DBProduct(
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
        // A new product goes after the others of its category, as on the server
        sortOrder: _products
                .where((other) => other.category?.id == category?.id)
                .fold<int>(0, (m, other) => other.sortOrder > m ? other.sortOrder : m) +
            1,
      );
      _products.add(p);
      return p;
    }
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
      throw Exception('Error al añadir producto en el servidor. Verifica tu conexión a Internet: $e');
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
    if (_inMemoryOnly) {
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
      throw Exception('Error al actualizar producto en el servidor: $e');
    }
  }

  Future<void> deleteProduct(int id) async {
    if (_inMemoryOnly) {
      _products.removeWhere((p) => p.id == id);
      return;
    }
    try {
      await _apiClient.deleteProduct(id);
      _products.removeWhere((p) => p.id == id);
    } catch (e) {
      dev.log('Error deleting product on server: $e', name: 'DatabaseService');
      throw Exception('Error al eliminar producto en el servidor: $e');
    }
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
    if (_inMemoryOnly) {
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
      throw Exception('Error al registrar cliente en el servidor. Verifica tu conexión a Internet: $e');
    }
  }

  Future<DBClient> updateClient(DBClient client) async {
    if (_inMemoryOnly) {
      final index = _clients.indexWhere((c) => c.id == client.id);
      if (index != -1) {
        _clients[index] = client;
      }
      return client;
    }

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
      throw Exception('Error al actualizar cliente en el servidor: $e');
    }
  }

  Future<void> deleteClient(int id) async {
    if (_inMemoryOnly) {
      _clients.removeWhere((c) => c.id == id);
      return;
    }
    try {
      await _apiClient.deleteClient(id);
      _clients.removeWhere((c) => c.id == id);
    } catch (e) {
      dev.log('Error deleting client on server: $e', name: 'DatabaseService');
      throw Exception('Error al eliminar cliente en el servidor: $e');
    }
  }

  Future<DBClient?> updateClientBalance(int clientId, double newBalance) async {
    if (_inMemoryOnly) {
      final index = _clients.indexWhere((c) => c.id == clientId);
      if (index == -1) return null;
      _clients[index].balance = newBalance;
      return _clients[index];
    }
    try {
      final updated = await _apiClient.updateClientBalance(clientId, newBalance);
      final index = _clients.indexWhere((c) => c.id == clientId);
      if (index != -1) {
        _clients[index] = updated;
      }
      return updated;
    } catch (e) {
      dev.log('Error updating client balance on server: $e', name: 'DatabaseService');
      throw Exception('Error al actualizar saldo en el servidor: $e');
    }
  }

  Future<DBClient?> recordClientPayment(int clientId, double amount) async {
    if (_inMemoryOnly) {
      final index = _clients.indexWhere((c) => c.id == clientId);
      if (index == -1) return null;
      final current = _clients[index].balance;
      final updatedVal = (current - amount).clamp(0.0, double.infinity);
      _clients[index].balance = updatedVal;
      return _clients[index];
    }
    try {
      final updated = await _apiClient.recordClientPayment(clientId, amount);
      final index = _clients.indexWhere((c) => c.id == clientId);
      if (index != -1) {
        _clients[index] = updated;
      }
      return updated;
    } catch (e) {
      dev.log('Error recording client payment on server: $e', name: 'DatabaseService');
      throw Exception('Error al registrar pago en el servidor: $e');
    }
  }

  // --- INVOICES CRUD ---
  /// All orders, the last order number at the top
  List<DBInvoice> getInvoices() {
    final list = List<DBInvoice>.from(_invoices);
    list.sort(DBInvoice.newestOrderFirst);
    return list;
  }

  List<DBInvoice> getPendingInvoices() {
    return _invoices.where((inv) => inv.status == 'pending').toList()..sort(DBInvoice.newestOrderFirst);
  }

  List<DBInvoice> getInvoicesForClient(int clientId) {
    return _invoices.where((inv) => inv.client?.id == clientId).toList()..sort(DBInvoice.newestOrderFirst);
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

  /// Returns all invoices belonging to a specific section, the last order number first
  List<DBInvoice> getInvoicesForSection(String section) {
    final cleanSection = section.trim().toUpperCase().isEmpty ? 'A' : section.trim().toUpperCase();
    return _invoices.where((inv) {
      return inv.section.toUpperCase() == cleanSection ||
          inv.invoiceNumber.toUpperCase().startsWith('$cleanSection-');
    }).toList()
      ..sort(DBInvoice.newestOrderFirst);
  }

  /// The next ticket number: one more than the highest given so far, so a
  /// number is never given twice, even after a ticket was deleted.
  /// Tickets start again at T-0001 every year: one more than this year's
  /// highest ticket. (The server gives the final number when the order is
  /// saved; this is shown before, e.g. as "Próximo Ticket".)
  int getNextTicketSequence() {
    final year = DateTime.now().year;
    var highest = 0;
    for (final inv in _invoices) {
      if (inv.ticketYear != year) continue;
      final seq = inv.ticketSequence;
      if (seq != null && seq > highest) highest = seq;
    }
    return highest + 1;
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

  /// In-memory equivalent of the backend's update_client_balance_for_invoice
  void _applyClientBalanceForInvoice(DBInvoice invoice) {
    final clientId = invoice.client?.id;
    if (clientId == null) return;
    final index = _clients.indexWhere((c) => c.id == clientId);
    if (index == -1) return;
    final client = _clients[index];
    if (invoice.paidAmount < invoice.totalAmount) {
      client.balance = client.balance + invoice.balanceDue;
    } else {
      final surplus = invoice.paidAmount - invoice.totalAmount;
      client.balance = (client.balance - surplus).clamp(0.0, double.infinity);
    }
  }

  Future<DBInvoice> createInvoice(DBInvoice invoice) async {
    if (_inMemoryOnly) {
      if (invoice.id == 0) {
        invoice.id = _invoices.isEmpty ? 1 : (_invoices.map((i) => i.id).reduce((a, b) => a > b ? a : b) + 1);
      }
      _invoices.insert(0, invoice);
      if (invoice.status == 'completed') {
        deductStockForInvoice(invoice);
        _applyClientBalanceForInvoice(invoice);
      }
      return invoice;
    }

    try {
      final created = await _apiClient.createInvoice(invoice);
      _invoices.insert(0, created);
      // Stock and client balances are updated automatically in PostgreSQL, sync them!
      _refreshProductsAndClientsSilently();
      return created;
    } catch (e) {
      dev.log('Error creating invoice on server: $e', name: 'DatabaseService');
      throw Exception('Error al registrar la venta en el servidor. Verifica tu conexión a Internet: $e');
    }
  }

  Future<DBInvoice> updateInvoice(DBInvoice invoice) async {
    if (_inMemoryOnly) {
      final index = _invoices.indexWhere((i) => i.id == invoice.id);
      if (index == -1) throw Exception('Invoice with ID ${invoice.id} not found.');
      _invoices[index] = invoice;
      return invoice;
    }

    try {
      final updated = await _saveEditedProductsFirst(invoice) ?? await _apiClient.updateInvoice(invoice);
      // Same place in the list; the id changes when the invoice had to be replaced
      final index = _invoices.indexWhere((i) => i.id == invoice.id);
      if (index != -1) {
        _invoices[index] = updated;
      } else {
        _invoices.add(updated);
      }
      _refreshProductsAndClientsSilently();
      return updated;
    } catch (e) {
      dev.log('Error updating invoice on server: $e', name: 'DatabaseService');
      throw Exception('Error al actualizar la venta en el servidor. Verifica tu conexión a Internet: $e');
    }
  }

  /// Products added or removed while a pending order was edited must reach the
  /// server before the order is completed, so stock and the customer's balance
  /// are applied once, to the final list of products.
  ///
  /// Returns null when the normal update can go ahead. Returns the saved invoice
  /// when it had to be replaced: older servers ignore edited products on update,
  /// so there the pending invoice is deleted and created again with the new
  /// products (same number, section, date and customer).
  Future<DBInvoice?> _saveEditedProductsFirst(DBInvoice invoice) async {
    final onServer = await _apiClient.getInvoice(invoice.id);
    if (onServer.status != 'pending' || _sameItems(onServer.items, invoice.items)) {
      return null;
    }

    // Store the products while the order is still pending (no stock or balance change yet)
    final saved = await _apiClient.updateInvoiceFields(invoice.id, {
      'items': invoice.items.map((e) => e.toBackendJson()).toList(),
      'subtotal': invoice.subtotal,
    });
    if (_sameItems(saved.items, invoice.items)) return null;

    dev.log(
      'Server ignored the edited products; replacing pending invoice ${invoice.invoiceNumber}',
      name: 'DatabaseService',
    );
    await _apiClient.deleteInvoice(invoice.id);
    try {
      return await _apiClient.createInvoice(invoice);
    } catch (e) {
      // Put the original pending order back so it is not lost
      try {
        final restored = await _apiClient.createInvoice(onServer);
        final index = _invoices.indexWhere((i) => i.id == invoice.id);
        if (index != -1) _invoices[index] = restored;
      } catch (restoreError) {
        dev.log('Could not restore pending invoice: $restoreError', name: 'DatabaseService');
      }
      rethrow;
    }
  }

  /// True when both lists hold the same products, quantities and prices (any order).
  static bool _sameItems(List<DBInvoiceItem> a, List<DBInvoiceItem> b) {
    if (a.length != b.length) return false;
    String key(DBInvoiceItem item) => '${item.productName.trim().toLowerCase()}|${item.quantity}|'
        '${item.unitPrice.toStringAsFixed(2)}|${item.totalPrice.toStringAsFixed(2)}';
    final keysA = a.map(key).toList()..sort();
    final keysB = b.map(key).toList()..sort();
    for (var i = 0; i < keysA.length; i++) {
      if (keysA[i] != keysB[i]) return false;
    }
    return true;
  }

  Future<void> deleteInvoice(int id) async {
    if (_inMemoryOnly) {
      _invoices.removeWhere((i) => i.id == id);
      return;
    }
    try {
      await _apiClient.deleteInvoice(id);
      _invoices.removeWhere((i) => i.id == id);
      _refreshProductsAndClientsSilently();
    } catch (e) {
      dev.log('Error deleting invoice on server: $e', name: 'DatabaseService');
      _invoices.removeWhere((i) => i.id == id);
      throw Exception('Error al eliminar la venta en el servidor: $e');
    }
  }

  void _refreshProductsAndClientsSilently() async {
    await Future.wait([
      _apiClient.getProducts().then(_setProducts).catchError((Object _) {}),
      _apiClient.getClients().then(_setClients).catchError((Object _) {}),
    ]);
  }

  // --- SETTINGS CRUD ---
  AppSettings getSettings() => _settings;

  Future<void> updateSettings(AppSettings newSettings) async {
    if (_inMemoryOnly) {
      _settings = newSettings;
      return;
    }
    try {
      final updated = await _apiClient.updateSettings(newSettings);
      _settings = updated;
    } catch (e) {
      dev.log('Error updating settings on server: $e', name: 'DatabaseService');
      throw Exception('Error al guardar ajustes en el servidor: $e');
    }
  }
}

final dbServiceProvider = Provider<LocalDatabaseService>((ref) {
  return LocalDatabaseService();
});
