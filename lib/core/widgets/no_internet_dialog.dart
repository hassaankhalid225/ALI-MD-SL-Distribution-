import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/network_monitor.dart';
import '../extensions/build_context_extensions.dart';
import 'app_feedback.dart';

class NoInternetDialog extends ConsumerStatefulWidget {
  const NoInternetDialog({super.key});

  /// Shows the dialog and returns true if connection is restored, false if dismissed while still offline.
  static Future<bool> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const NoInternetDialog(),
    );
    return result ?? false;
  }

  /// Convenience guard: Checks connection. If offline, presents the dialog and returns false.
  /// If online, returns true immediately. Works with both WidgetRef and Ref.
  static Future<bool> ensureOnline(BuildContext context, dynamic ref) async {
    NetworkMonitor monitor;
    if (ref is WidgetRef) {
      monitor = ref.read(networkMonitorProvider.notifier);
    } else if (ref is Ref) {
      monitor = ref.read(networkMonitorProvider.notifier);
    } else {
      return true;
    }
    final isOnline = await monitor.checkConnection();
    if (!isOnline) {
      if (context.mounted) {
        return await show(context);
      }
      return false;
    }
    return true;
  }

  @override
  ConsumerState<NoInternetDialog> createState() => _NoInternetDialogState();
}

class _NoInternetDialogState extends ConsumerState<NoInternetDialog> {
  bool _isRetrying = false;

  Future<void> _handleRetry() async {
    setState(() => _isRetrying = true);
    final online = await ref.read(networkMonitorProvider.notifier).checkConnection(force: true);
    setState(() => _isRetrying = false);

    if (!mounted) return;
    if (online) {
      Navigator.of(context).pop(true);
      AppFeedback.showSuccess(
        context,
        '✓ Conexión con el servidor restablecida correctamente.',
      );
    } else {
      AppFeedback.showError(
        context,
        'Sigue sin conexión. Por favor comprueba tu cable de red, router o WiFi.',
        title: 'Sin Internet',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final cardBg = isDark ? const Color(0xFF1E222D) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1E293B);
    final textMuted = isDark ? Colors.white70 : const Color(0xFF64748B);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: cardBg,
      elevation: 12,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon Header
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.red.withValues(alpha: 0.12),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.3), width: 1.5),
                ),
                child: const Icon(
                  Icons.wifi_off_rounded,
                  color: Colors.redAccent,
                  size: 36,
                ),
              ),
              const SizedBox(height: 18),

              // Title
              Text(
                'Sin Conexión al Servidor',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 6),

              // Status badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.25)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, color: Colors.redAccent, size: 8),
                    SizedBox(width: 6),
                    Text(
                      'Modo 100% ONLINE Requerido',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Description
              Text(
                'El sistema está configurado en modo exclusivamente ONLINE. No se detecta conexión con el servidor central en la nube.\n\nPara garantizar la sincronización exacta de inventario, tickets y clientes, no es posible guardar ni añadir datos sin Internet.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: textMuted,
                ),
              ),
              const SizedBox(height: 24),

              // Actions
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        side: BorderSide(
                          color: isDark ? Colors.white24 : Colors.grey.shade300,
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(
                        'Cerrar',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: textMuted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                      ),
                      onPressed: _isRetrying ? null : _handleRetry,
                      child: _isRetrying
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.refresh_rounded, size: 17),
                                SizedBox(width: 6),
                                Text(
                                  'Reintentar Conexión',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
