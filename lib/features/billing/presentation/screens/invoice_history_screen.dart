import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../../core/widgets/app_badge.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/database/isar_service.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../../pos/presentation/controllers/pos_controller.dart';
import '../controllers/invoice_history_controller.dart';
import '../../data/models/invoice_item_model.dart';
import '../../data/models/invoice_model.dart';

class InvoiceHistoryScreen extends ConsumerStatefulWidget {
  const InvoiceHistoryScreen({super.key});

  @override
  ConsumerState<InvoiceHistoryScreen> createState() => _InvoiceHistoryScreenState();
}

class _InvoiceHistoryScreenState extends ConsumerState<InvoiceHistoryScreen> {
  bool _showPendingOnly = false;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final isDark = context.isDarkMode;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    final allInvoices = ref.watch(filteredInvoiceHistoryProvider);
    final invoices = _showPendingOnly
        ? allInvoices.where((inv) => inv.status == 'pending').toList()
        : allInvoices;

    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isMobile) ...[
              Text('Historial de Pedidos', style: AppTypography.heading(textPrimary).copyWith(fontSize: 20)),
              const SizedBox(height: 4),
              Text('Buscar, revisar y finalizar pedidos pendientes.', style: AppTypography.caption(textMuted)),
              const SizedBox(height: 12),
              AppTextField(
                hintText: 'Buscar por numero, cliente, telefono...',
                prefixIcon: const Icon(Icons.search, size: 16),
                onChanged: (val) {
                  ref.read(invoiceSearchQueryProvider.notifier).state = val;
                },
              ),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Historial de Pedidos', style: AppTypography.heading(textPrimary).copyWith(fontSize: 22)),
                      const SizedBox(height: 4),
                      Text('Buscar, revisar y finalizar pedidos pendientes y completados.', style: AppTypography.caption(textMuted)),
                    ],
                  ),
                  SizedBox(
                    width: 320,
                    child: AppTextField(
                      hintText: 'Buscar por numero, ticket, cliente, telefono...',
                      prefixIcon: const Icon(Icons.search, size: 16),
                      onChanged: (val) {
                        ref.read(invoiceSearchQueryProvider.notifier).state = val;
                      },
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),

            // Filter toggle
            Row(
              children: [
                FilterChip(
                  label: Text(_showPendingOnly ? 'Pendientes' : 'Todos'),
                  selected: _showPendingOnly,
                  onSelected: (selected) {
                    setState(() => _showPendingOnly = selected);
                  },
                  selectedColor: AppColors.warning.withValues(alpha: 0.2),
                ),
                const SizedBox(width: 8),
                Text(
                  '${invoices.length} pedidos',
                  style: AppTypography.caption(textMuted),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Divider(height: 1, color: border),
            const SizedBox(height: 12),

            Expanded(
              child: invoices.isEmpty
                  ? EmptyState(
                      title: _showPendingOnly ? 'No hay pedidos pendientes' : 'No se encontraron pedidos',
                      message: _showPendingOnly
                          ? 'Todos los pedidos han sido finalizados.'
                          : 'Los pedidos completados y pendientes apareceran aqui.',
                      icon: Icons.receipt_long_outlined,
                    )
                  : ListView.separated(
                      itemCount: invoices.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final invoice = invoices[index];
                        final clientName = invoice.client?.name ?? 'Cliente General';
                        final itemCount = invoice.items.fold(0, (sum, i) => sum + i.quantity);
                        final isPending = invoice.status == 'pending';

                        if (isMobile) {
                          return _buildMobileCard(context, ref, invoice, clientName, itemCount, isPending, settings, isDark, textPrimary, textMuted);
                        }
                        return _buildDesktopCard(context, ref, invoice, clientName, itemCount, isPending, settings, isDark, textPrimary, textMuted);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileCard(BuildContext context, WidgetRef ref, DBInvoice invoice, String clientName, int itemCount, bool isPending, dynamic settings, bool isDark, Color textPrimary, Color textMuted) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.receipt_long_outlined, size: 18, color: isPending ? AppColors.warning : (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isPending ? invoice.invoiceNumber : (invoice.ticketNumber ?? invoice.invoiceNumber),
                    style: AppTypography.body(textPrimary).copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                AppBadge(
                  label: isPending ? 'PENDIENTE' : 'COMPLETADO',
                  variant: isPending ? AppBadgeVariant.warning : AppBadgeVariant.secondary,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('$clientName \u00b7 $itemCount artculos', style: AppTypography.caption(textMuted)),
            Text(DateFormatter.formatDateTime(invoice.issueDate), style: AppTypography.caption(textMuted)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol),
                  style: AppTypography.mono(
                    isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  children: [
                    if (isPending) ...[
                      AppButton.outline(
                        label: 'Reimprimir',
                        icon: const Icon(Icons.print_outlined, size: 16),
                        onPressed: () {
                          PrinterHelper.showPrintPreview(
                            context,
                            invoice: invoice,
                            settings: settings,
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      AppButton.primary(
                        label: 'Finalizar',
                        icon: const Icon(Icons.check_circle_outline, size: 16),
                        onPressed: () => _finalizeOrder(context, ref, invoice),
                      ),
                    ] else ...[
                      AppButton.outline(
                        label: 'Reimprimir',
                        icon: const Icon(Icons.print_outlined, size: 16),
                        onPressed: () {
                          PrinterHelper.showPrintPreview(
                            context,
                            invoice: invoice,
                            settings: settings,
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopCard(BuildContext context, WidgetRef ref, DBInvoice invoice, String clientName, int itemCount, bool isPending, dynamic settings, bool isDark, Color textPrimary, Color textMuted) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            Icon(Icons.receipt_long_outlined, color: isPending ? AppColors.warning : (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        isPending ? invoice.invoiceNumber : (invoice.ticketNumber ?? invoice.invoiceNumber),
                        style: AppTypography.body(textPrimary).copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 8),
                      AppBadge(
                        label: isPending ? 'PENDIENTE' : 'COMPLETADO',
                        variant: isPending ? AppBadgeVariant.warning : AppBadgeVariant.secondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Cliente: $clientName \u00b7 $itemCount artculos \u00b7 ${DateFormatter.formatDateTime(invoice.issueDate)}',
                    style: AppTypography.caption(textMuted),
                  ),
                ],
              ),
            ),
            Text(
              CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol),
              style: AppTypography.mono(
                isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 16),
            if (isPending) ...[
              AppButton.outline(
                label: 'Reimprimir',
                icon: const Icon(Icons.print_outlined, size: 16),
                onPressed: () {
                  PrinterHelper.showPrintPreview(
                    context,
                    invoice: invoice,
                    settings: settings,
                  );
                },
              ),
              const SizedBox(width: 8),
              AppButton.primary(
                label: 'Finalizar Pedido',
                icon: const Icon(Icons.check_circle_outline, size: 16),
                onPressed: () => _finalizeOrder(context, ref, invoice),
              ),
            ] else ...[
              AppButton.outline(
                label: 'Reimprimir',
                icon: const Icon(Icons.print_outlined, size: 16),
                onPressed: () {
                  PrinterHelper.showPrintPreview(
                    context,
                    invoice: invoice,
                    settings: settings,
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _finalizeOrder(BuildContext context, WidgetRef ref, DBInvoice pendingInvoice) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => FinalizeOrderSheet(invoice: pendingInvoice),
    );
  }
}

class FinalizeOrderSheet extends ConsumerStatefulWidget {
  final DBInvoice invoice;
  const FinalizeOrderSheet({super.key, required this.invoice});

  @override
  ConsumerState<FinalizeOrderSheet> createState() => FinalizeOrderSheetState();
}

class FinalizeOrderSheetState extends ConsumerState<FinalizeOrderSheet> {
  late List<FinalizeEditableItem> _items;

  @override
  void initState() {
    super.initState();
    _items = widget.invoice.items
        .map((item) => FinalizeEditableItem(
              item: item,
              keep: true,
              quantity: item.quantity,
              price: item.unitPrice,
            ))
        .toList();
  }

  @override
  void dispose() {
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  double get _calculateRevisedTotal {
    return _items.where((i) => i.keep).fold(0.0, (sum, i) => sum + (i.quantity * i.price));
  }

  void _showAddProductDialog() {
    final db = ref.read(dbServiceProvider);
    final allProducts = db.getProducts();
    String searchQuery = '';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filteredProducts = searchQuery.trim().isEmpty
                ? allProducts
                : allProducts.where((p) => p.name.toLowerCase().contains(searchQuery.trim().toLowerCase()) || (p.sku?.toLowerCase().contains(searchQuery.trim().toLowerCase()) ?? false)).toList();

            return AlertDialog(
              title: const Text('Añadir Producto al Pedido', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: 400,
                height: 380,
                child: Column(
                  children: [
                    TextField(
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'Buscar producto por nombre o SKU...',
                        prefixIcon: Icon(Icons.search, size: 18),
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (val) {
                        setModalState(() => searchQuery = val);
                      },
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: filteredProducts.isEmpty
                          ? const Center(child: Text('No se encontraron productos', style: TextStyle(fontSize: 12, color: Colors.grey)))
                          : ListView.separated(
                              itemCount: filteredProducts.length,
                              separatorBuilder: (_, __) => const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final p = filteredProducts[index];
                                return ListTile(
                                  dense: true,
                                  title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  subtitle: Text(p.sku != null && p.sku!.isNotEmpty ? 'SKU: ${p.sku}' : 'Precio: €${p.price.toStringAsFixed(2)}'),
                                  trailing: Text('€${p.price.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                                  onTap: () {
                                    final newItem = DBInvoiceItem(
                                      productName: p.name,
                                      unitPrice: p.price,
                                      quantity: 1,
                                      totalPrice: p.price,
                                    );
                                    setState(() {
                                      _items.add(FinalizeEditableItem(
                                        item: newItem,
                                        keep: true,
                                        quantity: 1,
                                        price: p.price,
                                      ));
                                    });
                                    Navigator.pop(context);
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final revisedTotal = _calculateRevisedTotal;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      margin: const EdgeInsets.only(top: 30),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Finalizar Pedido: ${widget.invoice.invoiceNumber}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Ajuste cantidades, añada productos o desmarque devueltos antes de finalizar.',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _showAddProductDialog,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Añadir Producto', style: TextStyle(fontSize: 12)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber[700],
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                return CheckboxListTile(
                  value: item.keep,
                  onChanged: (val) {
                    setState(() => item.keep = val ?? false);
                  },
                  title: Text(
                    item.item.productName,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration: item.keep ? null : TextDecoration.lineThrough,
                      color: item.keep ? null : Colors.grey,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 70,
                          child: TextField(
                            enabled: item.keep,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Cant.',
                              isDense: true,
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            ),
                            controller: item.quantityController,
                            onChanged: (val) {
                              final q = int.tryParse(val);
                              if (q != null && q > 0) {
                                setState(() => item.quantity = q);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 90,
                          child: TextField(
                            enabled: item.keep,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Precio',
                              isDense: true,
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            ),
                            controller: item.priceController,
                            onChanged: (val) {
                              final p = double.tryParse(val);
                              if (p != null && p >= 0) {
                                setState(() => item.price = p);
                              }
                            },
                          ),
                        ),
                        const Spacer(),
                        Text(
                          CurrencyFormatter.format(item.keep ? (item.quantity * item.price) : 0.0, symbol: settings.currencySymbol),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: item.keep ? null : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Nuevo Total:', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                Text(
                  CurrencyFormatter.format(revisedTotal, symbol: settings.currencySymbol),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
            child: Row(
              children: [
                Expanded(
                  child: AppButton.ghost(
                    label: 'Cancelar',
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppButton.primary(
                    label: 'Confirmar y Finalizar',
                    icon: const Icon(Icons.check, size: 16),
                    onPressed: () {
                      final revisedItems = _items
                          .where((ei) => ei.keep)
                          .map((ei) => DBInvoiceItem(
                                productName: ei.item.productName,
                                unitPrice: ei.price,
                                quantity: ei.quantity,
                                discount: ei.item.discount,
                                totalPrice: ei.price * ei.quantity,
                              ))
                          .toList();

                      if (revisedItems.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Debe mantener al menos un articulo en la factura'),
                            backgroundColor: Colors.orange,
                          ),
                        );
                        return;
                      }

                      ref.read(posControllerProvider.notifier).finalizePendingOrder(
                            context,
                            widget.invoice,
                            revisedItems: revisedItems,
                          );
                      Navigator.pop(context);
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class FinalizeEditableItem {
  final DBInvoiceItem item;
  bool keep;
  int quantity;
  double price;
  late final TextEditingController quantityController;
  late final TextEditingController priceController;

  FinalizeEditableItem({
    required this.item,
    required this.keep,
    required this.quantity,
    required this.price,
  }) {
    quantityController = TextEditingController(text: '$quantity');
    priceController = TextEditingController(text: price.toStringAsFixed(2));
  }

  void dispose() {
    quantityController.dispose();
    priceController.dispose();
  }
}
