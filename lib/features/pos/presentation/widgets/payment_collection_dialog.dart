import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../client/data/models/client_model.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../controllers/pos_controller.dart';
import 'select_customer_dialog.dart';

class PaymentCollectionResult {
  final double paidAmount;
  final String paymentMethod;
  final DBClient? client;
  final String? note;

  const PaymentCollectionResult({
    required this.paidAmount,
    required this.paymentMethod,
    this.client,
    this.note,
  });
}

class PaymentCollectionDialog extends ConsumerStatefulWidget {
  final double orderTotal;
  final int itemCount;
  final DBClient? initialClient;

  const PaymentCollectionDialog({
    super.key,
    required this.orderTotal,
    required this.itemCount,
    this.initialClient,
  });

  static Future<PaymentCollectionResult?> show(
    BuildContext context, {
    required double orderTotal,
    required int itemCount,
    DBClient? initialClient,
  }) async {
    return await showDialog<PaymentCollectionResult?>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PaymentCollectionDialog(
        orderTotal: orderTotal,
        itemCount: itemCount,
        initialClient: initialClient,
      ),
    );
  }

  @override
  ConsumerState<PaymentCollectionDialog> createState() => _PaymentCollectionDialogState();
}

class _PaymentCollectionDialogState extends ConsumerState<PaymentCollectionDialog> {
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late String _paymentMethod;
  DBClient? _client;

