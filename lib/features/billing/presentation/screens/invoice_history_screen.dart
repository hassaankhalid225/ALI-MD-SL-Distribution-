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
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../controllers/invoice_history_controller.dart';

class InvoiceHistoryScreen extends ConsumerWidget {
  const InvoiceHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoices = ref.watch(filteredInvoiceHistoryProvider);
    final settings = ref.watch(settingsProvider);
    final isDark = context.isDarkMode;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isMobile) ...[
              Text('Invoice Archive & Reprint', style: AppTypography.heading(textPrimary).copyWith(fontSize: 20)),
              const SizedBox(height: 4),
              Text('Search past billing transactions and reprint documents.', style: AppTypography.caption(textMuted)),
              const SizedBox(height: 12),
              AppTextField(
                hintText: 'Search by invoice #, client, phone...',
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
                      Text('Invoice Archive & Reprint', style: AppTypography.heading(textPrimary).copyWith(fontSize: 22)),
                      const SizedBox(height: 4),
                      Text('Search past billing transactions and reprint PDF documents.', style: AppTypography.caption(textMuted)),
                    ],
                  ),
                  SizedBox(
                    width: 320,
                    child: AppTextField(
                      hintText: 'Search by invoice #, client, phone...',
                      prefixIcon: const Icon(Icons.search, size: 16),
                      onChanged: (val) {
                        ref.read(invoiceSearchQueryProvider.notifier).state = val;
                      },
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Divider(height: 1, color: border),
            const SizedBox(height: 16),

            Expanded(
              child: invoices.isEmpty
                  ? const EmptyState(
                      title: 'No invoices found',
                      message: 'Completed checkout orders will appear here in the history archive.',
                      icon: Icons.receipt_long_outlined,
                    )
                  : ListView.separated(
                      itemCount: invoices.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final invoice = invoices[index];
                        final clientName = invoice.client?.name ?? 'Walk-in Customer';
                        final itemCount = invoice.items.fold(0, (sum, i) => sum + i.quantity);

                        if (isMobile) {
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.receipt_long_outlined, size: 18, color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          invoice.invoiceNumber,
                                          style: AppTypography.body(textPrimary).copyWith(fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      AppBadge(
                                        label: invoice.templateStyle.toUpperCase(),
                                        variant: AppBadgeVariant.secondary,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '$clientName · $itemCount items',
                                    style: AppTypography.caption(textMuted),
                                  ),
                                  Text(
                                    DateFormatter.formatDateTime(invoice.issueDate),
                                    style: AppTypography.caption(textMuted),
                                  ),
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
                                      AppButton.outline(
                                        label: 'Reprint',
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
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Row(
                              children: [
                                Icon(Icons.receipt_long_outlined, color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            invoice.invoiceNumber,
                                            style: AppTypography.body(textPrimary).copyWith(fontWeight: FontWeight.bold),
                                          ),
                                          const SizedBox(width: 8),
                                          AppBadge(
                                            label: invoice.templateStyle.toUpperCase(),
                                            variant: AppBadgeVariant.secondary,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Client: $clientName · $itemCount items · Date: ${DateFormatter.formatDateTime(invoice.issueDate)}',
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
                                AppButton.outline(
                                  label: 'Preview / Reprint',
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
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
