import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_reload_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../controllers/invoice_history_controller.dart';
import '../../data/models/invoice_model.dart';

class TicketsScreen extends ConsumerStatefulWidget {
  const TicketsScreen({super.key});

  @override
  ConsumerState<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends ConsumerState<TicketsScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(dbServiceProvider);
    ref.watch(invoiceHistoryProvider); // Triggers re-render on data refresh
    final settings = ref.watch(settingsProvider);
    final isDark = context.isDarkMode;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    final allInvoices = db.getInvoices();
    // The last ticket number at the top
    final allTickets = allInvoices.where((inv) => inv.ticketNumber != null).toList()
      ..sort(DBInvoice.newestTicketFirst);

    final filteredTickets = _searchQuery.trim().isEmpty
        ? allTickets
        : allTickets.where((inv) {
            final q = _searchQuery.trim().toLowerCase();
            final matchTicket = inv.ticketNumber?.toLowerCase().contains(q) ?? false;
            final matchInvoice = inv.invoiceNumber.toLowerCase().contains(q);
            final matchClient = inv.client?.name.toLowerCase().contains(q) ?? false;
            final matchPhone = inv.client?.phoneNumber.contains(q) ?? false;
            return matchTicket || matchInvoice || matchClient || matchPhone;
          }).toList();

