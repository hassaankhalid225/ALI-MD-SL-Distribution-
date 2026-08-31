import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii_shadows.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../controllers/pos_controller.dart';

/// Compact touch numpad used to override Qty / Price quickly.
class QuickNumpad extends ConsumerStatefulWidget {
  const QuickNumpad({super.key});

  @override
  ConsumerState<QuickNumpad> createState() => _QuickNumpadState();
}

class _QuickNumpadState extends ConsumerState<QuickNumpad> {
  String _mode = 'qty'; // 'qty' or 'price'
  String _display = '0';
  bool _expanded = false;

  void _append(String digit) {
    setState(() {
      if (_display == '0') {
        _display = digit;
      } else {
        if (_display.replaceAll('.', '').length < 8) {
          _display += digit;
        }
      }
    });
  }

  void _clear() => setState(() => _display = '0');

  void _apply() {
    final posNotifier = ref.read(posControllerProvider.notifier);
    final posState = ref.read(posControllerProvider);
    if (posState.cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay articulos en el carrito')),
      );
      return;
    }
    final value = double.tryParse(_display) ?? 0;
    final lastItem = posState.cartItems.last;
    if (_mode == 'qty') {
      posNotifier.updateProductQuantity(lastItem.product.id, value.toInt());
    } else {
      posNotifier.updateProductPrice(lastItem.product.id, value);
    }
    setState(() => _display = '0');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final secondaryBg = isDark ? AppColors.darkSecondary : AppColors.lightSecondary;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: secondaryBg,
        borderRadius: AppRadiiShadows.borderRadiusMd,
        border: Border.all(color: border, width: 1.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: AppRadiiShadows.borderRadiusMd,
            child: Row(
              children: [
                _chip('Qty', _mode == 'qty', () => setState(() => _mode = 'qty')),
                const SizedBox(width: 6),
                _chip('Price', _mode == 'price', () => setState(() => _mode = 'price')),
                const Spacer(),
                Text(
                  'Numpad rapido',
                  style: TextStyle(fontSize: 11, color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
                ),
                const SizedBox(width: 4),
                Icon(
                  _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                  size: 16,
                  color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                ),
              ],
            ),
          ),
          if (_expanded) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : AppColors.lightCard,
                borderRadius: AppRadiiShadows.borderRadiusMd,
                border: Border.all(color: border, width: 1.0),
              ),
              child: Text(
                _display,
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textPrimary),
              ),
            ),
            const SizedBox(height: 6),
            for (final row in [
              ['1', '2', '3'],
              ['4', '5', '6'],
              ['7', '8', '9'],
              ['.', '0', 'C'],
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: row.map((k) {
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: _key(k, () {
                          if (k == 'C') {
                            _clear();
                          } else {
                            _append(k);
                          }
                        }),
                      ),
                    );
                  }).toList(),
                ),
              ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: AppButton.primary(
                label: 'Aplicar',
                icon: const Icon(Icons.check, size: 16),
                fullWidth: true,
                onPressed: _apply,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    final isDark = context.isDarkMode;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadiiShadows.borderRadiusFull,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary) : Colors.transparent,
          borderRadius: AppRadiiShadows.borderRadiusFull,
          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: selected ? (isDark ? AppColors.darkOnPrimary : AppColors.lightOnPrimary) : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
          ),
        ),
      ),
    );
  }

  Widget _key(String label, VoidCallback onTap) {
    final isDark = context.isDarkMode;
    final bg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    return Material(
      color: bg,
      borderRadius: AppRadiiShadows.borderRadiusMd,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadiiShadows.borderRadiusMd,
        child: Container(
          height: 32,
          decoration: BoxDecoration(
            borderRadius: AppRadiiShadows.borderRadiusMd,
            border: Border.all(color: border, width: 0.5),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
