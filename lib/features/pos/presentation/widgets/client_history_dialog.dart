import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../../core/widgets/app_badge.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../client/data/models/client_model.dart';
import '../../../product/data/models/product_model.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../../billing/data/models/invoice_model.dart';
import '../controllers/pos_controller.dart';

class ClientHistoryDialog extends ConsumerStatefulWidget {
  final DBClient client;

  const ClientHistoryDialog({super.key, required this.client});

  static Future<void> show(BuildContext context, DBClient client) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ClientHistoryDialog(client: client),
    );
  }

  @override
  ConsumerState<ClientHistoryDialog> createState() => _ClientHistoryDialogState();
}

class _ClientHistoryDialogState extends ConsumerState<ClientHistoryDialog> {
  String _searchQuery = '';
  int _tabIndex = 0; // 0 = All, 1 = Facturas, 2 = Tickets

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(dbServiceProvider);
    final settings = ref.watch(settingsProvider);
    final allInvoices = db.getInvoicesForClient(widget.client.id);

    List<DBInvoice> tabInvoices;
    if (_tabIndex == 1) {
      tabInvoices = allInvoices.where((inv) => inv.status == 'completed' && (inv.ticketNumber != null)).toList();
    } else if (_tabIndex == 2) {
      tabInvoices = allInvoices.where((inv) => inv.status == 'pending' || inv.ticketNumber == null).toList();
    } else {
      tabInvoices = allInvoices;
    }

    final filteredInvoices = _searchQuery.trim().isEmpty
        ? tabInvoices
        : tabInvoices.where((inv) {
            final q = _searchQuery.trim().toLowerCase();
            final matchNum = inv.invoiceNumber.toLowerCase().contains(q);
            final matchTicket = inv.ticketNumber?.toLowerCase().contains(q) ?? false;
            final matchItem = inv.items.any((item) => item.productName.toLowerCase().contains(q));
            return matchNum || matchTicket || matchItem;
          }).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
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
                  backgroundColor: Colors.blueAccent,
                  child: Icon(Icons.person, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.client.name,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Teléfono: ${widget.client.phoneNumber} \u00b7 ${widget.client.fullAddress}',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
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

          // Profile details card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      children: [
                        _profileItem('Población', widget.client.city.isEmpty ? 'N/A' : widget.client.city),
                        _profileItem('Código Postal', widget.client.postalCode.isEmpty ? 'N/A' : widget.client.postalCode),
                        _profileItem('Dirección', widget.client.fullAddress.isEmpty ? 'N/A' : widget.client.fullAddress),
                        _profileItem('Teléfono 1', widget.client.phoneNumber.isEmpty ? 'N/A' : widget.client.phoneNumber),
                        _profileItem('Documento', (widget.client.cnic ?? '').isEmpty ? 'N/A' : widget.client.cnic!),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Divider(height: 1),

          // Tabs: Facturas / Tickets
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _tabButton('Todos', 0),
                const SizedBox(width: 8),
                _tabButton('Facturas', 1),
                const SizedBox(width: 8),
                _tabButton('Tickets', 2),
              ],
            ),
          ),
          const Divider(height: 1),

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: AppTextField(
              hintText: 'Buscar por albarán, ticket o producto comprados...',
              prefixIcon: const Icon(Icons.search, size: 16),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
          const Divider(height: 1),

          // Orders List
          Expanded(
            child: filteredInvoices.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history, size: 48, color: Colors.grey[400]),
                          const SizedBox(height: 12),
                          Text(
                            _searchQuery.isEmpty ? 'No hay pedidos anteriores registrados para este cliente' : 'No se encontraron pedidos coincidentes',
                            style: TextStyle(color: Colors.grey[600], fontSize: 13),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredInvoices.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final inv = filteredInvoices[index];
                      final isPending = inv.status == 'pending';

                      return Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
                        ),
                        child: ExpansionTile(
                          title: Row(
                            children: [
                              Text(
                                isPending ? inv.invoiceNumber : (inv.ticketNumber ?? inv.invoiceNumber),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const SizedBox(width: 8),
                              AppBadge(
                                label: isPending ? 'PENDIENTE' : 'COMPLETADO',
                                variant: isPending ? AppBadgeVariant.warning : AppBadgeVariant.secondary,
                              ),
                              const Spacer(),
                              Text(
                                CurrencyFormatter.format(inv.totalAmount, symbol: settings.currencySymbol),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.blueAccent),
                              ),
                            ],
                          ),
                          subtitle: Text(
                            DateFormatter.formatDateTime(inv.issueDate),
                            style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                          ),
                          children: [
                            const Divider(height: 1),
                            Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Productos comprados anteriormente:',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 6),
                                  ...inv.items.map((item) {
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 3.0),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${item.quantity}x  ${item.productName}',
                                              style: const TextStyle(fontSize: 12),
                                            ),
                                          ),
                                          Text(
                                            '${CurrencyFormatter.format(item.unitPrice, symbol: settings.currencySymbol)}  =  ${CurrencyFormatter.format(item.totalPrice, symbol: settings.currencySymbol)}',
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
                                        label: 'Reimprimir / Ver',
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
                                      AppButton.primary(
                                        label: 'Cargar al Carrito',
                                        icon: const Icon(Icons.shopping_cart_outlined, size: 14),
                                        onPressed: () {
                                          final posNotifier = ref.read(posControllerProvider.notifier);
                                          posNotifier.clearCart();
                                          posNotifier.selectClient(widget.client);

                                          for (final item in inv.items) {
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
                                            SnackBar(content: Text('Productos cargados al carrito para ${widget.client.name}')),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _tabButton(String label, int index) {
    final isSelected = _tabIndex == index;
    return InkWell(
      onTap: () => setState(() => _tabIndex = index),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blueAccent : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? Colors.blueAccent : Colors.grey.shade400),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }

  Widget _profileItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10, color: Colors.grey[500]),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
