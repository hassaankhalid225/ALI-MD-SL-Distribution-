import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_badge.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_reload_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/no_internet_dialog.dart';
import '../../../billing/presentation/controllers/invoice_history_controller.dart';
import '../../../pos/presentation/widgets/client_history_dialog.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../controllers/client_controller.dart';
import '../../data/models/client_model.dart';
import '../widgets/daily_sales_view.dart';

class PaymentManagementScreen extends ConsumerStatefulWidget {
  const PaymentManagementScreen({super.key});

  @override
  ConsumerState<PaymentManagementScreen> createState() => _PaymentManagementScreenState();
}

class _PaymentManagementScreenState extends ConsumerState<PaymentManagementScreen> {
  String _searchQuery = '';
  int _selectedTab = 0; // 0 = All Customers, 1 = Consolidated Pending Payments, 2 = Daily Sales

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(dbServiceProvider);
    ref.watch(clientListProvider); // Triggers re-render on data refresh
    ref.watch(invoiceHistoryProvider); // and after sales are saved
    final settings = ref.watch(settingsProvider);
    final isDark = context.isDarkMode;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final allClients = db.getClients();
    final debtClients = allClients.where((c) => c.balance > 0).toList();
    final searchedClients = db.searchClients(_searchQuery);

    final filteredClients = _selectedTab == 1
        ? searchedClients.where((c) => c.balance > 0).toList()
        : searchedClients;

