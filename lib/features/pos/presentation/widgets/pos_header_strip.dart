import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/invoice_number_generator.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../controllers/pos_controller.dart';
import 'select_customer_dialog.dart';
import 'select_section_dialog.dart';
import '../../../../core/network/network_monitor.dart';
import '../../../../core/widgets/no_internet_dialog.dart';
import '../../../../core/widgets/app_feedback.dart';

class PosHeaderStrip extends ConsumerWidget {
  const PosHeaderStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(dbServiceProvider);
    final settings = ref.watch(settingsProvider);
    final posState = ref.watch(posControllerProvider);
    final isOnline = ref.watch(networkMonitorProvider);
    final isDark = context.isDarkMode;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final bg = isDark ? AppColors.darkSecondary : AppColors.lightSecondary;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    final now = DateTime.now();
    final currentSection = settings.getEffectiveSection();
    final currentYear = settings.getYearForSection(currentSection);
    final nextSeq = db.getNextSectionSequence(currentSection);
    final nextInvoiceNo = InvoiceNumberGenerator.generate(section: currentSection, sequence: nextSeq);
    final totalInvoicesCount = db.getInvoices().length;
    final sectionInvoicesCount = db.getInvoiceCountForSection(currentSection);

    final ticketSeq = db.getNextTicketSequence();
    final nextTicketNo = 'T-${ticketSeq.toString().padLeft(4, '0')}';
    final totalTicketsCount = db.getInvoices().where((i) => i.ticketNumber != null).length;

    final selectedClient = posState.selectedClient;
    final formattedDate = DateFormat('dd/MM/yyyy').format(now);

