import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../../core/widgets/app_badge.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../billing/data/models/invoice_model.dart';
import '../../../billing/presentation/controllers/invoice_history_controller.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';

/// Totals for the invoices of one day.
class DailySalesSummary {
  final int salesCount;
  final double salesTotal;
  final double collected;
  final double onCredit;
  final int pendingCount;
  final double pendingTotal;
  final Map<String, double> collectedByMethod;

  const DailySalesSummary({
    required this.salesCount,
    required this.salesTotal,
    required this.collected,
    required this.onCredit,
    required this.pendingCount,
    required this.pendingTotal,
    required this.collectedByMethod,
  });

  /// Completed invoices are sales; pending orders are counted apart because
  /// nothing has been charged for them yet.
  factory DailySalesSummary.of(Iterable<DBInvoice> invoices) {
    var salesCount = 0, pendingCount = 0;
    var salesTotal = 0.0, collected = 0.0, onCredit = 0.0, pendingTotal = 0.0;
    final byMethod = <String, double>{};
    for (final inv in invoices) {
      if (inv.status == 'pending') {
        pendingCount++;
        pendingTotal += inv.totalAmount;
        continue;
      }
      salesCount++;
      salesTotal += inv.totalAmount;
      onCredit += inv.balanceDue;
      // Money taken for the sale. From a walk-in customer anything above the
      // total is change handed back; from a known customer it settles older
      // debt, so it is still money taken today
      final taken = inv.client == null ? math.min(inv.paidAmount, inv.totalAmount) : inv.paidAmount;
      collected += taken;
      if (taken > 0) {
        byMethod[inv.paymentMethod] = (byMethod[inv.paymentMethod] ?? 0) + taken;
      }
    }
    return DailySalesSummary(
      salesCount: salesCount,
      salesTotal: salesTotal,
      collected: collected,
      onCredit: onCredit,
      pendingCount: pendingCount,
      pendingTotal: pendingTotal,
      collectedByMethod: byMethod,
    );
  }
}

/// Invoices issued on [day], newest first.
List<DBInvoice> invoicesOfDay(Iterable<DBInvoice> invoices, DateTime day) {
  return invoices.where((inv) => DateUtils.isSameDay(inv.issueDate, day)).toList()
    ..sort((a, b) => b.issueDate.compareTo(a.issueDate));
}

/// "Daily Sales" tab of the payments screen: one day's invoices with totals.
class DailySalesView extends ConsumerStatefulWidget {
  final String searchQuery;

  const DailySalesView({super.key, this.searchQuery = ''});

  @override
  ConsumerState<DailySalesView> createState() => _DailySalesViewState();
}

class _DailySalesViewState extends ConsumerState<DailySalesView> {
  DateTime _day = DateUtils.dateOnly(DateTime.now());

  bool get _isToday => DateUtils.isSameDay(_day, DateTime.now());

  void _moveDay(int days) {
    setState(() => _day = DateUtils.addDaysToDate(_day, days));
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _day = DateUtils.dateOnly(picked));
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(invoiceHistoryProvider); // rebuild after sales are saved
    final db = ref.watch(dbServiceProvider);
    final currency = ref.watch(settingsProvider).currencySymbol;
    final isDark = context.isDarkMode;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final dayInvoices = invoicesOfDay(db.getInvoices(), _day);
    final summary = DailySalesSummary.of(dayInvoices);

    final query = widget.searchQuery.trim().toLowerCase();
    final shown = query.isEmpty
        ? dayInvoices
        : dayInvoices.where((inv) {
            return inv.invoiceNumber.toLowerCase().contains(query) ||
                (inv.ticketNumber?.toLowerCase().contains(query) ?? false) ||
                (inv.client?.name.toLowerCase().contains(query) ?? false) ||
                (inv.client?.phoneNumber.contains(query) ?? false);
          }).toList();