    final totalOutstanding = allClients.fold(0.0, (sum, c) => sum + c.balance);
    final todaySalesCount = invoicesOfDay(db.getInvoices(), DateTime.now())
        .where((inv) => inv.status != 'pending')
        .length;
    final totalDebtorsCount = debtClients.length;

    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Payment & Receivables Management',
                        style: AppTypography.heading(textPrimary).copyWith(fontSize: isMobile ? 18 : 22),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Track customer outstanding balances and record collections.',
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
                      hintText: 'Search by customer, phone, restaurant...',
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
                hintText: 'Search by customer, phone, restaurant...',
                prefixIcon: const Icon(Icons.search, size: 16),
                onChanged: (val) => setState(() => _searchQuery = val),
              ),
            ],
            const SizedBox(height: 16),

            // Navigation Tabs (All Accounts, All Pending Payments, Daily Sales)
            Wrap(
              runSpacing: 8,
              children: [
                _buildTabButton(
                  title: 'All Customer Accounts',
                  icon: Icons.people_outline,
                  badgeCount: allClients.length,
                  isSelected: _selectedTab == 0,
                  onTap: () => setState(() => _selectedTab = 0),
                  isDark: isDark,
                  primary: primary,
                  border: border,
                ),
                const SizedBox(width: 8),
                _buildTabButton(
                  title: 'All Pending Payments',
                  icon: Icons.pending_actions_outlined,
                  badgeCount: totalDebtorsCount,
                  isSelected: _selectedTab == 1,
                  onTap: () => setState(() => _selectedTab = 1),
                  isDark: isDark,
                  primary: primary,
                  border: border,
                  isWarning: true,
                ),
                const SizedBox(width: 8),
                _buildTabButton(
                  title: 'Daily Sales',
                  icon: Icons.today_outlined,
                  badgeCount: todaySalesCount,
                  isSelected: _selectedTab == 2,
                  onTap: () => setState(() => _selectedTab = 2),
                  isDark: isDark,
                  primary: primary,
                  border: border,
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Spanish POS Summary Bar (the Daily Sales tab shows its own totals)
            if (_selectedTab != 2)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: totalOutstanding > 0 ? const Color(0xFFEF4444) : const Color(0xFF22C55E),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: totalOutstanding > 0 ? const Color(0xFFEF4444) : const Color(0xFF22C55E),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      totalOutstanding > 0 ? Icons.account_balance_wallet_outlined : Icons.check_circle_outline,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedTab == 1 ? 'TOTAL PENDING RECEIVABLES / DEBT' : 'TOTAL CUSTOMER OUTSTANDING BALANCE',
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8), letterSpacing: 0.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          CurrencyFormatter.format(totalOutstanding, symbol: settings.currencySymbol),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                            color: totalOutstanding > 0 ? const Color(0xFFF87171) : const Color(0xFF4ADE80),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF334155)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.people_outline, size: 16, color: Color(0xFFF6CA38)),
                        const SizedBox(width: 6),
                        Text(
                          '$totalDebtorsCount Debtors',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Divider(height: 1, color: border),
            const SizedBox(height: 12),

            // Client Payments List, or the day's sales
            Expanded(
              child: _selectedTab == 2
                  ? DailySalesView(searchQuery: _searchQuery)
                  : filteredClients.isEmpty
                  ? const EmptyState(
                      title: 'No matching customers found',
                      message: 'All customer payments are up to date.',
                      icon: Icons.payments_outlined,
                    )
                  : ListView.separated(
                      itemCount: filteredClients.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final client = filteredClients[index];
                        final clientInvoices = db.getInvoicesForClient(client.id);
                        final pendingInvoices = clientInvoices.where((inv) => inv.status == 'pending').toList();
                        final hasDebt = client.balance > 0;

                        return Container(
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkCard : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: hasDebt ? const Color(0xFFFCA5A5) : border,
                              width: hasDebt ? 1.2 : 1.0,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Spanish POS Left Accent Stripe
                                Container(
                                  width: 5,
                                  color: hasDebt ? const Color(0xFFEF4444) : const Color(0xFFF6CA38),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14.0),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 38,
                                              height: 38,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFEF3C7),
                                                borderRadius: BorderRadius.circular(8),
                                                border: Border.all(color: const Color(0xFFF6CA38), width: 1.0),
                                              ),
                                              alignment: Alignment.center,
                                              child: Text(
                                                client.name.isNotEmpty ? client.name[0].toUpperCase() : 'C',
                                                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF92400E), fontSize: 16),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Text(
                                                        client.name,
                                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F172A)),
                                                      ),
                                                      if (client.shopName != null && client.shopName!.isNotEmpty) ...[
                                                        const SizedBox(width: 8),
                                                        AppBadge(label: client.shopName!, variant: AppBadgeVariant.secondary),
                                                      ],
                                                    ],
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    'Tel: ${client.phoneNumber} \u00b7 ${client.fullAddress}',
                                                    style: AppTypography.caption(textMuted),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: hasDebt ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(
                                                  color: hasDebt ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC),
                                                  width: 0.8,
                                                ),
                                              ),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.end,
                                                children: [
                                                  Text(
                                                    hasDebt ? 'PENDING DEBT' : 'BALANCE CLEAR',
                                                    style: TextStyle(
                                                      fontSize: 9,
                                                      fontWeight: FontWeight.bold,
                                                      color: hasDebt ? const Color(0xFFB91C1C) : const Color(0xFF15803D),
                                                      letterSpacing: 0.3,
                                                    ),
                                                  ),
                                                  Text(
                                                    CurrencyFormatter.format(client.balance, symbol: settings.currencySymbol),
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.bold,
                                                      fontFamily: 'monospace',
                                                      color: hasDebt ? const Color(0xFFDC2626) : const Color(0xFF166534),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const Divider(height: 18),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFFEDD5),
                                                borderRadius: BorderRadius.circular(5),
                                                border: Border.all(color: const Color(0xFFFDBA74), width: 0.8),
                                              ),
                                              child: Text(
                                                'Pending Orders: ${pendingInvoices.length}  |  Total: ${clientInvoices.length}',
                                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF9A3412)),
                                              ),
                                            ),
                                            Row(
                                              children: [
                                                AppButton.ghost(
                                                  label: 'History',
                                                  icon: const Icon(Icons.history, size: 14),
                                                  onPressed: () => ClientHistoryDialog.show(context, client),
                                                ),
                                                const SizedBox(width: 8),
                                                AppButton.outline(
                                                  label: 'Adjust',
                                                  icon: const Icon(Icons.edit_note, size: 14),
                                                  onPressed: () => _showAdjustBalanceDialog(context, client),
                                                ),
                                                const SizedBox(width: 8),
                                                AppButton.primary(
                                                  label: 'Record Payment',
                                                  icon: const Icon(Icons.payment, size: 14),
                                                  onPressed: () => _showRecordPaymentDialog(context, client),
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

  Widget _buildTabButton({
    required String title,
    required IconData icon,
    int? badgeCount,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
    required Color primary,
    required Color border,
    bool isWarning = false,
  }) {
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final onPrimary = isDark ? AppColors.darkOnPrimary : AppColors.lightOnPrimary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? null
              : Border.all(color: border, width: 1.0),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 4,
                    offset: const Offset(0, 1.5),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? onPrimary : textMuted,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? onPrimary : textPrimary,
              ),
            ),
            if (badgeCount != null && badgeCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFFF6CA38) : primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$badgeCount',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? const Color(0xFF111827) : onPrimary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showRecordPaymentDialog(BuildContext context, DBClient client) {
    final settings = ref.read(settingsProvider);
    final amountController = TextEditingController();
    String paymentMethod = 'Cash';
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: Text('Record Payment for ${client.name}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: 360,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Current Pending Balance:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          Text(
                            CurrencyFormatter.format(client.balance, symbol: settings.currencySymbol),
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.redAccent),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: amountController,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Amount Received (€)',
                        border: OutlineInputBorder(),
                        isDense: true,
                        prefixIcon: Icon(Icons.euro, size: 18),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: paymentMethod,
                      decoration: const InputDecoration(
                        labelText: 'Payment Method',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                        DropdownMenuItem(value: 'Card', child: Text('Card')),
                        DropdownMenuItem(value: 'Bank Transfer', child: Text('Bank Transfer')),
                      ],
                      onChanged: (val) {
                        if (val != null) setModalState(() => paymentMethod = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteController,
                      decoration: const InputDecoration(
                        labelText: 'Note / Reference (Optional)',
                        border: OutlineInputBorder(),
                        isDense: true,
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
                ElevatedButton.icon(
                  onPressed: () async {
                    if (!await NoInternetDialog.ensureOnline(context, ref)) return;
                    if (!context.mounted) return;
                    final amt = double.tryParse(amountController.text);
                    if (amt == null || amt <= 0) {
                      AppFeedback.showError(context, 'Por favor, ingrese un importe válido mayor a 0.');
                      return;
                    }
                    try {
                      final db = ref.read(dbServiceProvider);
                      await db.recordClientPayment(client.id, amt);
                      setState(() {});
                      if (context.mounted) {
                        Navigator.pop(context);
                        AppFeedback.showSuccess(
                          context,
                          '✓ Cobro de €${amt.toStringAsFixed(2)} registrado para ${client.name}.',
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        AppFeedback.showError(context, 'Error al registrar el cobro: $e');
                      }
                    }
                  },
                  icon: const Icon(Icons.check, size: 16),
                  label: const Text('Confirmar Cobro'),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.white),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showAdjustBalanceDialog(BuildContext context, DBClient client) {
    final settings = ref.read(settingsProvider);
    final balanceController = TextEditingController(text: client.balance.toStringAsFixed(2));

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Ajustar Saldo: ${client.name}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Ingrese el nuevo saldo total pendiente para este cliente:',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: balanceController,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Nuevo Saldo (${settings.currencySymbol})',
                    border: const OutlineInputBorder(),
                    isDense: true,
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
            ElevatedButton(
              onPressed: () async {
                if (!await NoInternetDialog.ensureOnline(context, ref)) return;
                if (!context.mounted) return;
                final newBal = double.tryParse(balanceController.text);
                if (newBal == null) {
                  AppFeedback.showError(context, 'Ingrese una cantidad válida.');
                  return;
                }
                try {
                  final db = ref.read(dbServiceProvider);
                  await db.updateClientBalance(client.id, newBal);
                  setState(() {});
                  if (context.mounted) {
                    Navigator.pop(context);
                    AppFeedback.showSuccess(context, '✓ Saldo de ${client.name} actualizado a €${newBal.toStringAsFixed(2)}');
                  }
                } catch (e) {
                  if (context.mounted) {
                    AppFeedback.showError(context, 'Error al actualizar saldo: $e');
                  }
                }
              },
              child: const Text('Guardar Saldo'),
            ),
          ],
        ); 
      },
    );
  }
}      
