import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../../core/widgets/app_badge.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../../billing/data/models/invoice_model.dart';
import '../../../billing/presentation/controllers/invoice_history_controller.dart';
import '../controllers/pos_controller.dart';

class PendingSalesDialog extends ConsumerStatefulWidget {
  final bool isDialog;

  const PendingSalesDialog({super.key, this.isDialog = false});

  static Future<void> show(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 800) {
      return showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => const PendingSalesDialog(isDialog: false),
      );
    }
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => const Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: SizedBox(
          width: 1180,
          child: PendingSalesDialog(isDialog: true),
        ),
      ),
    );
  }

  @override
  ConsumerState<PendingSalesDialog> createState() => _PendingSalesDialogState();
}

class _PendingSalesDialogState extends ConsumerState<PendingSalesDialog> {
  String _searchQuery = '';

  /// Sale shown in the detail panel of the table view
  int? _selectedId;

  /// Holds the keyboard while the window is open, so the arrow keys move the
  /// selected sale (also while typing in the search box)
  final FocusNode _keysNode = FocusNode(debugLabel: 'Pending sales keys');
  final ScrollController _tableScroll = ScrollController();

  /// Height of one row of the table
  static const double _rowHeight = 44;

  /// Sales currently listed (after the search), for the keyboard
  List<DBInvoice> _listed = const [];

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_keepKeyboard);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_keepKeyboard);
    _keysNode.dispose();
    _tableScroll.dispose();
    super.dispose();
  }

  /// Clicking an empty part of the window leaves the keyboard with nobody:
  /// give it back to the table so the arrow keys keep working.
  void _keepKeyboard() {
    if (!mounted || !widget.isDialog) return;
    final primary = FocusManager.instance.primaryFocus;
    if (primary != null && primary == _keysNode.enclosingScope && (ModalRoute.of(context)?.isCurrent ?? false)) {
      _keysNode.requestFocus();
    }
  }

  int get _selectedIndex {
    final index = _listed.indexWhere((inv) => inv.id == _selectedId);
    return index == -1 ? 0 : index;
  }

  void _select(int index) {
    if (_listed.isEmpty) return;
    final target = index.clamp(0, _listed.length - 1);
    setState(() => _selectedId = _listed[target].id);
    _scrollToRow(target);
  }

  /// Scrolls the table just enough to show the row
  void _scrollToRow(int index) {
    if (!_tableScroll.hasClients) return;
    final position = _tableScroll.position;
    final top = index * _rowHeight;
    final bottom = top + _rowHeight;
    double? offset;
    if (top < position.pixels) {
      offset = top;
    } else if (bottom > position.pixels + position.viewportDimension) {
      offset = bottom - position.viewportDimension;
    }
    if (offset != null) {
      _tableScroll.jumpTo(offset.clamp(position.minScrollExtent, position.maxScrollExtent));
    }
  }

  /// ↑ ↓ move the selection, PageUp/PageDown by a page, Home/End to the
  /// first and last sale (outside the search box), Enter opens it in the POS.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!widget.isDialog || _listed.isEmpty) return KeyEventResult.ignored;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final page = _tableScroll.hasClients
        ? (_tableScroll.position.viewportDimension / _rowHeight).floor().clamp(1, 1000)
        : 10;
    final typing = FocusManager.instance.primaryFocus != _keysNode;

    if (key == LogicalKeyboardKey.arrowDown) {
      _select(_selectedIndex + 1);
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _select(_selectedIndex - 1);
    } else if (key == LogicalKeyboardKey.pageDown) {
      _select(_selectedIndex + page);
    } else if (key == LogicalKeyboardKey.pageUp) {
      _select(_selectedIndex - page);
    } else if (key == LogicalKeyboardKey.home && !typing) {
      _select(0);
    } else if (key == LogicalKeyboardKey.end && !typing) {
      _select(_listed.length - 1);
    } else if ((key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) && event is KeyDownEvent) {
      _loadInvoiceIntoCart(ref, _listed[_selectedIndex], context);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(invoiceHistoryProvider);
    final db = ref.watch(dbServiceProvider);
    final settings = ref.watch(settingsProvider);
    final pendingInvoices = db.getPendingInvoices();

    final filtered = _searchQuery.trim().isEmpty
        ? pendingInvoices
        : pendingInvoices.where((inv) {
            final q = _searchQuery.trim().toLowerCase();
            final matchNum = inv.invoiceNumber.toLowerCase().contains(q);
            final matchClient = inv.client?.name.toLowerCase().contains(q) ?? false;
            final matchAddress = inv.client?.fullAddress.toLowerCase().contains(q) ?? false;
            final matchPhone = inv.client?.phoneNumber.contains(q) ?? false;
            return matchNum || matchClient || matchAddress || matchPhone;
          }).toList();
    _listed = filtered;

    return Focus(
      focusNode: _keysNode,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Container(
        height: widget.isDialog
            ? (MediaQuery.of(context).size.height - 40).clamp(420.0, 700.0)
            : MediaQuery.of(context).size.height * 0.85,
        margin: EdgeInsets.only(top: widget.isDialog ? 0 : 20),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: widget.isDialog
              ? BorderRadius.circular(16)
              : const BorderRadius.vertical(top: Radius.circular(16)),
          border: widget.isDialog
              ? Border.all(color: Theme.of(context).dividerColor, width: 1.0)
              : null,
        ),
        child: Column(
          children: [
            // Header Info
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Colors.amber,
                    child: Icon(Icons.history_outlined, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pending Sales',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Select a pending order to load to ticket or finalize',
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: AppTextField(
                hintText: 'Search pending sales by customer, restaurant, or invoice...',
                prefixIcon: const Icon(Icons.search, size: 16),
                onChanged: (val) => setState(() => _searchQuery = val),
              ),
            ),
            const Divider(height: 1),

            // Orders: table with a detail panel on desktop, cards on phones
            Expanded(
              child: widget.isDialog && filtered.isNotEmpty
                  ? _buildTableView(filtered, settings.currencySymbol)
                  : filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inbox_outlined, size: 48, color: Colors.grey[400]),
                            const SizedBox(height: 12),
                            Text(
                              _searchQuery.isEmpty ? 'No pending sales at this moment' : 'No matching pending sales found',
                              style: TextStyle(color: Colors.grey[600], fontSize: 13),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final inv = filtered[index];

                        return Card(
                          elevation: 1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(color: Colors.amber.withValues(alpha: 0.5)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      inv.invoiceNumber,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                    const SizedBox(width: 8),
                                    const AppBadge(
                                      label: 'PENDING',
                                      variant: AppBadgeVariant.warning,
                                    ),
                                    const Spacer(),
                                    Text(
                                      CurrencyFormatter.format(inv.totalAmount, symbol: settings.currencySymbol),
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.blueAccent),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.store, size: 14, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        '${inv.client?.name ?? "General Customer"} \u00b7 ${inv.client?.fullAddress ?? ""}',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey[800]),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Text(
                                      DateFormatter.formatDateTime(inv.issueDate),
                                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                    ),
                                  ],
                                ),
                                const Divider(height: 16),
                                ...inv.items.map((item) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 2.0),
                                    child: Row(
                                      children: [
                                        Text('${item.quantity}x ', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                        Expanded(child: Text(item.productName, style: const TextStyle(fontSize: 12))),
                                        Text(
                                          CurrencyFormatter.format(item.totalPrice, symbol: settings.currencySymbol),
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    AppButton.destructive(
                                      label: 'Cancel',
                                      icon: const Icon(Icons.delete_outline, size: 14),
                                      fontSize: 12,
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      onPressed: () => _confirmDeletePendingInvoice(ref, inv, context),
                                    ),
                                    const SizedBox(width: 8),
                                    AppButton.outline(
                                      label: 'View / Print',
                                      icon: const Icon(Icons.print_outlined, size: 14),
                                      fontSize: 12,
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      onPressed: () async {
                                        final edit = await PrinterHelper.showPrintPreview(
                                          context,
                                          invoice: inv,
                                          settings: settings,
                                          allowEdit: true,
                                        );
                                        if (edit && context.mounted) _loadInvoiceIntoCart(ref, inv, context);
                                      },
                                    ),
                                    const SizedBox(width: 8),
                                    AppButton.primary(
                                      label: 'Edit in POS',
                                      icon: const Icon(Icons.edit_note_outlined, size: 16),
                                      fontSize: 12,
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      onPressed: () {
                                        _loadInvoiceIntoCart(ref, inv, context);
                                      },
                                    ),
                                  ],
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

  // --- Desktop: table of pending sales + detail of the selected one ---

  static const _rowColor = Color(0xFFFEF3C7);
  static const _rowAltColor = Color(0xFFFDE68A);
  static const _selectedColor = Color(0xFF1E3A8A);
  static const _headerColor = Color(0xFF334155);

  Widget _buildTableView(List<DBInvoice> sales, String currency) {
    final selected = sales.firstWhere((inv) => inv.id == _selectedId, orElse: () => sales.first);

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 62, child: _buildSalesTable(sales, selected, currency)),
                const SizedBox(width: 12),
                Expanded(flex: 38, child: _buildSaleDetail(selected, currency)),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text(
                '${sales.length} pending · Total ${CurrencyFormatter.format(sales.fold<double>(0, (sum, inv) => sum + inv.totalAmount), symbol: currency)}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              AppButton.destructive(
                label: 'Cancel',
                icon: const Icon(Icons.delete_outline, size: 18),
                fontSize: 14,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                onPressed: () => _confirmDeletePendingInvoice(ref, selected, context),
              ),
              const SizedBox(width: 10),
              AppButton.outline(
                label: 'View / Print',
                icon: const Icon(Icons.print_outlined, size: 18),
                fontSize: 14,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                onPressed: () async {
                  final edit = await PrinterHelper.showPrintPreview(
                    context,
                    invoice: selected,
                    settings: ref.read(settingsProvider),
                    allowEdit: true,
                  );
                  if (edit && context.mounted) _loadInvoiceIntoCart(ref, selected, context);
                },
              ),
              const SizedBox(width: 10),
              AppButton.primary(
                label: 'Edit in POS',
                icon: const Icon(Icons.edit_note_outlined, size: 20),
                fontSize: 14,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                onPressed: () => _loadInvoiceIntoCart(ref, selected, context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSalesTable(List<DBInvoice> sales, DBInvoice selected, String currency) {
    const headerStyle = TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Colors.white);

    return Container(
      decoration: BoxDecoration(
        color: _rowColor.withValues(alpha: 0.35),
        border: Border.all(color: const Color(0xFFD97706).withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: _headerColor,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: const Row(
              children: [
                SizedBox(width: 70, child: Text('Sale', style: headerStyle)),
                SizedBox(width: 136, child: Text('Date', style: headerStyle)),
                Expanded(child: Text('Customer', style: headerStyle)),
                SizedBox(
                  width: 56,
                  child: Text('Items', textAlign: TextAlign.center, style: headerStyle),
                ),
                SizedBox(
                  width: 96,
                  child: Text('Total', textAlign: TextAlign.right, style: headerStyle),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: _tableScroll,
              itemExtent: _rowHeight,
              itemCount: sales.length,
              itemBuilder: (context, index) {
                final inv = sales[index];
                final isSelected = inv.id == selected.id;
                final textColor = isSelected ? Colors.white : const Color(0xFF0F172A);
                final cellStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor);
                final itemCount = inv.items.fold<int>(0, (sum, item) => sum + item.quantity);

                return Material(
                  color: isSelected
                      ? _selectedColor
                      : (index.isEven ? _rowColor : _rowAltColor.withValues(alpha: 0.55)),
                  child: InkWell(
                    onTap: () {
                      setState(() => _selectedId = inv.id);
                      _keysNode.requestFocus();
                    },
                    // Double click opens the sale for editing, like the old program
                    onDoubleTap: () => _loadInvoiceIntoCart(ref, inv, context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 70,
                            child: Text(inv.invoiceNumber, style: cellStyle.copyWith(fontWeight: FontWeight.w800)),
                          ),
                          SizedBox(
                            width: 136,
                            child: Text(DateFormatter.formatDateTime(inv.issueDate), style: cellStyle),
                          ),
                          Expanded(
                            child: Text(
                              inv.client?.name ?? 'General Customer',
                              style: cellStyle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(
                            width: 56,
                            child: Text('$itemCount', textAlign: TextAlign.center, style: cellStyle),
                          ),
                          SizedBox(
                            width: 96,
                            child: Text(
                              CurrencyFormatter.format(inv.totalAmount, symbol: currency),
                              textAlign: TextAlign.right,
                              style: cellStyle.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaleDetail(DBInvoice inv, String currency) {
    const headerStyle = TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Colors.white);
    final address = inv.client?.fullAddress ?? '';

    return Container(
      decoration: BoxDecoration(
        color: _rowColor.withValues(alpha: 0.35),
        border: Border.all(color: const Color(0xFFD97706).withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: _headerColor,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Text('Sale detail · ${inv.invoiceNumber}', style: headerStyle),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  inv.client?.name ?? 'General Customer',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (address.trim().isNotEmpty)
                  Text(
                    address,
                    style: TextStyle(fontSize: 12.5, color: Colors.grey[700]),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                Text(
                  DateFormatter.formatDateTime(inv.issueDate),
                  style: TextStyle(fontSize: 12.5, color: Colors.grey[700]),
                ),
              ],
            ),
          ),
          Container(
            color: _rowAltColor.withValues(alpha: 0.8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: const Row(
              children: [
                Expanded(
                  child: Text('Product', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                ),
                SizedBox(
                  width: 44,
                  child: Text(
                    'Qty',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
                SizedBox(
                  width: 84,
                  child: Text(
                    'Total',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: inv.items.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: const Color(0xFFD97706).withValues(alpha: 0.25)),
              itemBuilder: (context, index) {
                final item = inv.items[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.productName,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text(
                          '${item.quantity}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                      ),
                      SizedBox(
                        width: 84,
                        child: Text(
                          CurrencyFormatter.format(item.totalPrice, symbol: currency),
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Container(
            color: AppColors.posTotalBarDark,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                const Text(
                  'TOTAL',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
                ),
                const Spacer(),
                Text(
                  CurrencyFormatter.format(inv.totalAmount, symbol: currency),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _loadInvoiceIntoCart(WidgetRef ref, DBInvoice invoice, BuildContext context) {
    final db = ref.read(dbServiceProvider);
    final posNotifier = ref.read(posControllerProvider.notifier);

    posNotifier.loadPendingInvoice(invoice, db);

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Loaded pending order ${invoice.invoiceNumber} to POS. You can now edit items, quantities, or prices.'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _confirmDeletePendingInvoice(WidgetRef ref, DBInvoice invoice, BuildContext context) async {
    final confirm = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AppBottomSheet(
        title: '¿Cancelar y eliminar pedido pendiente?',
        content: Text(
          '¿Deseas cancelar y eliminar definitivamente este pedido pendiente (${invoice.invoiceNumber})? Se borrará de la lista de pedidos.',
        ),
        actions: [
          AppButton.ghost(label: 'No', onPressed: () => Navigator.pop(ctx, false)),
          const SizedBox(width: 8),
          AppButton.destructive(label: 'Sí, Eliminar', onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      try {
        final db = ref.read(dbServiceProvider);
        await db.deleteInvoice(invoice.id);
        ref.read(invoiceHistoryProvider.notifier).loadInvoices();
        final posState = ref.read(posControllerProvider);
        if (posState.editingPendingInvoice?.id == invoice.id) {
          ref.read(posControllerProvider.notifier).clearCart();
        }
        if (context.mounted) {
          AppFeedback.showInfo(context, 'Pedido pendiente ${invoice.invoiceNumber} eliminado.');
        }
        setState(() {});
      } catch (e) {
        if (context.mounted) {
          AppFeedback.showError(context, 'Error al eliminar pedido: $e');
        }
      }
    }
  }
}