  @override
  void initState() {
    super.initState();
    _client = widget.initialClient;
    _amountController = TextEditingController(text: widget.orderTotal.toStringAsFixed(2));
    _amountController.selection = TextSelection(baseOffset: 0, extentOffset: _amountController.text.length);
    _noteController = TextEditingController();
    _paymentMethod = 'Cash';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _setAmount(double amount) {
    setState(() {
      _amountController.text = amount.toStringAsFixed(2);
      _amountController.selection = TextSelection(baseOffset: 0, extentOffset: _amountController.text.length);
    });
  }

  Future<void> _changeCustomer() async {
    await SelectCustomerDialog.show(context);
    final updated = ref.read(posControllerProvider).selectedClient;
    if (updated != null) {
      // Fetch latest live balance from DB
      final db = ref.read(dbServiceProvider);
      final fresh = db.getClients().firstWhere((c) => c.id == updated.id, orElse: () => updated);
      setState(() {
        _client = fresh;
      });
    }
  }

  void _confirm() {
    final entered = double.tryParse(_amountController.text.trim());
    if (entered == null || entered < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount'), backgroundColor: Colors.orange),
      );
      return;
    }

    // If order is underpaid, customer must be assigned to track the debt!
    if (entered < widget.orderTotal && _client == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please assign a customer to record the remaining pending balance.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    Navigator.pop(
      context,
      PaymentCollectionResult(
        paidAmount: entered,
        paymentMethod: _paymentMethod,
        client: _client,
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final isDark = context.isDarkMode;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    final enteredAmount = double.tryParse(_amountController.text.trim()) ?? 0.0;
    final previousBalance = _client?.balance ?? 0.0;
    final unpaidOnOrder = (widget.orderTotal - enteredAmount).clamp(0.0, double.infinity);
    
    double newCustomerBalance = 0.0;
    double changeAmount = 0.0;

    if (enteredAmount < widget.orderTotal) {
      newCustomerBalance = previousBalance + unpaidOnOrder;
      changeAmount = 0.0;
    } else {
      final surplus = enteredAmount - widget.orderTotal;
      if (previousBalance > 0) {
        newCustomerBalance = (previousBalance - surplus).clamp(0.0, double.infinity);
        changeAmount = surplus > previousBalance ? (surplus - previousBalance) : 0.0;
      } else {
        newCustomerBalance = 0.0;
        changeAmount = surplus;
      }
    }

    return Dialog(
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 520,
        constraints: const BoxConstraints(maxHeight: 700),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6CA38).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.point_of_sale_outlined, color: Color(0xFFB45309), size: 22),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Finalize Sale & Payment',
                            style: AppTypography.heading(textPrimary).copyWith(fontSize: 18),
                          ),
                          Text(
                            '${widget.itemCount} items · Total: ${CurrencyFormatter.format(widget.orderTotal, symbol: settings.currencySymbol)}',
                            style: AppTypography.caption(textMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context, null),
                    icon: Icon(Icons.close, color: textMuted, size: 20),
                    tooltip: 'Cancel',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Divider(height: 1, color: border),
              const SizedBox(height: 16),

              // Customer Info Card
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _client != null
                      ? (isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC))
                      : Colors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _client != null ? border : Colors.amber.withValues(alpha: 0.4),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: _client != null ? const Color(0xFFFEF3C7) : Colors.grey.shade300,
                      child: Icon(
                        _client != null ? Icons.person : Icons.person_outline,
                        color: _client != null ? const Color(0xFF92400E) : Colors.grey.shade700,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _client?.name ?? 'Walk-in Customer (General)',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                            ),
                          ),
                          if (_client != null) ...[
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                if (_client!.phoneNumber.isNotEmpty)
                                  Text(
                                    _client!.phoneNumber,
                                    style: TextStyle(fontSize: 11, color: textMuted),
                                  ),
                                if (_client!.shopName != null && _client!.shopName!.isNotEmpty) ...[
                                  Text(' · ', style: TextStyle(fontSize: 11, color: textMuted)),
                                  Text(
                                    _client!.shopName!,
                                    style: TextStyle(fontSize: 11, color: textMuted),
                                  ),
                                ],
                              ],
                            ),
                          ] else ...[
                            const SizedBox(height: 2),
                            Text(
                              'Assign a customer if recording pending balance/credit',
                              style: TextStyle(fontSize: 11, color: Colors.amber.shade900),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (_client != null && previousBalance > 0) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'Prior Balance',
                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF991B1B)),
                            ),
                            Text(
                              CurrencyFormatter.format(previousBalance, symbol: settings.currencySymbol),
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFDC2626)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    OutlinedButton(
                      onPressed: _changeCustomer,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        side: BorderSide(color: border),
                      ),
                      child: Text(
                        _client != null ? 'Change' : 'Assign',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Received Amount Input
              Text(
                'Amount Received (${settings.currencySymbol})',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _amountController,
                autofocus: true,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  prefixText: '${settings.currencySymbol} ',
                  prefixStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _confirm(),
              ),
              const SizedBox(height: 10),

              // Quick Cash Chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: Text(
                      'Exact (${CurrencyFormatter.format(widget.orderTotal, symbol: settings.currencySymbol)})',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    backgroundColor: const Color(0xFFF6CA38).withValues(alpha: 0.25),
                    side: const BorderSide(color: Color(0xFFF6CA38), width: 1),
                    onPressed: () => _setAmount(widget.orderTotal),
                  ),
                  if (_client != null)
                    ActionChip(
                      label: const Text(
                        '€0.00 (Full Pending / Credit)',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFDC2626)),
                      ),
                      backgroundColor: const Color(0xFFFEE2E2),
                      side: const BorderSide(color: Color(0xFFFCA5A5), width: 1),
                      onPressed: () {
                        setState(() => _paymentMethod = 'Credit / Pending');
                        _setAmount(0.0);
                      },
                    ),
                  ...[10, 20, 50, 100, 200].map((val) {
                    final dVal = val.toDouble();
                    return ActionChip(
                      label: Text('${settings.currencySymbol}$val', style: const TextStyle(fontSize: 12)),
                      onPressed: () => _setAmount(dVal),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 18),

              // Payment Method Selection
              const Text(
                'Payment Method',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildMethodChip('Cash', Icons.payments_outlined, isDark),
                  _buildMethodChip('Card', Icons.credit_card_outlined, isDark),
                  _buildMethodChip('Bank Transfer', Icons.account_balance_outlined, isDark),
                  if (_client != null)
                    _buildMethodChip('Credit / Pending', Icons.pending_actions_outlined, isDark),
                ],
              ),
              const SizedBox(height: 18),

              // Live Balance & Calculation Summary Box
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A), // Spanish POS high-contrast dark strip
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: Column(
                  children: [
                    _buildSummaryRow('Current Order Total:', CurrencyFormatter.format(widget.orderTotal, symbol: settings.currencySymbol), const Color(0xFF94A3B8)),
                    const SizedBox(height: 4),
                    _buildSummaryRow('Amount Received ($_paymentMethod):', CurrencyFormatter.format(enteredAmount, symbol: settings.currencySymbol), const Color(0xFF38BDF8)),
                    const Divider(height: 12, color: Color(0xFF334155)),
                    
                    if (unpaidOnOrder > 0) ...[
                      _buildSummaryRow(
                        'Unpaid on this Order:',
                        CurrencyFormatter.format(unpaidOnOrder, symbol: settings.currencySymbol),
                        const Color(0xFFF87171),
                        isBold: true,
                      ),
                      const SizedBox(height: 4),
                    ],

                    if (changeAmount > 0) ...[
                      _buildSummaryRow(
                        'Change to Return (Cambio):',
                        CurrencyFormatter.format(changeAmount, symbol: settings.currencySymbol),
                        const Color(0xFF4ADE80),
                        isBold: true,
                      ),
                      const SizedBox(height: 4),
                    ],

                    if (_client != null) ...[
                      _buildSummaryRow(
                        'Previous Pending Balance:',
                        CurrencyFormatter.format(previousBalance, symbol: settings.currencySymbol),
                        const Color(0xFFFCD34D),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: newCustomerBalance > 0 ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'TOTAL OUTSTANDING BALANCE:',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                            Text(
                              CurrencyFormatter.format(newCustomerBalance, symbol: settings.currencySymbol),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: newCustomerBalance > 0 ? const Color(0xFFF87171) : const Color(0xFF4ADE80),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Note (Optional)
              const SizedBox(height: 14),
              AppTextField(
                controller: _noteController,
                hintText: 'Add note or payment reference (optional)...',
                prefixIcon: const Icon(Icons.note_alt_outlined, size: 16),
              ),
            ],
          ),
              ),
            ),
            const SizedBox(height: 16),

            // Actions: kept outside the scroll area so Confirm is always visible
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AppButton.ghost(
                  label: 'Cancel',
                  onPressed: () => Navigator.pop(context, null),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: _confirm,
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: const Text('Confirm & Finalize Sale'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF18181B),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMethodChip(String method, IconData icon, bool isDark) {
    final isSelected = _paymentMethod == method;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 16,
        color: isSelected ? Colors.white : (isDark ? Colors.grey.shade400 : Colors.grey.shade700),
      ),
      label: Text(method),
      selected: isSelected,
      selectedColor: const Color(0xFF18181B),
      backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        color: isSelected ? Colors.white : (isDark ? Colors.grey.shade300 : Colors.grey.shade800),
      ),
      onSelected: (val) {
        if (val) setState(() => _paymentMethod = method);
      },
    );
  }

  Widget _buildSummaryRow(String label, String value, Color valueColor, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: const Color(0xFFCBD5E1),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 14 : 12,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: valueColor,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }
}