    String money(double value) => CurrencyFormatter.format(value, symbol: currency);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Day selector
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton.outlined(
              tooltip: 'Previous day',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _moveDay(-1),
            ),
            OutlinedButton.icon(
              onPressed: _pickDay,
              icon: const Icon(Icons.calendar_month_outlined, size: 18),
              label: Text(
                DateFormat('EEEE dd-MM-yyyy').format(_day),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
            IconButton.outlined(
              tooltip: 'Next day',
              icon: const Icon(Icons.chevron_right),
              onPressed: _isToday ? null : () => _moveDay(1),
            ),
            if (!_isToday)
              TextButton(
                onPressed: () => setState(() => _day = DateUtils.dateOnly(DateTime.now())),
                child: const Text('Today', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Day totals
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _StatTile(
              label: 'TOTAL SALES',
              value: money(summary.salesTotal),
              detail: '${summary.salesCount} ${summary.salesCount == 1 ? 'invoice' : 'invoices'}',
              color: const Color(0xFF4ADE80),
            ),
            _StatTile(
              label: 'COLLECTED',
              value: money(summary.collected),
              detail: summary.collectedByMethod.isEmpty
                  ? 'No payments'
                  : summary.collectedByMethod.entries.map((e) => '${e.key} ${money(e.value)}').join(' · '),
              color: const Color(0xFF60A5FA),
            ),
            _StatTile(
              label: 'ON CREDIT',
              value: money(summary.onCredit),
              detail: 'Left to pay',
              color: const Color(0xFFF87171),
            ),
            _StatTile(
              label: 'PENDING ORDERS',
              value: money(summary.pendingTotal),
              detail: '${summary.pendingCount} not finalized',
              color: const Color(0xFFF6CA38),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Divider(height: 1, color: border),
        const SizedBox(height: 10),

        Expanded(
          child: shown.isEmpty
              ? EmptyState(
                  title: dayInvoices.isEmpty ? 'No sales on this day' : 'No matching sales',
                  message: dayInvoices.isEmpty
                      ? 'Sales made on ${DateFormat('dd-MM-yyyy').format(_day)} will appear here.'
                      : 'Try another search.',
                  icon: Icons.point_of_sale_outlined,
                )
              : _SalesTable(invoices: shown, money: money),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final String detail;
  final Color color;

  const _StatTile({required this.label, required this.value, required this.detail, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(10),
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFF94A3B8),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, fontFamily: 'monospace', color: color),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            style: const TextStyle(fontSize: 12, color: Colors.white70),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SalesTable extends ConsumerWidget {
  final List<DBInvoice> invoices;
  final String Function(double) money;

  const _SalesTable({required this.invoices, required this.money});

  static const _widths = <double>[64, 72, 80, 0, 92, 96, 96, 96, 96];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const headerStyle = TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white);
    final isDark = context.isDarkMode;
    final textColor = isDark ? AppColors.darkTextPrimary : const Color(0xFF0F172A);
    final cellStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor);

    Widget cell(int column, Widget child) {
      final width = _widths[column];
      return width == 0 ? Expanded(child: child) : SizedBox(width: width, child: child);
    }

    Widget headerText(String text, {TextAlign align = TextAlign.left}) =>
        Text(text, style: headerStyle, textAlign: align);

    final table = Container(
      decoration: BoxDecoration(
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: const Color(0xFF334155),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                cell(0, headerText('Time')),
                cell(1, headerText('Invoice')),
                cell(2, headerText('Ticket')),
                cell(3, headerText('Customer')),
                cell(4, headerText('Payment')),
                cell(5, headerText('Status', align: TextAlign.center)),
                cell(6, headerText('Total', align: TextAlign.right)),
                cell(7, headerText('Paid', align: TextAlign.right)),
                cell(8, headerText('Due', align: TextAlign.right)),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: invoices.length,
              itemBuilder: (context, index) {
                final inv = invoices[index];
                final pending = inv.status == 'pending';
                final rowColor = index.isEven
                    ? Colors.transparent
                    : (isDark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFFEF9C3).withValues(alpha: 0.6));
                return Material(
                  color: rowColor,
                  child: InkWell(
                    onTap: () =>
                        PrinterHelper.showPrintPreview(context, invoice: inv, settings: ref.read(settingsProvider)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          cell(0, Text(DateFormat('HH:mm').format(inv.issueDate), style: cellStyle)),
                          cell(1, Text(inv.invoiceNumber, style: cellStyle.copyWith(fontWeight: FontWeight.w800))),
                          cell(2, Text(inv.ticketNumber ?? '—', style: cellStyle)),
                          cell(
                            3,
                            Text(
                              inv.client?.name ?? 'General Customer',
                              style: cellStyle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          cell(4, Text(pending ? '—' : inv.paymentMethod, style: cellStyle)),
                          cell(
                            5,
                            Center(
                              child: AppBadge(
                                label: pending ? 'PENDING' : (inv.balanceDue > 0 ? 'CREDIT' : 'PAID'),
                                variant: pending
                                    ? AppBadgeVariant.warning
                                    : (inv.balanceDue > 0 ? AppBadgeVariant.destructive : AppBadgeVariant.secondary),
                              ),
                            ),
                          ),
                          cell(
                            6,
                            Text(
                              money(inv.totalAmount),
                              textAlign: TextAlign.right,
                              style: cellStyle.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          cell(
                            7,
                            Text(pending ? '—' : money(inv.paidAmount), textAlign: TextAlign.right, style: cellStyle),
                          ),
                          cell(
                            8,
                            Text(
                              pending ? '—' : money(inv.balanceDue),
                              textAlign: TextAlign.right,
                              style: cellStyle.copyWith(
                                color: !pending && inv.balanceDue > 0 ? const Color(0xFFDC2626) : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );

    // On narrow screens the table scrolls sideways instead of squeezing the columns
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _minWidth) return table;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: _minWidth, child: table),
        );
      },
    );
  }

  static const double _minWidth = 940;
}
