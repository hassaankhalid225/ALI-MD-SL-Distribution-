import 'package:flutter/material.dart';

/// Messages for the cashier.
///
/// The shop asked for no pop-ups at the bottom of the screen, in any
/// situation: confirmations ("saved", "quantity changed", ...) are not shown
/// at all, and problems the cashier has to know about (warnings and errors)
/// open a small window in the middle of the screen that is closed with
/// "Aceptar".
class AppFeedback {
  AppFeedback._();

  static bool _messageOpen = false;

  /// Confirmation of something that worked: not shown (shop's request).
  static void showSuccess(
    BuildContext context,
    String message, {
    String? title,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(milliseconds: 2200),
  }) {}

  /// Information about something that worked: not shown (shop's request).
  static void showInfo(
    BuildContext context,
    String message, {
    String? title,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(milliseconds: 2200),
  }) {}

  /// Something the cashier must do first (e.g. choose a client).
  static void showWarning(
    BuildContext context,
    String message, {
    String? title,
    Duration duration = const Duration(milliseconds: 2500),
  }) {
    _showMessage(
      context,
      title: title ?? 'Atención',
      message: message,
      icon: Icons.warning_amber_rounded,
      color: const Color(0xFFB45309),
    );
  }

  /// Something failed (e.g. no connection, the server did not save).
  static void showError(
    BuildContext context,
    String message, {
    String? title,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(milliseconds: 3500),
  }) {
    _showMessage(
      context,
      title: title ?? 'Error',
      message: message,
      icon: Icons.error_outline,
      color: const Color(0xFFB91C1C),
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void _showMessage(
    BuildContext context, {
    required String title,
    required String message,
    required IconData icon,
    required Color color,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (!context.mounted || _messageOpen) return;
    final navigator = Navigator.maybeOf(context, rootNavigator: true);
    if (navigator == null) return;

    // Opened just after the current code: callers often close their own dialog
    // right after reporting a problem, and must not close this window instead.
    Future.microtask(() async {
      if (!navigator.mounted || _messageOpen) return;
      _messageOpen = true;
      try {
        await showDialog<void>(
          context: navigator.context,
          builder: (dialogContext) => AlertDialog(
            icon: Icon(icon, color: color, size: 30),
            title: Text(title, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, height: 1.4)),
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              if (actionLabel != null && onAction != null)
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    onAction();
                  },
                  child: Text(actionLabel),
                ),
              FilledButton(
                autofocus: true,
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Aceptar'),
              ),
            ],
          ),
        );
      } finally {
        _messageOpen = false;
      }
    });
  }
}
