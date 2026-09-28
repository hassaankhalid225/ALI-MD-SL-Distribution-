import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/isar_service.dart';
import '../extensions/build_context_extensions.dart';
import '../localization/app_localizations.dart';
import '../theme/app_colors.dart';
import '../widgets/app_feedback.dart';
import '../../features/billing/presentation/controllers/invoice_history_controller.dart';
import '../../features/client/presentation/controllers/client_controller.dart';
import '../../features/product/presentation/controllers/category_controller.dart';
import '../../features/product/presentation/controllers/product_controller.dart';

/// Provider tracking global data reload state
final isAppRefreshingProvider = StateProvider<bool>((ref) => false);

/// Central function to trigger a full background sync and rebuild all UI providers
Future<void> refreshAppData(WidgetRef ref, BuildContext context, {bool showFeedback = true}) async {
  if (ref.read(isAppRefreshingProvider)) return;

  ref.read(isAppRefreshingProvider.notifier).state = true;

  try {
    final db = ref.read(dbServiceProvider);
    await db.syncFromBackend();

    // Reload all feature notifiers so screens reflect live state
    ref.read(productCatalogProvider.notifier).loadProducts();
    ref.read(categoryListProvider.notifier).loadCategories();
    ref.read(clientListProvider.notifier).loadClients();
    ref.read(invoiceHistoryProvider.notifier).loadInvoices();

    if (showFeedback && context.mounted) {
      final isSpanish = ref.read(appLocalizationsProvider).languageCode == 'es';
      AppFeedback.showSuccess(
        context,
        isSpanish
            ? 'Página y datos actualizados correctamente'
            : 'Page and server data refreshed successfully',
        duration: const Duration(milliseconds: 1800),
      );
    }
  } catch (e) {
    if (showFeedback && context.mounted) {
      final isSpanish = ref.read(appLocalizationsProvider).languageCode == 'es';
      AppFeedback.showError(
        context,
        isSpanish ? 'Error al actualizar: $e' : 'Failed to refresh data: $e',
      );
    }
  } finally {
    ref.read(isAppRefreshingProvider.notifier).state = false;
  }
}

/// A modern, animated Reload / Refresh button that can be embedded anywhere
class AppReloadButton extends ConsumerStatefulWidget {
  final bool isCompact;
  final String? customLabel;
  final Color? color;
  final Color? backgroundColor;

  const AppReloadButton({
    super.key,
    this.isCompact = false,
    this.customLabel,
    this.color,
    this.backgroundColor,
  });

  const AppReloadButton.compact({
    super.key,
    this.color,
    this.backgroundColor,
    this.customLabel,
  }) : isCompact = true;

  @override
  ConsumerState<AppReloadButton> createState() => _AppReloadButtonState();
}

class _AppReloadButtonState extends ConsumerState<AppReloadButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    _animController.repeat();
    try {
      await refreshAppData(ref, context, showFeedback: true);
    } finally {
      if (mounted) {
        _animController.stop();
        _animController.reset();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRefreshing = ref.watch(isAppRefreshingProvider);
    final isDark = context.isDarkMode;
    final isSpanish = ref.watch(appLocalizationsProvider).languageCode == 'es';
    final label = widget.customLabel ?? (isSpanish ? 'Actualizar' : 'Refresh');

    // Keep animation in sync with global refreshing state
    if (isRefreshing && !_animController.isAnimating) {
      _animController.repeat();
    } else if (!isRefreshing && _animController.isAnimating) {
      _animController.stop();
      _animController.reset();
    }

    final defaultTextColor = isDark ? AppColors.darkTextPrimary : const Color(0xFF1E293B);
    final iconColor = widget.color ?? (isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7));

    if (widget.isCompact) {
      return Tooltip(
        message: label,
        child: InkWell(
          onTap: isRefreshing ? null : _handleRefresh,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: widget.backgroundColor ??
                  (isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.05)),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                width: 1.0,
              ),
            ),
            child: AnimatedBuilder(
              animation: _animController,
              builder: (context, child) {
                return Transform.rotate(
                  angle: _animController.value * 2 * math.pi,
                  child: Icon(
                    Icons.refresh_rounded,
                    size: 19,
                    color: isRefreshing ? iconColor.withValues(alpha: 0.7) : iconColor,
                  ),
                );
              },
            ),
          ),
        ),
      );
    }

    return InkWell(
      onTap: isRefreshing ? null : _handleRefresh,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: widget.backgroundColor ??
              (isDark
                  ? const Color(0xFF1E293B)
                  : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : const Color(0xFFCBD5E1),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _animController,
              builder: (context, child) {
                return Transform.rotate(
                  angle: _animController.value * 2 * math.pi,
                  child: Icon(
                    Icons.refresh_rounded,
                    size: 17,
                    color: iconColor,
                  ),
                );
              },
            ),
            const SizedBox(width: 7),
            Text(
              isRefreshing
                  ? (isSpanish ? 'Cargando...' : 'Refreshing...')
                  : label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: widget.color ?? defaultTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
