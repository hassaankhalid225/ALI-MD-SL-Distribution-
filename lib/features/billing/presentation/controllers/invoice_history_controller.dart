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

  void loadAll() {
    loadInvoices();
  }
}

final invoiceHistoryProvider = StateNotifierProvider<InvoiceHistoryNotifier, List<DBInvoice>>((ref) {
  return InvoiceHistoryNotifier(ref);
});

final invoiceSearchQueryProvider = StateProvider<String>((ref) => '');

final filteredInvoiceHistoryProvider = Provider<List<DBInvoice>>((ref) {
  final query = ref.watch(invoiceSearchQueryProvider);
  final db = ref.read(dbServiceProvider);
  return db.searchInvoices(query);
});
