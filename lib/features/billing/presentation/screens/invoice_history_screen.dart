import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_reload_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/database/isar_service.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../../pos/presentation/controllers/pos_controller.dart';
import '../../../client/presentation/widgets/daily_sales_view.dart';
import 'package:go_router/go_router.dart';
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
  String? _selectedSection; // null = all sections
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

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

    // Extract available sections from invoices
    final availableSections = <String>{};
    for (final inv in allInvoices) {
      if (inv.section.isNotEmpty) {
        availableSections.add(inv.section.toUpperCase());
      } else {
        final parts = inv.invoiceNumber.split('-');
        if (parts.length >= 2 && parts.first.length == 1) {
          availableSections.add(parts.first.toUpperCase());
        }
      }
    }
    final sortedSections = availableSections.toList()..sort();

    final sectionFiltered = _selectedSection == null
        ? allInvoices
        : allInvoices.where((inv) {
            final invSec = inv.section.toUpperCase();
            final matchesField = invSec == _selectedSection!.toUpperCase();
            final matchesPrefix = inv.invoiceNumber.toUpperCase().startsWith('${_selectedSection!.toUpperCase()}-');
            return matchesField || matchesPrefix;
          }).toList();

    final invoices = _showPendingOnly
        ? sectionFiltered.where((inv) => inv.status == 'pending').toList()
        : sectionFiltered;

    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isMobile) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Order History', style: AppTypography.heading(textPrimary).copyWith(fontSize: 20)),
                        const SizedBox(height: 4),
                        Text('Search, review, and finalize pending orders.', style: AppTypography.caption(textMuted)),
                      ],
                    ),
                  ),
                  const AppReloadButton.compact(),
                ],
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _search,
                hintText: 'Search by number, customer, phone...',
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
                      Text('Order History', style: AppTypography.heading(textPrimary).copyWith(fontSize: 22)),
                      const SizedBox(height: 4),
                      Text('Search, review, and finalize pending and completed orders.', style: AppTypography.caption(textMuted)),
                    ],
                  ),
                  Row(
                    children: [
                      const AppReloadButton(),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 300,
                        child: AppTextField(
                          controller: _search,
                          hintText: 'Search by number, ticket, customer, phone...',
                          prefixIcon: const Icon(Icons.search, size: 16),
                          onChanged: (val) {
                            ref.read(invoiceSearchQueryProvider.notifier).state = val;
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),

            // Spanish POS Metrics Bar
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFF6CA38), width: 1.0),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.receipt_long_outlined, size: 16, color: Color(0xFF92400E)),
                      const SizedBox(width: 6),
                      Text(
                        'Total Orders: ${allInvoices.length}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEDD5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFDBA74), width: 1.0),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.pending_actions_outlined, size: 16, color: Color(0xFF9A3412)),
                      const SizedBox(width: 6),
                      Text(
                        'Pending: ${allInvoices.where((i) => i.status == "pending").length}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF9A3412)),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.payments_outlined, size: 16, color: Color(0xFF4ADE80)),
                      const SizedBox(width: 6),
                      Text(
                        'Total Sales: ${CurrencyFormatter.format(allInvoices.fold(0.0, (sum, i) => sum + i.totalAmount), symbol: settings.currencySymbol)}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                ..._buildTodayChips(settings.currencySymbol, border),
              ],
            ),
            const SizedBox(height: 12),

            // Filter toggles: Status + Sections
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: Text(
                      _showPendingOnly ? 'Pending Orders' : 'All Statuses',
                      style: TextStyle(
                        fontWeight: _showPendingOnly ? FontWeight.bold : FontWeight.w500,
                        color: _showPendingOnly ? (isDark ? AppColors.darkOnSecondary : Colors.white) : null,
                      ),
                    ),
                    selected: _showPendingOnly,
                    onSelected: (selected) {
                      setState(() => _showPendingOnly = selected);
                    },
                    selectedColor: isDark ? AppColors.darkSecondary : const Color(0xFF18181B),
                    side: _showPendingOnly
                        ? null
                        : BorderSide(color: border),
                  ),
                  if (sortedSections.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(height: 20, width: 1, color: border),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(
                        'All Sections',
                        style: TextStyle(
                          fontWeight: _selectedSection == null ? FontWeight.bold : FontWeight.w500,
                          color: _selectedSection == null ? (isDark ? AppColors.darkOnSecondary : Colors.white) : null,
                        ),
                      ),
                      selected: _selectedSection == null,
                      onSelected: (selected) {
                        if (selected) setState(() => _selectedSection = null);
                      },
                      selectedColor: isDark ? AppColors.darkSecondary : const Color(0xFF18181B),
                      side: _selectedSection == null
                          ? null
                          : BorderSide(color: border),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                    ),
                    for (final sec in sortedSections) ...[
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: Text(
                          'Section $sec',
                          style: TextStyle(
                            fontWeight: _selectedSection == sec ? FontWeight.bold : FontWeight.w500,
                            color: _selectedSection == sec ? (isDark ? AppColors.darkOnSecondary : Colors.white) : null,
                          ),
                        ),
                        selected: _selectedSection == sec,
                        onSelected: (selected) {
                          setState(() => _selectedSection = selected ? sec : null);
                        },
                        selectedColor: isDark ? AppColors.darkSecondary : const Color(0xFF18181B),
                        side: _selectedSection == sec
                            ? null
                            : BorderSide(color: border),
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                      ),
                    ],
                  ],
                  const SizedBox(width: 12),
                  Text(
                    '${invoices.length} orders',
                    style: AppTypography.caption(textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Divider(height: 1, color: border),
            const SizedBox(height: 12),

            Expanded(
              child: invoices.isEmpty
                  ? EmptyState(
                      title: _showPendingOnly ? 'No pending orders' : 'No orders found',
                      message: _showPendingOnly
                          ? 'All orders have been completed and finalized.'
                          : 'Completed and pending orders will appear here.',
                      icon: Icons.receipt_long_outlined,
                    )
                  : ListView.separated(
                      itemCount: invoices.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final invoice = invoices[index];
                        final clientName = invoice.client?.name ?? 'General Customer';
                        final itemCount = invoice.items.fold(0, (sum, i) => sum + i.quantity);
                        final isPending = invoice.status == 'pending';

                        if (isMobile) {
                          return _buildMobileCard(context, ref, invoice, clientName, itemCount, isPending, settings, isDark, textPrimary, textMuted, border);
                        }
                        return _buildDesktopCard(context, ref, invoice, clientName, itemCount, isPending, settings, isDark, textPrimary, textMuted, border);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileCard(BuildContext context, WidgetRef ref, DBInvoice invoice, String clientName, int itemCount, bool isPending, dynamic settings, bool isDark, Color textPrimary, Color textMuted, Color border) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isPending ? const Color(0xFFF6CA38) : border,
          width: isPending ? 1.2 : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Spanish POS Accent Bar
            Container(
              width: 5,
              color: isPending ? const Color(0xFFF6CA38) : const Color(0xFF334155),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 18,
                          color: isPending ? const Color(0xFFD97706) : const Color(0xFF334155),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Row(
                            children: [
                              Text(
                                invoice.invoiceNumber,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
                              ),
                              if (invoice.ticketNumber != null) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF6CA38),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: const Color(0xFFD97706), width: 0.8),
                                  ),
                                  child: Text(
                                    invoice.ticketNumber!,
                                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: isPending ? const Color(0xFFFEF3C7) : const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: isPending ? const Color(0xFFF6CA38) : const Color(0xFF86EFAC),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            isPending ? 'PENDING' : 'COMPLETED',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isPending ? const Color(0xFF92400E) : const Color(0xFF166534),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('$clientName \u00b7 $itemCount items', style: AppTypography.caption(textMuted)),
                    Text(DateFormatter.formatDateTime(invoice.issueDate), style: AppTypography.caption(textMuted)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol),
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
                        Row(
                          children: [
                            AppButton.outline(
                              label: 'Reprint',
                              icon: const Icon(Icons.print_outlined, size: 16),
                              onPressed: () async {
                                final edit = await PrinterHelper.showPrintPreview(
                                  context,
                                  invoice: invoice,
                                  settings: settings,
                                  allowEdit: invoice.status == 'pending',
                                );
                                if (edit && context.mounted) _finalizeOrder(context, ref, invoice);
                              },
                            ),
                            const SizedBox(width: 8),
                            AppButton.outline(
                              label: 'Share',
                              icon: const Icon(Icons.share_outlined, size: 16),
                              onPressed: () {
                                PrinterHelper.shareInvoice(
                                  invoice: invoice,
                                  settings: settings,
                                  context: context,
                                );
                              },
                            ),
                            if (isPending) ...[
                              const SizedBox(width: 6),
                              AppButton.destructive(
                                label: 'Cancel',
                                icon: const Icon(Icons.delete_outline, size: 14),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                fontSize: 12,
                                onPressed: () => _deletePendingOrder(context, ref, invoice),
                              ),
                              const SizedBox(width: 6),
                              AppButton.primary(
                                label: 'Edit in POS',
                                icon: const Icon(Icons.edit_note_outlined, size: 14),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                fontSize: 12,
                                onPressed: () => _finalizeOrder(context, ref, invoice),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopCard(BuildContext context, WidgetRef ref, DBInvoice invoice, String clientName, int itemCount, bool isPending, dynamic settings, bool isDark, Color textPrimary, Color textMuted, Color border) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isPending ? const Color(0xFFF6CA38) : border,
          width: isPending ? 1.2 : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Spanish POS Accent Bar
            Container(
              width: 5,
              color: isPending ? const Color(0xFFF6CA38) : const Color(0xFF334155),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isPending ? const Color(0xFFFEF3C7) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(
                        Icons.receipt_long_outlined,
                        size: 20,
                        color: isPending ? const Color(0xFFD97706) : const Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                invoice.invoiceNumber,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F172A)),
                              ),
                              if (invoice.ticketNumber != null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF6CA38),
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(color: const Color(0xFFD97706), width: 0.8),
                                  ),
                                  child: Text(
                                    invoice.ticketNumber!,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isPending ? const Color(0xFFFEF3C7) : const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: isPending ? const Color(0xFFF6CA38) : const Color(0xFF86EFAC),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  isPending ? 'PENDING' : 'COMPLETED',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: isPending ? const Color(0xFF92400E) : const Color(0xFF166534),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Customer: $clientName \u00b7 $itemCount items \u00b7 ${DateFormatter.formatDateTime(invoice.issueDate)}',
                            style: AppTypography.caption(textMuted),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        color: Color(0xFF1E3A8A),
                        fontSize: 16.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 16),
                    AppButton.outline(
                      label: 'Reprint',
                      icon: const Icon(Icons.print_outlined, size: 16),
                      onPressed: () async {
                        final edit = await PrinterHelper.showPrintPreview(
                          context,
                          invoice: invoice,
                          settings: settings,
                          allowEdit: invoice.status == 'pending',
                        );
                        if (edit && context.mounted) _finalizeOrder(context, ref, invoice);
                      },
                    ),
                    const SizedBox(width: 8),
                    AppButton.outline(
                      label: 'Share',
                      icon: const Icon(Icons.share_outlined, size: 16),
                      onPressed: () {
                        PrinterHelper.shareInvoice(
                          invoice: invoice,
                          settings: settings,
                          context: context,
                        );
                      },
                    ),
                    if (isPending) ...[
                      const SizedBox(width: 8),
                      AppButton.destructive(
                        label: 'Cancel Order',
                        icon: const Icon(Icons.delete_outline, size: 16),
                        onPressed: () => _deletePendingOrder(context, ref, invoice),
                      ),
                      const SizedBox(width: 8),
                      AppButton.primary(
                        label: 'Edit in POS',
                        icon: const Icon(Icons.edit_note_outlined, size: 16),
                        onPressed: () => _finalizeOrder(context, ref, invoice),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Today's sales next to the totals, with what was taken in cash and by card.
  /// Pending orders are part of the day's total but nothing was charged yet.
  List<Widget> _buildTodayChips(String currency, Color border) {
    final today = DailySalesSummary.of(
      invoicesOfDay(ref.watch(invoiceHistoryProvider), DateTime.now()),
    );
    String money(double value) => CurrencyFormatter.format(value, symbol: currency);
    final byMethod = today.collectedByMethod;
    final orders = today.salesCount + today.pendingCount;

    return [
      Container(width: 1, height: 30, color: border),
      _MetricChip(
        icon: Icons.today_outlined,
        label: "Today's Sales: ${money(today.salesTotal + today.pendingTotal)}  ($orders)",
        foreground: Colors.white,
        background: const Color(0xFF166534),
      ),
      _MetricChip(
        icon: Icons.payments_outlined,
        label: 'Cash: ${money(byMethod['Cash'] ?? 0)}',
        foreground: const Color(0xFF166534),
        background: const Color(0xFFDCFCE7),
        borderColor: const Color(0xFF86EFAC),
      ),
      _MetricChip(
        icon: Icons.credit_card_outlined,
        label: 'Card: ${money(byMethod['Card'] ?? 0)}',
        foreground: const Color(0xFF1E40AF),
        background: const Color(0xFFDBEAFE),
        borderColor: const Color(0xFF93C5FD),
      ),
      for (final entry in byMethod.entries)
        if (entry.key != 'Cash' && entry.key != 'Card')
          _MetricChip(
            icon: Icons.account_balance_outlined,
            label: '${entry.key}: ${money(entry.value)}',
            foreground: const Color(0xFF334155),
            background: const Color(0xFFF1F5F9),
            borderColor: const Color(0xFFCBD5E1),
          ),
      if (today.onCredit > 0)
        _MetricChip(
          icon: Icons.schedule_outlined,
          label: 'On Credit: ${money(today.onCredit)}',
          foreground: const Color(0xFF991B1B),
          background: const Color(0xFFFEE2E2),
          borderColor: const Color(0xFFFCA5A5),
        ),
      if (today.pendingCount > 0)
        _MetricChip(
          icon: Icons.pending_actions_outlined,
          label: 'Pending Today: ${money(today.pendingTotal)}  (${today.pendingCount})',
          foreground: const Color(0xFF9A3412),
          background: const Color(0xFFFFEDD5),
          borderColor: const Color(0xFFFDBA74),
        ),
    ];
  }

  void _finalizeOrder(BuildContext context, WidgetRef ref, DBInvoice pendingInvoice) {
    final db = ref.read(dbServiceProvider);
    ref.read(posControllerProvider.notifier).loadPendingInvoice(pendingInvoice, db);
    context.go('/');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Loaded pending order ${pendingInvoice.invoiceNumber} to POS. You can edit items or finalize.'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _deletePendingOrder(BuildContext context, WidgetRef ref, DBInvoice pendingInvoice) async {
    final confirm = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AppBottomSheet(
        title: '¿Cancelar y eliminar pedido pendiente?',
        content: Text(
          '¿Deseas cancelar y eliminar definitivamente este pedido pendiente (${pendingInvoice.invoiceNumber})? Se borrará de la lista de pedidos.',
        ),
        actions: [
          AppButton.ghost(label: 'No', onPressed: () => Navigator.pop(ctx, false)),
          const SizedBox(width: 8),
          AppButton.destructive(label: 'Sí, Eliminar', onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      try {
        final db = ref.read(dbServiceProvider);
        await db.deleteInvoice(pendingInvoice.id);
        ref.read(invoiceHistoryProvider.notifier).loadInvoices();
        final posState = ref.read(posControllerProvider);
        if (posState.editingPendingInvoice?.id == pendingInvoice.id) {
          ref.read(posControllerProvider.notifier).clearCart();
        }
        if (context.mounted) {
          AppFeedback.showInfo(context, 'Pedido pendiente ${pendingInvoice.invoiceNumber} eliminado.');
        }
      } catch (e) {
        if (context.mounted) {
          AppFeedback.showError(context, 'Error al eliminar pedido pendiente: $e');
        }
      }
    }
  }
}

/// Small figure in the metrics bar at the top of the page.
class _MetricChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color foreground;
  final Color background;
  final Color? borderColor;

  const _MetricChip({
    required this.icon,
    required this.label,
    required this.foreground,
    required this.background,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: foreground),
          ),
        ],
      ),
    );
  }
}

class FinalizeOrderSheet extends ConsumerStatefulWidget {
  final DBInvoice invoice;
  final bool isDialog;
  const FinalizeOrderSheet({super.key, required this.invoice, this.isDialog = false});

  static Future<void> show(BuildContext context, DBInvoice invoice) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 800) {
      return showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => FinalizeOrderSheet(invoice: invoice, isDialog: false),
      );
    }
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        child: SizedBox(
          width: 760,
          child: FinalizeOrderSheet(invoice: invoice, isDialog: true),
        ),
      ),
    );
  }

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
              title: const Text('Add Product to Order', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: 400,
                height: 380,
                child: Column(
                  children: [
                    TextField(
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'Search product by name or SKU...',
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
                          ? const Center(child: Text('No products found', style: TextStyle(fontSize: 12, color: Colors.grey)))
                          : ListView.separated(
                              itemCount: filteredProducts.length,
                              separatorBuilder: (_, __) => const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final p = filteredProducts[index];
                                return ListTile(
                                  dense: true,
                                  title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  subtitle: Text(p.sku != null && p.sku!.isNotEmpty ? 'SKU: ${p.sku}' : 'Price: €${p.price.toStringAsFixed(2)}'),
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
                  child: const Text('Cancel'),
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
      margin: widget.isDialog ? EdgeInsets.zero : const EdgeInsets.only(top: 30),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: widget.isDialog ? BorderRadius.circular(16) : const BorderRadius.vertical(top: Radius.circular(16)),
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
                        'Finalize Order: ${widget.invoice.invoiceNumber}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Adjust quantities, add items, or uncheck returned items before finalizing.',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _showAddProductDialog,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Item', style: TextStyle(fontSize: 12)),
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
                              labelText: 'Qty',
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
                              labelText: 'Price',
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
                const Text('New Total:', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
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
                    label: 'Cancel',
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppButton.primary(
                    label: 'Confirm & Finalize',
                    icon: const Icon(Icons.check, size: 16),
                    onPressed: () async {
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
                        AppFeedback.showWarning(context, 'El pedido debe tener al menos un producto.');
                        return;
                      }

                      await ref.read(posControllerProvider.notifier).finalizePendingOrder(
                            context,
                            widget.invoice,
                            revisedItems: revisedItems,
                          );
                      if (context.mounted) {
                        Navigator.pop(context);
                      }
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
