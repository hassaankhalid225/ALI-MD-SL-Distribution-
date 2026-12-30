import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../data/models/invoice_model.dart';

class InvoiceHistoryNotifier extends StateNotifier<List<DBInvoice>> {
  final Ref ref;

  InvoiceHistoryNotifier(this.ref) : super([]) {
    loadInvoices();
  }

  void loadInvoices() {
    final db = ref.read(dbServiceProvider);
    state = db.getInvoices();
  }

  void loadPendingInvoices() {
    final db = ref.read(dbServiceProvider);
    state = db.getPendingInvoices();
  }

  Future<void> deleteInvoice(int id) async {
    final db = ref.read(dbServiceProvider);
    await db.deleteInvoice(id);
    loadInvoices();
  }

  void loadAll() {
    loadInvoices();
  }
}

final invoiceHistoryProvider = StateNotifierProvider<InvoiceHistoryNotifier, List<DBInvoice>>((ref) {
  return InvoiceHistoryNotifier(ref);
});

final pendingInvoicesCountProvider = Provider<int>((ref) {
  final invoices = ref.watch(invoiceHistoryProvider);
  return invoices.where((i) => i.status == 'pending').length;
});

// Cleared when the orders screen closes: a search left over from before hid
// orders (pending ones too) while the search box looked empty.
final invoiceSearchQueryProvider = StateProvider.autoDispose<String>((ref) => '');

final filteredInvoiceHistoryProvider = Provider.autoDispose<List<DBInvoice>>((ref) {
  final query = ref.watch(invoiceSearchQueryProvider).trim().toLowerCase();
  final allInvoices = ref.watch(invoiceHistoryProvider);
  if (query.isEmpty) return allInvoices;
  return allInvoices.where((inv) {
    final matchNum = inv.invoiceNumber.toLowerCase().contains(query);
    final matchTicket = inv.ticketNumber?.toLowerCase().contains(query) ?? false;
    final matchClient = inv.client?.name.toLowerCase().contains(query) ?? false;
    final matchPhone = inv.client?.phoneNumber.contains(query) ?? false;
    return matchNum || matchTicket || matchClient || matchPhone;
  }).toList();
});
