import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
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
    final settings = ref.watch(settingsProvider);
    final isDark = context.isDarkMode;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    final allInvoices = db.getInvoices();
    final allTickets = allInvoices.where((inv) => inv.ticketNumber != null).toList().reversed.toList();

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
    final todayTickets = allTickets.where((t) => t.issueDate.toIso8601String().substring(0, 10) == todayStr).toList();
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.confirmation_number_outlined, color: Colors.amber, size: 22),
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
                if (!isMobile)
                  SizedBox(
                    width: 320,
                    child: AppTextField(
                      hintText: 'Search by ticket #, invoice #, customer...',
                      prefixIcon: const Icon(Icons.search, size: 16),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                  ),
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
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildMetricCard(
                  title: 'Total Tickets',
                  value: '$totalTicketsCount',
                  icon: Icons.confirmation_number_outlined,
                  color: Colors.amber,
                  isDark: isDark,
                  cardBg: cardBg,
                  border: border,
                ),
                _buildMetricCard(
                  title: "Today's Tickets",
                  value: '${todayTickets.length}',
                  icon: Icons.today_outlined,
                  color: primary,
                  isDark: isDark,
                  cardBg: cardBg,
                  border: border,
                ),
                _buildMetricCard(
                  title: 'Total Ticket Sales',
                  value: CurrencyFormatter.format(totalRevenue, symbol: settings.currencySymbol),
                  icon: Icons.payments_outlined,
                  color: Colors.green,
                  isDark: isDark,
                  cardBg: cardBg,
                  border: border,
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
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: border),
                          ),
                          child: Row(
                            children: [
                              // Ticket Number Badge
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'TICKET',
                                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.amber),
                                    ),
                                    Text(
                                      ticket.ticketNumber ?? '---',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.amber,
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
                                              color: primary.withValues(alpha: 0.1),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              ticket.client!.shopName!,
                                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: primary),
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
                                    style: AppTypography.mono(
                                      primary,
                                      fontSize: 16,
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
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required bool isDark,
    required Color cardBg,
    required Color border,
  }) {
    return Container(
      width: 200,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: TextStyle(fontSize: 11, color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted)),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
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
