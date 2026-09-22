import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/calculator_dialog.dart';
import '../../../client/presentation/widgets/register_client_dialog.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../controllers/pos_controller.dart';

class LegacyCartPanel extends ConsumerStatefulWidget {
  final VoidCallback onF1Finalize;
  final VoidCallback onF2Invoice;
  final VoidCallback onF9Cancel;
  final VoidCallback onHoldSale;

  const LegacyCartPanel({
    super.key,
    required this.onF1Finalize,
    required this.onF2Invoice,
    required this.onF9Cancel,
    required this.onHoldSale,
  });

  @override
  ConsumerState<LegacyCartPanel> createState() => _LegacyCartPanelState();
}

class _LegacyCartPanelState extends ConsumerState<LegacyCartPanel> {
  String _numpadMode = 'qty'; // 'qty' or 'price'
  String _numpadDisplay = '';

  void _onNumpadDigit(String digit) {
    setState(() {
      if (_numpadDisplay.length < 8) {
        _numpadDisplay += digit;
      }
    });
    _applyNumpadValue();
  }

  void _onNumpadBackspace() {
    setState(() {
      if (_numpadDisplay.isNotEmpty) {
        _numpadDisplay = _numpadDisplay.substring(0, _numpadDisplay.length - 1);
      }
    });
    _applyNumpadValue();
  }

  void _onNumpadClear() {
    setState(() {
      _numpadDisplay = '';
    });
  }

