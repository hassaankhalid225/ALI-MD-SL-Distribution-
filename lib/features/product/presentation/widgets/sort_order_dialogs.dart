import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/isar_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../data/models/category_model.dart';
import '../controllers/category_controller.dart';
import '../controllers/product_controller.dart';

/// One row of [ReorderDialog].
class ReorderItem {
  final int id;
  final String title;
  final String? subtitle;

  const ReorderItem({required this.id, required this.title, this.subtitle});
}

/// List the shop puts in its own order: drag a row by its handle or move it
/// with the arrows, then "Guardar". The first row is shown first in the POS.
class ReorderDialog extends StatefulWidget {
  final String title;
  final List<ReorderItem> items;
  final Future<void> Function(List<int> ids) onSave;

  const ReorderDialog({
    super.key,
    required this.title,
    required this.items,
    required this.onSave,
  });

  /// True when the new order was saved.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required List<ReorderItem> items,
    required Future<void> Function(List<int> ids) onSave,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReorderDialog(title: title, items: items, onSave: onSave),
    );
    return saved ?? false;
  }

  @override
  State<ReorderDialog> createState() => _ReorderDialogState();
}

class _ReorderDialogState extends State<ReorderDialog> {
  late final List<ReorderItem> _items = List.of(widget.items);
  bool _changed = false;
  bool _saving = false;

  void _move(int from, int to) {
    if (to < 0 || to >= _items.length || from == to) return;
    setState(() {
      _items.insert(to, _items.removeAt(from));
      _changed = true;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.onSave([for (final item in _items) item.id]);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppFeedback.showError(context, e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 560, maxHeight: height * 0.9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
              child: Text(widget.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Text(
                'Arrastre cada fila por el icono ☰ o use las flechas. '
                'La primera de la lista aparece primero en el TPV, y este orden ya no cambia.',
                style: TextStyle(fontSize: 13, color: Colors.black54),
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ReorderableListView.builder(
                shrinkWrap: true,
                buildDefaultDragHandles: false,
                itemCount: _items.length,
                onReorder: (from, to) => _move(from, to > from ? to - 1 : to),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  return Material(
                    key: ValueKey(item.id),
                    color: index.isEven ? const Color(0xFFFFFBEB) : Colors.white,
                    child: ListTile(
                      dense: true,
                      leading: SizedBox(
                        width: 28,
                        child: Text(
                          '${index + 1}',
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black54),
                        ),
                      ),
                      title: Text(item.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: item.subtitle == null ? null : Text(item.subtitle!),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Subir',
                            icon: const Icon(Icons.arrow_upward, size: 18),
                            onPressed: index == 0 || _saving ? null : () => _move(index, index - 1),
                          ),
                          IconButton(
                            tooltip: 'Bajar',
                            icon: const Icon(Icons.arrow_downward, size: 18),
                            onPressed: index == _items.length - 1 || _saving ? null : () => _move(index, index + 1),
                          ),
                          ReorderableDragStartListener(
                            index: index,
                            enabled: !_saving,
                            child: const MouseRegion(
                              cursor: SystemMouseCursors.grab,
                              child: Padding(
                                padding: EdgeInsets.all(8),
                                child: Icon(Icons.drag_handle),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _saving ? null : () => Navigator.pop(context, false),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: _changed && !_saving ? _save : null,
                    icon: _saving
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.check, size: 18),
                    label: const Text('Guardar orden'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Order of the categories in the POS bar.
Future<void> showCategoryOrderDialog(BuildContext context, WidgetRef ref) async {
  final db = ref.read(dbServiceProvider);
  final saved = await ReorderDialog.show(
    context,
    title: 'Ordenar categorías',
    items: [
      for (final c in db.getCategories())
        ReorderItem(id: c.id, title: c.name, subtitle: '${db.getProductsByCategory(c.id).length} productos'),
    ],
    onSave: db.saveCategoryOrder,
  );
  if (!saved) return;
  ref.read(categoryListProvider.notifier).loadCategories();
  ref.read(productCatalogProvider.notifier).loadProducts();
  if (context.mounted) AppFeedback.showSuccess(context, 'Orden de las categorías guardado.');
}

/// Order of the products of [category] in the POS.
Future<void> showProductOrderDialog(BuildContext context, WidgetRef ref, DBCategory category) async {
  final db = ref.read(dbServiceProvider);
  final currency = ref.read(settingsProvider).currencySymbol;
  final saved = await ReorderDialog.show(
    context,
    title: 'Ordenar productos · ${category.name}',
    items: [
      for (final p in db.getProductsByCategory(category.id))
        ReorderItem(id: p.id, title: p.name, subtitle: CurrencyFormatter.format(p.price, symbol: currency)),
    ],
    onSave: db.saveProductOrder,
  );
  if (!saved) return;
  ref.read(productCatalogProvider.notifier).loadProducts();
  if (context.mounted) AppFeedback.showSuccess(context, 'Orden de los productos de ${category.name} guardado.');
}

/// "Ordenar" button: order of the categories, or of the products of one category.
class SortOrderMenuButton extends ConsumerWidget {
  /// Small chip for the POS category bar; otherwise an outlined button.
  final bool compact;

  const SortOrderMenuButton({super.key, this.compact = false});

  static const _categoriesValue = -1;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoryListProvider);
    final selected = ref.watch(selectedCategoryProvider);

    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.swap_vert, size: compact ? 16 : 18, color: const Color(0xFF475569)),
        const SizedBox(width: 4),
        Text(
          'Ordenar',
          style: TextStyle(fontSize: compact ? 12.5 : 14, color: const Color(0xFF334155), fontWeight: FontWeight.w500),
        ),
      ],
    );

    return PopupMenuButton<int>(
      tooltip: 'Cambiar el orden de categorías o productos',
      onSelected: (value) {
        if (value == _categoriesValue) {
          showCategoryOrderDialog(context, ref);
        } else {
          final category = categories.where((c) => c.id == value).firstOrNull;
          if (category != null) showProductOrderDialog(context, ref, category);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: _categoriesValue,
          child: ListTile(
            dense: true,
            leading: Icon(Icons.category_outlined),
            title: Text('Ordenar categorías'),
          ),
        ),
        const PopupMenuDivider(),
        for (final c in categories)
          PopupMenuItem(
            value: c.id,
            child: ListTile(
              dense: true,
              leading: Icon(c.id == selected ? Icons.arrow_right : Icons.inventory_2_outlined),
              title: Text('Productos: ${c.name}'),
            ),
          ),
      ],
      child: Container(
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 5.5)
            : const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(compact ? 999 : 8),
          border: Border.all(color: const Color(0xFFCBD5E1)),
        ),
        child: label,
      ),
    );
  }
}