    if (isMobile) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          border: Border(bottom: BorderSide(color: border, width: 1.0)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            InkWell(
              onTap: () => SelectSectionDialog.show(context),
              borderRadius: BorderRadius.circular(4),
              child: _buildBadge(
                label: 'Sec: $currentSection',
                icon: Icons.layers_outlined,
                color: Colors.deepPurpleAccent,
                isDark: isDark,
              ),
            ),
            _buildBadge(
              label: posState.editingPendingInvoice != null
                  ? 'Inv: ${posState.editingPendingInvoice!.invoiceNumber}'
                  : 'Inv: $nextInvoiceNo',
              icon: Icons.receipt_outlined,
              color: posState.editingPendingInvoice != null ? Colors.orange : primary,
              isDark: isDark,
            ),
            _buildBadge(
              label: 'Ticket: $nextTicketNo',
              icon: Icons.confirmation_number_outlined,
              color: Colors.amber,
              isDark: isDark,
            ),
            InkWell(
              onTap: () {
                if (!isOnline) {
                  NoInternetDialog.show(context);
                } else {
                  AppFeedback.showInfo(context, 'Sistema 100% ONLINE.');
                }
              },
              child: _buildBadge(
                label: isOnline ? 'ONLINE' : 'OFFLINE',
                icon: isOnline ? Icons.wifi : Icons.wifi_off,
                color: isOnline ? Colors.green : Colors.red,
                isDark: isDark,
              ),
            ),
            Text(
              formattedDate,
              style: TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        border: Border(bottom: BorderSide(color: border, width: 1.0)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
        children: [
          // Section / Serie Selector (A to Z)
          InkWell(
            onTap: () => SelectSectionDialog.show(context),
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.deepPurpleAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.deepPurpleAccent.withValues(alpha: 0.35)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.layers_outlined, size: 15, color: Colors.deepPurpleAccent),
                  const SizedBox(width: 5),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Section ($currentYear)',
                        style: TextStyle(fontSize: 9, color: textMuted, fontWeight: FontWeight.w500),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Section $currentSection',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.deepPurpleAccent,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(Icons.arrow_drop_down, size: 14, color: Colors.deepPurpleAccent),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(height: 24, child: VerticalDivider(width: 1, color: border)),
          const SizedBox(width: 16),

          // Invoice / Pedido Info
          _buildInfoItem(
            icon: Icons.receipt_long_outlined,
            title: posState.editingPendingInvoice != null
                ? (settings.languageCode == 'es' ? 'Pedido Activo' : 'Active Order')
                : (settings.languageCode == 'es' ? 'Próximo Pedido' : 'Next Order'),
            value: posState.editingPendingInvoice != null
                ? posState.editingPendingInvoice!.invoiceNumber
                : nextInvoiceNo,
            extraBadge: posState.editingPendingInvoice != null
                ? (settings.languageCode == 'es' ? 'Editando Pendiente' : 'Editing Pending')
                : 'Sec $currentSection: $sectionInvoicesCount · Total: $totalInvoicesCount',
            primaryColor: posState.editingPendingInvoice != null ? Colors.orange : primary,
            isDark: isDark,
            textPrimary: textPrimary,
            textMuted: textMuted,
          ),
          const SizedBox(width: 16),
          SizedBox(height: 24, child: VerticalDivider(width: 1, color: border)),
          const SizedBox(width: 16),

          // Ticket Info
          _buildInfoItem(
            icon: Icons.confirmation_number_outlined,
            title: settings.languageCode == 'es' ? 'Próximo Ticket' : 'Next Ticket',
            value: nextTicketNo,
            extraBadge: 'Total: $totalTicketsCount',
            primaryColor: Colors.amber,
            isDark: isDark,
            textPrimary: textPrimary,
            textMuted: textMuted,
          ),
          const SizedBox(width: 16),
          SizedBox(height: 24, child: VerticalDivider(width: 1, color: border)),
          const SizedBox(width: 16),

          // Date Info
          _buildInfoItem(
            icon: Icons.calendar_today_outlined,
            title: settings.languageCode == 'es' ? 'Fecha' : 'Date',
            value: formattedDate,
            isDark: isDark,
            textPrimary: textPrimary,
            textMuted: textMuted,
          ),
          const SizedBox(width: 16),
          SizedBox(height: 24, child: VerticalDivider(width: 1, color: border)),
          const SizedBox(width: 16),

          // Terminal & Cashier
          _buildInfoItem(
            icon: Icons.point_of_sale_outlined,
            title: settings.languageCode == 'es' ? 'Terminal / Cajero' : 'Terminal / Cashier',
            value: 'POS 1 · ${settings.shopName}',
            isDark: isDark,
            textPrimary: textPrimary,
            textMuted: textMuted,
          ),
          const SizedBox(width: 24),

          // Active Customer Display
          InkWell(
            onTap: () => SelectCustomerDialog.show(context),
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: selectedClient != null
                    ? primary.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: selectedClient != null
                      ? primary.withValues(alpha: 0.4)
                      : border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selectedClient != null ? Icons.person : Icons.person_outline,
                    size: 16,
                    color: selectedClient != null ? primary : textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    selectedClient != null
                        ? '${settings.languageCode == "es" ? "Cliente:" : "Customer:"} ${selectedClient.name}'
                        : (settings.languageCode == 'es' ? 'Sin Cliente Asignado' : 'No Customer Assigned'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selectedClient != null ? FontWeight.bold : FontWeight.w500,
                      color: selectedClient != null ? primary : textMuted,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_drop_down, size: 16, color: selectedClient != null ? primary : textMuted),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(height: 24, child: VerticalDivider(width: 1, color: border)),
          const SizedBox(width: 16),

          // Real-time Online / Offline Indicator Chip
          InkWell(
            onTap: () {
              if (isOnline) {
                AppFeedback.showInfo(context, 'Sistema 100% ONLINE. Conectado al servidor.');
              } else {
                NoInternetDialog.show(context);
              }
            },
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isOnline
                    ? Colors.green.withValues(alpha: 0.12)
                    : Colors.red.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: isOnline
                      ? Colors.green.withValues(alpha: 0.4)
                      : Colors.red.withValues(alpha: 0.5),
                  width: 1.2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                    size: 14,
                    color: isOnline ? Colors.greenAccent.shade700 : Colors.redAccent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isOnline ? 'ONLINE' : 'SIN CONEXIÓN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isOnline ? (isDark ? Colors.greenAccent : Colors.green.shade800) : Colors.redAccent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
  }

  static Widget _buildInfoItem({
    required IconData icon,
    required String title,
    required String value,
    String? extraBadge,
    Color? primaryColor,
    required bool isDark,
    required Color textPrimary,
    required Color textMuted,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: primaryColor ?? textMuted),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w500),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: primaryColor ?? textPrimary,
                  ),
                ),
                if (extraBadge != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: (primaryColor ?? textPrimary).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      extraBadge,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: primaryColor ?? textPrimary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ],
    );
  }

  static Widget _buildBadge({
    required String label,
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }
}
