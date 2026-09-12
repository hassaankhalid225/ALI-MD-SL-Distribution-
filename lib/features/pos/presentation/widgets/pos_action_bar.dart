import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii_shadows.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../controllers/pos_controller.dart';

/// Compact touch numpad & physical keyboard listener used to override Qty / Price quickly.
class QuickNumpad extends ConsumerStatefulWidget {
  const QuickNumpad({super.key});

  @override
  ConsumerState<QuickNumpad> createState() => _QuickNumpadState();
}

class _QuickNumpadState extends ConsumerState<QuickNumpad> {
  String _mode = 'qty'; // 'qty' or 'price'
  String _display = '0';
  bool _expanded = false;
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _append(String digit) {
    setState(() {
      if (_display == '0') {
        _display = digit == '.' ? '0.' : digit;
      } else {
        if (digit == '.') {
          if (!_display.contains('.')) {
            _display += '.';
          }
        } else if (_display.replaceAll('.', '').length < 8) {
          _display += digit;
        }
      }
    });
  }

  void _backspace() {
    setState(() {
      if (_display.length > 1) {
        _display = _display.substring(0, _display.length - 1);
      } else {
        _display = '0';
      }
    });
  }

  void _clear() => setState(() => _display = '0');

  void _apply() {
    final posNotifier = ref.read(posControllerProvider.notifier);
    final posState = ref.read(posControllerProvider);
    if (posState.cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No items in cart to update.'),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }
    final value = double.tryParse(_display) ?? 0;
    final lastItem = posState.cartItems.last;
    if (_mode == 'qty') {
      final newQty = value.toInt();
      posNotifier.updateProductQuantity(lastItem.product.id, newQty);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Set ${lastItem.product.name} Qty to $newQty'),
          duration: const Duration(milliseconds: 1200),
        ),
      );
    } else {
      posNotifier.updateProductPrice(lastItem.product.id, value);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Set ${lastItem.product.name} Price to €${value.toStringAsFixed(2)}'),
          duration: const Duration(milliseconds: 1200),
        ),
      );
    }
    setState(() => _display = '0');
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      _apply();
      return;
    }
    if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.keyC) {
      _clear();
      return;
    }
    if (key == LogicalKeyboardKey.backspace || key == LogicalKeyboardKey.delete) {
      _backspace();
      return;
    }
    if (key == LogicalKeyboardKey.period ||
        key == LogicalKeyboardKey.numpadDecimal ||
        key == LogicalKeyboardKey.comma) {
      _append('.');
      return;
    }
    if (key == LogicalKeyboardKey.keyQ) {
      setState(() => _mode = 'qty');
      return;
    }
    if (key == LogicalKeyboardKey.keyP) {
      setState(() => _mode = 'price');
      return;
    }

    String? digit;
    if (key == LogicalKeyboardKey.digit0 || key == LogicalKeyboardKey.numpad0) {
      digit = '0';
    } else if (key == LogicalKeyboardKey.digit1 || key == LogicalKeyboardKey.numpad1) {
      digit = '1';
    } else if (key == LogicalKeyboardKey.digit2 || key == LogicalKeyboardKey.numpad2) {
      digit = '2';
    } else if (key == LogicalKeyboardKey.digit3 || key == LogicalKeyboardKey.numpad3) {
      digit = '3';
    } else if (key == LogicalKeyboardKey.digit4 || key == LogicalKeyboardKey.numpad4) {
      digit = '4';
    } else if (key == LogicalKeyboardKey.digit5 || key == LogicalKeyboardKey.numpad5) {
      digit = '5';
    } else if (key == LogicalKeyboardKey.digit6 || key == LogicalKeyboardKey.numpad6) {
      digit = '6';
    } else if (key == LogicalKeyboardKey.digit7 || key == LogicalKeyboardKey.numpad7) {
      digit = '7';
    } else if (key == LogicalKeyboardKey.digit8 || key == LogicalKeyboardKey.numpad8) {
      digit = '8';
    } else if (key == LogicalKeyboardKey.digit9 || key == LogicalKeyboardKey.numpad9) {
      digit = '9';
    } else if (event.character != null && RegExp(r'^[0-9]$').hasMatch(event.character!)) {
      digit = event.character;
    }

    if (digit != null) {
      _append(digit);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final secondaryBg = isDark ? AppColors.darkSecondary : AppColors.lightSecondary;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final posState = ref.watch(posControllerProvider);

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: secondaryBg,
          borderRadius: AppRadiiShadows.borderRadiusMd,
          border: Border.all(color: border, width: 1.0),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () {
                setState(() {
                  _expanded = !_expanded;
                  if (_expanded) {
                    _focusNode.requestFocus();
                  }
                });
              },
              borderRadius: AppRadiiShadows.borderRadiusMd,
              child: Row(
                children: [
                  _chip('Qty', _mode == 'qty', () {
                    setState(() => _mode = 'qty');
                    _focusNode.requestFocus();
                  }),
                  const SizedBox(width: 6),
                  _chip('Price', _mode == 'price', () {
                    setState(() => _mode = 'price');
                    _focusNode.requestFocus();
                  }),
                  const SizedBox(width: 8),
                  if (_expanded && posState.cartItems.isNotEmpty)
                    Expanded(
                      child: Text(
                        'Target: ${posState.cartItems.last.product.name} (x${posState.cartItems.last.quantity})',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    )
                  else
                    const Spacer(),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.keyboard, size: 14, color: textMuted),
                      const SizedBox(width: 4),
                      Text(
                        'Quick Keypad',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: textMuted),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                        size: 16,
                        color: textMuted,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_expanded) ...[
              const SizedBox(height: 5),

              // Display box with live keyboard prompt
              GestureDetector(
                onTap: () => _focusNode.requestFocus(),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : AppColors.lightCard,
                    borderRadius: AppRadiiShadows.borderRadiusMd,
                    border: Border.all(
                      color: _focusNode.hasFocus ? primary : border,
                      width: _focusNode.hasFocus ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _mode.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Type 0-9 / Numpad',
                        style: TextStyle(fontSize: 10, color: textMuted),
                      ),
                      const Spacer(),
                      Text(
                        _display,
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textPrimary),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),

              // Compact 4x3 Grid (height ~26px per row)
              for (final row in [
                ['1', '2', '3'],
                ['4', '5', '6'],
                ['7', '8', '9'],
                ['.', '0', 'C'],
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1.5),
                  child: Row(
                    children: row.map((k) {
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: _key(k, () {
                            _focusNode.requestFocus();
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
                height: 32,
                child: AppButton.primary(
                  label: 'Apply ($_mode) [Enter ↵]',
                  icon: const Icon(Icons.check, size: 15),
                  fullWidth: true,
                  onPressed: () {
                    _focusNode.requestFocus();
                    _apply();
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    final isDark = context.isDarkMode;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadiiShadows.borderRadiusFull,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: selected ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary) : Colors.transparent,
          borderRadius: AppRadiiShadows.borderRadiusFull,
          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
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
          height: 26,
          decoration: BoxDecoration(
            borderRadius: AppRadiiShadows.borderRadiusMd,
            border: Border.all(color: border, width: 0.5),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
