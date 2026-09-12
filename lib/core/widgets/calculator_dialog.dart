simport 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_radii_shadows.dart';
import '../theme/app_typography.dart';
import '../extensions/build_context_extensions.dart';

class CalculatorDialog extends StatefulWidget {
  final String title;
  final double initialValue;
  final bool isInteger;

  const CalculatorDialog({
    super.key,
    required this.title,
    required this.initialValue,
    this.isInteger = false,
  });

  static Future<double?> show(
    BuildContext context, {
    required String title,
    required double initialValue,
    bool isInteger = false,
  }) {
    return showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CalculatorDialog(
        title: title,
        initialValue: initialValue,
        isInteger: isInteger,
      ),
    );
  }

  @override
  State<CalculatorDialog> createState() => _CalculatorDialogState();
}

class _CalculatorDialogState extends State<CalculatorDialog> {
  late String _displayValue;
  bool _shouldResetOnNextPress = true;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.isInteger) {
      _displayValue = widget.initialValue.toInt().toString();
    } else {
      _displayValue = widget.initialValue % 1 == 0
          ? widget.initialValue.toInt().toString()
          : widget.initialValue.toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _onDigitPress(String digit) {
    setState(() {
      if (_shouldResetOnNextPress) {
        if (digit == '0' || digit == '00') {
          _displayValue = '0';
        } else {
          _displayValue = digit;
        }
        _shouldResetOnNextPress = false;
        return;
      }

      if (_displayValue == '0') {
        if (digit == '0' || digit == '00') {
          return; // Leading zero guard
        }
        _displayValue = digit;
        return;
      }

      _displayValue += digit;
    });
  }

  void _onDecimalPress() {
    if (widget.isInteger) return; // Inert in integer mode
    setState(() {
      if (_shouldResetOnNextPress) {
        _displayValue = '0.';
        _shouldResetOnNextPress = false;
        return;
      }
      if (!_displayValue.contains('.')) {
        _displayValue += '.';
      }
    });
  }

  void _onBackspacePress() {
    setState(() {
      if (_displayValue.length > 1) {
        _displayValue = _displayValue.substring(0, _displayValue.length - 1);
      } else {
        _displayValue = '0';
        _shouldResetOnNextPress = true;
      }
    });
  }

  void _onClearPress() {
    setState(() {
      _displayValue = '0';
      _shouldResetOnNextPress = true;
    });
  }

  void _onConfirmPress() {
    final parsed = double.tryParse(_displayValue);
    if (parsed != null) {
      Navigator.of(context).pop(parsed);
    } else {
      Navigator.of(context).pop(widget.initialValue);
    }
  }

  void _onCancelPress() {
    Navigator.of(context).pop(null);
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return;

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      _onConfirmPress();
    } else if (key == LogicalKeyboardKey.escape) {
      _onCancelPress();
    } else if (key == LogicalKeyboardKey.backspace) {
      _onBackspacePress();
    } else if (key == LogicalKeyboardKey.period ||
        key == LogicalKeyboardKey.numpadDecimal ||
        key == LogicalKeyboardKey.comma) {
      _onDecimalPress();
    } else {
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
        _onDigitPress(digit);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final secondaryBg = isDark ? AppColors.darkSecondary : AppColors.lightSecondary;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        border: Border(top: BorderSide(color: border, width: 1.0)),
      ),
      child: KeyboardListener(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: textMuted.withValues(alpha: 0.3),
                  borderRadius: AppRadiiShadows.borderRadiusFull,
                ),
              ),
              Text(
                widget.title,
                style: AppTypography.heading(textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: secondaryBg,
                  borderRadius: AppRadiiShadows.borderRadiusMd,
                  border: Border.all(color: border, width: 1.0),
                ),
                alignment: Alignment.centerRight,
                child: Text(
                  _displayValue,
                  style: AppTypography.mono(textPrimary, fontSize: 24, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 16),
              Column(
                children: [
                  _buildKeypadRow(['7', '8', '9', '⌫']),
                  const SizedBox(height: 8),
                  _buildKeypadRow(['4', '5', '6', 'C']),
                  const SizedBox(height: 8),
                  _buildKeypadRow(['1', '2', '3', '.']),
                  const SizedBox(height: 8),
                  _buildKeypadRow(['0', '00', '', '✓']),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: _onCancelPress,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.destructive,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadRow(List<String> keys) {
    return Row(
      children: keys.map((keyLabel) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _buildKeypadButton(keyLabel),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildKeypadButton(String label) {
    if (label.isEmpty) {
      return const SizedBox(height: 48);
    }

    final isDark = context.isDarkMode;
    final secondaryBg = isDark ? AppColors.darkSecondary : AppColors.lightSecondary;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final isConfirm = label == '✓';
    final isDecimal = label == '.';
    final isDisabledDecimal = isDecimal && widget.isInteger;

    Color bg = isConfirm ? AppColors.lightPrimary : secondaryBg;
    Color fg = isConfirm ? AppColors.lightOnPrimary : textPrimary;
    if (isDark && isConfirm) {
      bg = AppColors.darkPrimary;
      fg = AppColors.darkOnPrimary;
    }
    if (isDisabledDecimal) {
      fg = isDark ? AppColors.darkTextMuted.withValues(alpha: 0.3) : AppColors.lightTextMuted.withValues(alpha: 0.3);
    }

    VoidCallback? onPressed;
    if (label == '⌫') {
      onPressed = _onBackspacePress;
    } else if (label == 'C') {
      onPressed = _onClearPress;
    } else if (label == '✓') {
      onPressed = _onConfirmPress;
    } else if (label == '.') {
      onPressed = isDisabledDecimal ? null : _onDecimalPress;
    } else {
      onPressed = () => _onDigitPress(label);
    }

    return SizedBox(
      height: 48,
      child: Material(
        color: bg,
        borderRadius: AppRadiiShadows.borderRadiusMd,
        child: InkWell(
          onTap: onPressed,
          borderRadius: AppRadiiShadows.borderRadiusMd,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: AppRadiiShadows.borderRadiusMd,
              border: Border.all(color: border, width: 0.5),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: isDecimal || isConfirm || label == '⌫' || label == 'C'
                  ? TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: fg)
                  : AppTypography.mono(fg, fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}