  void _applyNumpadValue() {
    if (_numpadDisplay.isEmpty) return;
    final posState = ref.read(posControllerProvider);
    final posNotifier = ref.read(posControllerProvider.notifier);

    if (posState.cartItems.isEmpty) return;

    // Target the selected cart item, or the last item if none explicitly selected
    final targetId = posState.selectedCartItemId ?? posState.cartItems.last.product.id;
    final value = double.tryParse(_numpadDisplay);
    if (value == null) return;

    if (_numpadMode == 'qty') {
      final intQty = value.toInt();
      if (intQty > 0) {
        posNotifier.updateProductQuantity(targetId, intQty);
      }
    } else {
      if (value >= 0) {
        posNotifier.updateProductPrice(targetId, value);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final posState = ref.watch(posControllerProvider);
    final posNotifier = ref.read(posControllerProvider.notifier);
    final settings = ref.watch(settingsProvider);

    return Container(
      color: const Color(0xFFF1F5F9), // Light background for the container
      child: Column(
        children: [
          // 1. TICKET TABLE (Top half with light yellow parchment background matching Image 2)
          Expanded(
            flex: 5,
            child: Container(
              margin: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFDE7), // Authentic legacy yellow ticket background
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xFFD1D5DB), width: 1.2),
              ),
              child: Column(
                children: [
                  // Table Header
                  Container(
                    height: 28,
                    color: const Color(0xFF475569), // Dark slate header row
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        const SizedBox(width: 14), // Blue selection marker space
                        Expanded(
                          flex: 4,
                          child: Text(
                            ref.tr('product'),
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            ref.tr('price'),
                            textAlign: TextAlign.right,
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 42,
                          child: Text(
                            ref.tr('disc'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 4),
                        SizedBox(
                          width: 46,
                          child: Text(
                            ref.tr('qty'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          flex: 2,
                          child: Text(
                            ref.tr('total'),
                            textAlign: TextAlign.right,
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 24,
                          child: Text(
                            ref.tr('options'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 2),
                        SizedBox(
                          width: 24,
                          child: Text(
                            ref.tr('observations'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 2),
                        const SizedBox(
                          width: 26,
                          child: Text(
                            'C',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Table Body (Rows)
                  Expanded(
                    child: posState.cartItems.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.receipt_long_outlined, size: 36, color: Colors.amber.withValues(alpha: 0.5)),
                                const SizedBox(height: 6),
                                const Text(
                                  'Cart is empty',
                                  style: TextStyle(color: Color(0xFF78909C), fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                                const Text(
                                  'Tap products on the right to add to ticket',
                                  style: TextStyle(color: Color(0xFF90A4AE), fontSize: 11),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: posState.cartItems.length,
                            itemBuilder: (context, index) {
                              final item = posState.cartItems[index];
                              final isSelected = posState.selectedCartItemId == item.product.id ||
                                  (posState.selectedCartItemId == null && index == posState.cartItems.length - 1);

                              return InkWell(
                                onTap: () {
                                  posNotifier.selectCartItem(item.product.id);
                                  setState(() {
                                    _numpadDisplay = item.quantity.toString();
                                  });
                                },
                                child: Container(
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFFFFF59D) // Highlighted active item
                                        : (index % 2 == 0 ? Colors.transparent : const Color(0xFFFFFDE7)),
                                    border: const Border(
                                      bottom: BorderSide(color: Color(0xFFE5E7EB), width: 0.8),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      // Blue indicator bar on the far left for selected item (matches Image 2)
                                      Container(
                                        width: 10,
                                        height: double.infinity,
                                        color: isSelected ? const Color(0xFF1976D2) : Colors.transparent,
                                      ),
                                      const SizedBox(width: 4),

                                      // Product Name
                                      Expanded(
                                        flex: 4,
                                        child: Text(
                                          item.product.name,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                            color: const Color(0xFF1E293B),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),

                                      // Price
                                      Expanded(
                                        flex: 2,
                                        child: InkWell(
                                          onTap: () {
                                            posNotifier.selectCartItem(item.product.id);
                                            setState(() {
                                              _numpadMode = 'price';
                                              _numpadDisplay = item.overridePrice.toStringAsFixed(2);
                                            });
                                          },
                                          child: Text(
                                            CurrencyFormatter.format(item.overridePrice, symbol: settings.currencySymbol),
                                            textAlign: TextAlign.right,
                                            style: const TextStyle(
                                              fontFamily: 'monospace',
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),

                                      // Discount %
                                      const SizedBox(
                                        width: 42,
                                        child: Text(
                                          '0%',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                        ),
                                      ),

                                      // Quantity
                                      SizedBox(
                                        width: 46,
                                        child: InkWell(
                                          onTap: () {
                                            posNotifier.selectCartItem(item.product.id);
                                            setState(() {
                                              _numpadMode = 'qty';
                                              _numpadDisplay = item.quantity.toString();
                                            });
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(vertical: 2),
                                            decoration: BoxDecoration(
                                              color: isSelected ? const Color(0xFFFFEE58) : Colors.transparent,
                                              borderRadius: BorderRadius.circular(2),
                                            ),
                                            child: Text(
                                              'x${item.quantity}',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontFamily: 'monospace',
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: isSelected ? const Color(0xFF0D47A1) : const Color(0xFF1E293B),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),

                                      // Total
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          CurrencyFormatter.format(item.subtotal, symbol: settings.currencySymbol),
                                          textAlign: TextAlign.right,
                                          style: const TextStyle(
                                            fontFamily: 'monospace',
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),

                                      // Opt (Options)
                                      const SizedBox(
                                        width: 24,
                                        child: Icon(Icons.tune, size: 14, color: Color(0xFF94A3B8)),
                                      ),

                                      // Obs (Notes)
                                      const SizedBox(
                                        width: 24,
                                        child: Icon(Icons.notes, size: 14, color: Color(0xFF94A3B8)),
                                      ),

                                      // C (Delete / Clear)
                                      SizedBox(
                                        width: 26,
                                        child: IconButton(
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                          icon: const Icon(Icons.close, size: 15, color: Colors.redAccent),
                                          onPressed: () => posNotifier.removeProduct(item.product.id),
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
          ),

          // 2. MIDDLE BAR: Options buttons on left + Big Total on right (matches Image 2)
          Container(
            height: 48,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF334155), // Slate dark middle bar
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              children: [
                _middleBarButton(
                  icon: Icons.calculate_outlined,
                  label: 'Options',
                  onTap: () async {
                    final discount = await CalculatorDialog.show(
                      context,
                      title: 'Apply Discount Amount',
                      initialValue: posState.discount,
                      isInteger: false,
                    );
                    if (discount != null) {
                      posNotifier.setDiscount(discount);
                    }
                  },
                ),
                const SizedBox(width: 6),
                _middleBarButton(
                  icon: Icons.star_border,
                  label: '+ Opt.',
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Additional order options: standard tariff')),
                    );
                  },
                ),
                const SizedBox(width: 6),
                _middleBarButton(
                  icon: Icons.settings_outlined,
                  label: 'Config',
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Quick config: touch keypad ready')),
                    );
                  },
                ),
                const Spacer(),

                // Huge Net Total display (Image 2 style: "0 €")
                Text(
                  CurrencyFormatter.format(posState.netTotalPayable, symbol: settings.currencySymbol),
                  style: const TextStyle(
                    color: Color(0xFF4ADE80), // Vivid POS green total
                    fontFamily: 'monospace',
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),

          // 3. BOTTOM SPLIT: Touch Numpad (Left) + 2x5 Quick Action Buttons Grid (Right)
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // LEFT: Numeric Touch Keypad
                  Expanded(
                    flex: 4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.0),
                      ),
                      child: Column(
                        children: [
                          // Numpad Header & Display
                          Container(
                            height: 32,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  _numpadMode == 'qty' ? 'Quantity:' : 'Price:',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    _numpadDisplay.isEmpty ? '0' : _numpadDisplay,
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                InkWell(
                                  onTap: _onNumpadBackspace,
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    child: const Icon(Icons.backspace_outlined, size: 15, color: Color(0xFF64748B)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),

                          // Mode switch buttons (Qty vs Price)
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () => setState(() => _numpadMode = 'qty'),
                                  child: Container(
                                    height: 22,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: _numpadMode == 'qty' ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                    child: Text(
                                      'Qty',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: _numpadMode == 'qty' ? Colors.white : const Color(0xFF475569),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: InkWell(
                                  onTap: () => setState(() => _numpadMode = 'price'),
                                  child: Container(
                                    height: 22,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: _numpadMode == 'price' ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                    child: Text(
                                      'Price',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: _numpadMode == 'price' ? Colors.white : const Color(0xFF475569),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),

                          // Keypad Matrix
                          Expanded(
                            child: Column(
                              children: [
                                _numpadRow(['7', '8', '9']),
                                const SizedBox(height: 3),
                                _numpadRow(['4', '5', '6']),
                                const SizedBox(height: 3),
                                _numpadRow(['1', '2', '3']),
                                const SizedBox(height: 3),
                                _numpadRow(['0', '.', 'C']),
                                const SizedBox(height: 3),
                                Expanded(
                                  child: Material(
                                    color: const Color(0xFFE2E8F0),
                                    borderRadius: BorderRadius.circular(4),
                                    child: InkWell(
                                      onTap: () {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Barcode scanner active [F6]')),
                                        );
                                      },
                                      borderRadius: BorderRadius.circular(4),
                                      child: Container(
                                        alignment: Alignment.center,
                                        child: const Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.qr_code_scanner, size: 15, color: Color(0xFF334155)),
                                            SizedBox(width: 4),
                                            Text(
                                              'F6 Scanner',
                                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // RIGHT: 2x5 Quick Action Buttons Grid (matching Image 2)
                  Expanded(
                    flex: 6,
                    child: Column(
                      children: [
                        // Row 1: Finalize Sale [F1] | Cancel Sale [F9]
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                child: _posTouchButton(
                                  label: ref.tr('finalize_sale'),
                                  hotkey: 'F1',
                                  icon: Icons.check_circle_outline,
                                  color: const Color(0xFF1E88E5), // Blue accent
                                  textColor: Colors.white,
                                  onTap: widget.onF1Finalize,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _posTouchButton(
                                  label: ref.tr('cancel_sale'),
                                  hotkey: 'F9',
                                  icon: Icons.cancel_outlined,
                                  color: const Color(0xFFE53935), // Red accent
                                  textColor: Colors.white,
                                  onTap: widget.onF9Cancel,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Row 2: Finalize with Invoice [F2] | Hold Sale (Pending)
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                child: _posTouchButton(
                                  label: ref.tr('finalize_with_invoice'),
                                  hotkey: 'F2',
                                  icon: Icons.receipt_long,
                                  color: const Color(0xFF0284C7),
                                  textColor: Colors.white,
                                  onTap: widget.onF2Invoice,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _posTouchButton(
                                  label: ref.tr('hold_sale'),
                                  icon: Icons.pause_circle_outline,
                                  color: const Color(0xFFD97706), // Amber
                                  textColor: Colors.white,
                                  onTap: widget.onHoldSale,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Row 3: Assign Customer | Assign Table
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                child: _posTouchButton(
                                  label: ref.tr('assign_customer'),
                                  icon: Icons.person_outline,
                                  color: const Color(0xFFE2E8F0),
                                  textColor: const Color(0xFF1E293B),
                                  onTap: () => _showCustomerModal(context),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _posTouchButton(
                                  label: ref.tr('assign_table'),
                                  icon: Icons.table_restaurant,
                                  color: const Color(0xFFE2E8F0),
                                  textColor: const Color(0xFF1E293B),
                                  onTap: () => _showTableDialog(context, ref),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Row 4: Add Notes | Send to Kitchen
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                child: _posTouchButton(
                                  label: ref.tr('add_notes'),
                                  icon: Icons.edit_note,
                                  color: const Color(0xFFE2E8F0),
                                  textColor: const Color(0xFF1E293B),
                                  onTap: () => _showNotesDialog(context, ref),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _posTouchButton(
                                  label: ref.tr('send_to_kitchen'),
                                  icon: Icons.restaurant,
                                  color: const Color(0xFFE2E8F0),
                                  textColor: const Color(0xFF1E293B),
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Order sent to kitchen printer!'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Row 5: Apply Coupon | Print Draft
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                child: _posTouchButton(
                                  label: ref.tr('apply_coupon'),
                                  icon: Icons.local_offer_outlined,
                                  color: const Color(0xFFE2E8F0),
                                  textColor: const Color(0xFF1E293B),
                                  onTap: () async {
                                    final discount = await CalculatorDialog.show(
                                      context,
                                      title: ref.tr('apply_discount'),
                                      initialValue: posState.discount,
                                      isInteger: false,
                                    );
                                    if (discount != null) {
                                      posNotifier.setDiscount(discount);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _posTouchButton(
                                  label: ref.tr('print_draft'),
                                  icon: Icons.print_outlined,
                                  color: const Color(0xFFE2E8F0),
                                  textColor: const Color(0xFF1E293B),
                                  onTap: () {
                                    if (posState.cartItems.isEmpty) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Cart is empty. Add items first.')),
                                      );
                                      return;
                                    }
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Proforma / draft ticket sent to printer.')),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  Widget _middleBarButton({required IconData icon, required String label, required VoidCallback onTap}) {
    return Material(
      color: const Color(0xFF475569),
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: Colors.amberAccent),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _numpadRow(List<String> keys) {
    return Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: keys.map((k) {
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Material(
                color: k == 'C' ? const Color(0xFFFEE2E2) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(4),
                child: InkWell(
                  onTap: () {
                    if (k == 'C') {
                      _onNumpadClear();
                    } else {
                      _onNumpadDigit(k);
                    }
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: const Color(0xFFCBD5E1), width: 0.8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      k,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: k == 'C' ? Colors.red : const Color(0xFF1E293B),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _posTouchButton({
    required String label,
    String? hotkey,
    required IconData icon,
    required Color color,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: color == const Color(0xFFE2E8F0) ? const Color(0xFFCBD5E1) : color,
              width: 1.0,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            children: [
              Icon(icon, size: 16, color: textColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (hotkey != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: Text(
                    hotkey,
                    style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showCustomerModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Consumer(
        builder: (context, ref, _) {
          final db = ref.watch(dbServiceProvider);
          final clients = db.getClients();

          return Container(
            height: MediaQuery.of(context).size.height * 0.75,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.people_alt_outlined, color: Color(0xFF1E88E5)),
                      const SizedBox(width: 10),
                      const Text(
                        'Select or Register Customer',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const Spacer(),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.person_add, size: 16),
                        label: const Text('New Customer'),
                        onPressed: () {
                          RegisterClientDialog.show(context);
                        },
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    itemCount: clients.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final client = clients[index];
                      return ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.person, size: 18)),
                        title: Text(client.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        subtitle: Text('${client.phoneNumber} · ${client.fullAddress}', style: const TextStyle(fontSize: 11)),
                        trailing: ElevatedButton(
                          onPressed: () {
                            ref.read(posControllerProvider.notifier).selectClient(client);
                            Navigator.pop(ctx);
                          },
                          child: const Text('Select', style: TextStyle(fontSize: 11)),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showTableDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(text: ref.read(posControllerProvider).tableNumber);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Assign Table / Location'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Table Number',
                hintText: 'e.g. Table 5',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: ['---', 'Table 1', 'Table 2', 'Table 3', 'Table 4', 'Bar 1'].map((t) {
                return ActionChip(
                  label: Text(t),
                  onPressed: () {
                    ref.read(posControllerProvider.notifier).setTableNumber(t);
                    Navigator.pop(ctx);
                  },
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              ref.read(posControllerProvider.notifier).setTableNumber(controller.text.trim());
              Navigator.pop(ctx);
            },
            child: const Text('Save Table'),
          ),
        ],
      ),
    );
  }

  void _showNotesDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(text: ref.read(posControllerProvider).orderNotes);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Order Notes / Observations'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Notes',
            hintText: 'e.g. Deliver before 2 PM, urgent packing, etc.',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              ref.read(posControllerProvider.notifier).setOrderNotes(controller.text.trim());
              Navigator.pop(ctx);
            },
            child: const Text('Save Notes'),
          ),
        ],
      ),
    );
  }
}