    // Metrics
    final totalTicketsCount = allTickets.length;
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    final todayTickets =
        allTickets.where((t) => (t.ticketDate ?? t.issueDate).toIso8601String().substring(0, 10) == todayStr).toList();
    final totalRevenue = allTickets.fold(0.0, (sum, t) => sum + t.totalAmount);

    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Title & Search
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF6CA38),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFD97706), width: 1.0),
                            ),
                            child: const Icon(Icons.confirmation_number_outlined, color: Color(0xFF111827), size: 22),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Tickets Management',
                            style: AppTypography.heading(textPrimary).copyWith(fontSize: isMobile ? 18 : 22),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Search, inspect, and reprint final tickets generated from POS sales.',
                        style: AppTypography.caption(textMuted),
                      ),
                    ],
                  ),
                ),
                if (!isMobile) ...[
                  const AppReloadButton(),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 300,
                    child: AppTextField(
                      hintText: 'Search by ticket #, invoice #, customer...',
                      prefixIcon: const Icon(Icons.search, size: 16),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                  ),
                ] else ...[
                  const AppReloadButton.compact(),
                ],
              ],
            ),
            if (isMobile) ...[
              const SizedBox(height: 12),
              AppTextField(
                hintText: 'Search by ticket #, invoice #, customer...',
                prefixIcon: const Icon(Icons.search, size: 16),
                onChanged: (val) => setState(() => _searchQuery = val),
              ),
            ],
            const SizedBox(height: 16),

            // Metrics Summary Bar
            // Spanish POS Metrics Summary Bar
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                Container(
                  width: 190,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFF6CA38), width: 1.0),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFF6CA38)),
                        ),
                        child: const Icon(Icons.confirmation_number_outlined, size: 18, color: Color(0xFF92400E)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Total Tickets', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF92400E))),
                            Text(
                              '$totalTicketsCount',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF78350F),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 190,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEDD5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFDBA74), width: 1.0),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFDBA74)),
                        ),
                        child: const Icon(Icons.today_outlined, size: 18, color: Color(0xFF9A3412)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text("Today's Tickets", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF9A3412))),
                            Text(
                              '${todayTickets.length}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF7C2D12),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 230,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.payments_outlined, size: 18, color: Color(0xFF4ADE80)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Total Ticket Sales', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF94A3B8))),
                            Text(
                              CurrencyFormatter.format(totalRevenue, symbol: settings.currencySymbol),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                                color: Color(0xFF4ADE80),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Tickets List / Table
            Expanded(
              child: filteredTickets.isEmpty
                  ? EmptyState(
                      title: 'No tickets found',
                      message: _searchQuery.isEmpty
                          ? 'Finalize a sale on the POS Dashboard to create your first ticket.'
                          : 'No tickets match "$_searchQuery". Try a different query.',
                      icon: Icons.confirmation_number_outlined,
                    )
                  : ListView.separated(
                      itemCount: filteredTickets.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final ticket = filteredTickets[index];
                        final itemsCount = ticket.items.fold(0, (sum, i) => sum + i.quantity);

                        return Container(
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: border),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Spanish POS Yellow Accent Stripe
                                Container(
                                  width: 5,
                                  color: const Color(0xFFF6CA38),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Row(
                                      children: [
                                        // Ticket Number Badge
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF6CA38),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: const Color(0xFFD97706), width: 1.0),
                                            boxShadow: [
                                              BoxShadow(
                                                color: const Color(0xFFF6CA38).withValues(alpha: 0.3),
                                                blurRadius: 4,
                                                offset: const Offset(0, 1),
                                              ),
                                            ],
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'TICKET ${ticket.ticketYear}',
                                                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF78350F)),
                                              ),
                                              Text(
                                                ticket.ticketNumber ?? '---',
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xFF111827),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 14),

                                        // Ticket Details
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Text(
                                                    ticket.client?.name ?? 'General Customer',
                                                    style: AppTypography.heading(textPrimary).copyWith(fontSize: 14),
                                                  ),
                                                  if (ticket.client?.shopName != null && ticket.client!.shopName!.isNotEmpty) ...[
                                                    const SizedBox(width: 8),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                                      decoration: BoxDecoration(
                                                        color: const Color(0xFFFFEDD5),
                                                        borderRadius: BorderRadius.circular(4),
                                                        border: Border.all(color: const Color(0xFFFDBA74), width: 0.8),
                                                      ),
                                                      child: Text(
                                                        ticket.client!.shopName!,
                                                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF9A3412)),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Ref: ${ticket.invoiceNumber}  ·  ${DateFormatter.formatDateTime(ticket.issueDate)}  ·  $itemsCount items',
                                                style: AppTypography.caption(textMuted).copyWith(fontSize: 11),
                                              ),
                                            ],
                                          ),
                                        ),

                                        // Amount & Actions
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              CurrencyFormatter.format(ticket.totalAmount, symbol: settings.currencySymbol),
                                              style: const TextStyle(
                                                fontFamily: 'monospace',
                                                color: Color(0xFF1E3A8A),
                                                fontSize: 16.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                AppButton.outline(
                                                  label: 'Print',
                                                  icon: const Icon(Icons.print_outlined, size: 14),
                                                  onPressed: () {
                                                    PrinterHelper.showPrintPreview(
                                                      context,
                                                      invoice: ticket,
                                                      settings: settings,
                                                      preferredTemplate: settings.defaultTemplate,
                                                    );
                                                  },
                                                ),
                                                const SizedBox(width: 6),
                                                AppButton.outline(
                                                  label: 'Share',
                                                  icon: const Icon(Icons.share_outlined, size: 14),
                                                  onPressed: () {
                                                    PrinterHelper.shareInvoice(
                                                      invoice: ticket,
                                                      settings: settings,
                                                      preferredTemplate: settings.defaultTemplate,
                                                      context: context,
                                                    );
                                                  },
                                                ),
                                                const SizedBox(width: 6),
                                                AppButton.ghost(
                                                  label: 'Details',
                                                  icon: const Icon(Icons.info_outline, size: 14),
                                                  onPressed: () => _showTicketDetailsModal(context, ticket, settings),
                                                ),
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
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTicketDetailsModal(BuildContext context, DBInvoice ticket, dynamic settings) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.confirmation_number_outlined, color: Colors.amber, size: 20),
            const SizedBox(width: 8),
            Text('Ticket Details: ${ticket.ticketNumber}'),
          ],
        ),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Invoice Number: ${ticket.invoiceNumber}', style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('Date: ${DateFormatter.formatDateTime(ticket.issueDate)}'),
              Text('Customer: ${ticket.client?.name ?? "General"}'),
              const Divider(height: 20),
              const Text('Items:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              ...ticket.items.map((i) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Text('${i.quantity}x ', style: const TextStyle(fontWeight: FontWeight.bold)),
                        Expanded(child: Text(i.productName)),
                        Text(CurrencyFormatter.format(i.totalPrice, symbol: settings.currencySymbol)),
                      ],
                    ),
                  )),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(
                    CurrencyFormatter.format(ticket.totalAmount, symbol: settings.currencySymbol),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              PrinterHelper.shareInvoice(
                invoice: ticket,
                settings: settings,
                preferredTemplate: settings.defaultTemplate,
                context: context,
              );
            },
            icon: const Icon(Icons.share_outlined, size: 16),
            label: const Text('Share Ticket'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              PrinterHelper.showPrintPreview(context, invoice: ticket, settings: settings, preferredTemplate: settings.defaultTemplate);
            },
            icon: const Icon(Icons.print, size: 16),
            label: const Text('Print Ticket'),
          ),
        ],
      ),
    );
  }
}
