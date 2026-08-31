import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../../core/widgets/app_badge.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../product/data/models/product_model.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../../billing/data/models/invoice_model.dart';
import '../../../billing/presentation/screens/invoice_history_screen.dart';
import '../controllers/pos_controller.dart';

class PendingSalesDialog extends ConsumerStatefulWidget {
  const PendingSalesDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const PendingSalesDialog(),
    );
  }

  @override
  ConsumerState<PendingSalesDialog> createState() => _PendingSalesDialogState();
}

class _PendingSalesDialogState extends ConsumerState<PendingSalesDialog> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(dbServiceProvider);
    final settings = ref.watch(settingsProvider);
    final pendingInvoices = db.getPendingInvoices();

    final filtered = _searchQuery.trim().isEmpty
        ? pendingInvoices
        : pendingInvoices.where((inv) {
            final q = _searchQuery.trim().toLowerCase();
            final matchNum = inv.invoiceNumber.toLowerCase().contains(q);
            final matchClient = inv.client?.name.toLowerCase().contains(q) ?? false;
            final matchAddress = inv.client?.fullAddress.toLowerCase().contains(q) ?? false;
            final matchPhone = inv.client?.phoneNumber.contains(q) ?? false;
            return matchNum || matchClient || matchAddress || matchPhone;
          }).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      margin: const EdgeInsets.only(top: 20),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          // Header Info
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Colors.amber,
                  child: Icon(Icons.history_outlined, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ventas Pendientes (Pending Sales)',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Seleccione una venta pendiente para cargarla al carrito o modificarla',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: AppTextField(
              hintText: 'Buscar venta pendiente por restaurante, cliente, o albarán...',
              prefixIcon: const Icon(Icons.search, size: 16),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
          const Divider(height: 1),

          // Orders List
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inbox_outlined, size: 48, color: Colors.grey[400]),
                          const SizedBox(height: 12),
                          Text(
                            _searchQuery.isEmpty ? 'No hay ventas pendientes en este momento' : 'No se encontraron ventas pendientes coincidentes',
                            style: TextStyle(color: Colors.grey[600], fontSize: 13),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final inv = filtered[index];

                      return Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(color: Colors.amber.withValues(alpha: 0.5)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    inv.invoiceNumber,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  const SizedBox(width: 8),
                                  const AppBadge(
                                    label: 'PENDIENTE',
                                    variant: AppBadgeVariant.warning,
                                  ),
                                  const Spacer(),
                                  Text(
                                    CurrencyFormatter.format(inv.totalAmount, symbol: settings.currencySymbol),
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.blueAccent),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.store, size: 14, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '${inv.client?.name ?? "Cliente General"} \u00b7 ${inv.client?.fullAddress ?? ""}',
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey[800]),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    DateFormatter.formatDateTime(inv.issueDate),
                                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                              const Divider(height: 16),
                              ...inv.items.map((item) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                                  child: Row(
                                    children: [
                                      Text('${item.quantity}x ', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                      Expanded(child: Text(item.productName, style: const TextStyle(fontSize: 12))),
                                      Text(
                                        CurrencyFormatter.format(item.totalPrice, symbol: settings.currencySymbol),
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  AppButton.outline(
                                    label: 'Ver Albarán',
                                    icon: const Icon(Icons.print_outlined, size: 14),
                                    onPressed: () {
                                      PrinterHelper.showPrintPreview(
                                        context,
                                        invoice: inv,
                                        settings: settings,
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  AppButton.outline(
                                    label: 'Modificar / Finalizar',
                                    icon: const Icon(Icons.edit_outlined, size: 14),
                                    onPressed: () {
                                      showModalBottomSheet(
                                        context: context,
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                        builder: (ctx) => FinalizeOrderSheet(invoice: inv),
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  AppButton.primary(
                                    label: 'Cargar Venta',
                                    icon: const Icon(Icons.shopping_cart_outlined, size: 14),
                                    onPressed: () {
                                      _loadInvoiceIntoCart(ref, inv, context);
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _loadInvoiceIntoCart(WidgetRef ref, DBInvoice invoice, BuildContext context) {
    final posNotifier = ref.read(posControllerProvider.notifier);
    posNotifier.clearCart();

    if (invoice.client != null) {
      posNotifier.selectClient(invoice.client!);
    }

    for (final item in invoice.items) {
      final dummyProduct = DBProduct(
        id: 0,
        name: item.productName,
        price: item.unitPrice,
      );
      posNotifier.addProductToCart(dummyProduct);
      posNotifier.updateProductQuantity(dummyProduct.id, item.quantity);
      posNotifier.updateProductPrice(dummyProduct.id, item.unitPrice);
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Venta pendiente cargada al carrito: ${invoice.invoiceNumber}')),
    );
  }
}
