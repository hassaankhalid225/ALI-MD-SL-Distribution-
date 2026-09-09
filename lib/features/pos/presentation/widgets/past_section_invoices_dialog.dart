import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../billing/data/models/invoice_model.dart';
import '../../../settings/data/models/app_settings_model.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';

class PastSectionInvoicesDialog extends ConsumerStatefulWidget {
  final String section;
  final int year;

  const PastSectionInvoicesDialog({
    super.key,
    required this.section,
    required this.year,
  });

  static Future<void> show(BuildContext context, {required String section, required int year}) {
    return showDialog(
      context: context,
      builder: (_) => PastSectionInvoicesDialog(section: section, year: year),
    );
  }

  @override
  ConsumerState<PastSectionInvoicesDialog> createState() => _PastSectionInvoicesDialogState();
}

class _PastSectionInvoicesDialogState extends ConsumerState<PastSectionInvoicesDialog> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final db = ref.watch(dbServiceProvider);
    final settings = ref.watch(settingsProvider);

    final bg = isDark ? AppColors.darkSecondary : AppColors.lightSecondary;
    final cardBg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    final allSectionInvoices = db.getInvoicesForSection(widget.section);
    final q = _searchQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? allSectionInvoices
        : allSectionInvoices.where((inv) {
            final matchNum = inv.invoiceNumber.toLowerCase().contains(q);
            final matchTicket = inv.ticketNumber?.toLowerCase().contains(q) ?? false;
            final matchClient = inv.client?.name.toLowerCase().contains(q) ?? false;
            final matchPhone = inv.client?.phoneNumber.contains(q) ?? false;
            return matchNum || matchTicket || matchClient || matchPhone;
          }).toList();

    final totalAmount = allSectionInvoices.fold(0.0, (sum, i) => sum + i.totalAmount);

    return Dialog(
      backgroundColor: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: border),
      ),
      child: Container(
        width: 820,
        height: 620,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blueGrey.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.archive_outlined, color: Colors.blueGrey, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Section ${widget.section} Archive (Year ${widget.year})',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: textPrimary),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.blueGrey.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.blueGrey.withValues(alpha: 0.4)),
                            ),
                            child: const Text(
                              'READ-ONLY ARCHIVE',
                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.blueGrey),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Historical invoices for Section ${widget.section}. Total Revenue: ${settings.currencySymbol}${totalAmount.toStringAsFixed(2)} · ${allSectionInvoices.length} invoices',
                        style: TextStyle(fontSize: 12, color: textMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, size: 18, color: textMuted),
                  splashRadius: 18,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Read-Only Warning Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 16, color: Colors.amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Past Year Section: You can search, review, and reprint past invoices. Creating new invoices in this section is disabled.',
                      style: TextStyle(fontSize: 11, color: textPrimary, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Search Bar
            AppTextField(
              hintText: 'Search within Section ${widget.section} by invoice #, ticket #, customer name, phone...',
              prefixIcon: const Icon(Icons.search, size: 18),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
            const SizedBox(height: 12),

            // Invoices List
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.receipt_long_outlined, size: 48, color: textMuted.withValues(alpha: 0.4)),
                          const SizedBox(height: 10),
                          Text(
                            allSectionInvoices.isEmpty
                                ? 'No invoices were created in Section ${widget.section}.'
                                : 'No invoices matched "$_searchQuery"',
                            style: TextStyle(color: textMuted, fontSize: 13),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final invoice = filtered[index];
                        final itemsCount = invoice.items.fold(0, (sum, i) => sum + i.quantity);

                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: border),
                          ),
                          child: Row(
                            children: [
                              // Invoice Number Badge
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  invoice.invoiceNumber,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),

                              // Ticket Badge (if present)
                              if (invoice.ticketNumber != null) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    invoice.ticketNumber!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                      color: Colors.amber,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                              ],

                              // Info Column
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      invoice.client?.name ?? 'General Customer',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${DateFormatter.formatDateTime(invoice.issueDate)} · $itemsCount items',
                                      style: TextStyle(fontSize: 11, color: textMuted),
                                    ),
                                  ],
                                ),
                              ),

                              // Total Amount
                              Text(
                                '${settings.currencySymbol}${invoice.totalAmount.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: primary,
                                ),
                              ),
                              const SizedBox(width: 16),

                              // Print Action
                              IconButton(
                                tooltip: 'Print / Preview',
                                icon: const Icon(Icons.print_outlined, size: 20),
                                onPressed: () {
                                  PrinterHelper.showPrintPreview(
                                    context,
                                    invoice: invoice,
                                    settings: settings,
                                  );
                                },
                              ),

                              // Details Action
                              IconButton(
                                tooltip: 'View Items',
                                icon: const Icon(Icons.visibility_outlined, size: 20),
                                onPressed: () => _showInvoiceDetails(context, invoice, settings, isDark, textPrimary, textMuted),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: border),
            const SizedBox(height: 10),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Showing ${filtered.length} of ${allSectionInvoices.length} invoices',
                  style: TextStyle(fontSize: 11, color: textMuted),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showInvoiceDetails(
    BuildContext context,
    DBInvoice invoice,
    AppSettings settings,
    bool isDark,
    Color textPrimary,
    Color textMuted,
  ) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Invoice ${invoice.invoiceNumber} Items'),
        content: SizedBox(
          width: 450,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...invoice.items.map((item) {
                return ListTile(
                  dense: true,
                  title: Text(item.productName, style: TextStyle(color: textPrimary, fontWeight: FontWeight.w500)),
                  subtitle: Text('${item.quantity} x ${settings.currencySymbol}${item.unitPrice.toStringAsFixed(2)}', style: TextStyle(color: textMuted)),
                  trailing: Text('${settings.currencySymbol}${item.totalPrice.toStringAsFixed(2)}', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary)),
                );
              }),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Amount:', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                    '${settings.currencySymbol}${invoice.totalAmount.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
        ],
      ),
    );
  }
}
