import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../product/presentation/controllers/product_controller.dart';
import '../widgets/category_bar.dart';
import '../widgets/pos_header_strip.dart';
import '../widgets/product_grid.dart';
import '../widgets/cart_panel.dart';
import '../controllers/pos_controller.dart';
import '../../../../core/localization/app_localizations.dart';

class PosDashboardScreen extends ConsumerWidget {
  const PosDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = context.isDarkMode;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    if (isMobile) {
      return _MobileLayout(isDark: isDark, border: border);
    }

    final posNotifier = ref.read(posControllerProvider.notifier);

    void onF1() => posNotifier.commitCheckout(context, markPending: true);
    void onF2() => posNotifier.commitCheckout(context, templateStyle: 'classic');
    void onF3() => posNotifier.commitCheckout(context, templateStyle: 'classic');
    void onF5() => posNotifier.clearCart();

    return Scaffold(
      body: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.f1): onF1,
          const SingleActivator(LogicalKeyboardKey.f2): onF2,
          const SingleActivator(LogicalKeyboardKey.f3): onF3,
          const SingleActivator(LogicalKeyboardKey.f5): onF5,
        },
        child: Focus(
          autofocus: true,
          child: Column(
            children: [
              // System Info Header Strip (Invoice #, Ticket #, Date, Cashier, Customer)
              const PosHeaderStrip(),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // LEFT HALF: Calculation & Cart (50% split)
                    const Expanded(
                      flex: 1,
                      child: CartPanel(),
                    ),
                    VerticalDivider(thickness: 1, width: 1, color: border),

                    // RIGHT HALF: Top Shortcuts Bar + CategoryBar + ProductGrid (50% split)
                    Expanded(
                      flex: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Top Shortcut Action Strip (moved above catalog as indicated in Image 1 arrow)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _ShortcutHint('F1', ref.tr('hold_sale'), onTap: onF1),
                                  const SizedBox(width: 8),
                                  _ShortcutHint('F2', ref.tr('finalize_sale'), onTap: onF2),
                                  const SizedBox(width: 8),
                                  _ShortcutHint('F3', ref.tr('finalize_with_invoice'), onTap: onF3),
                                  const SizedBox(width: 8),
                                  _ShortcutHint('F5', ref.tr('cancel_sale'), onTap: onF5),
                                ],
                              ),
                            ),
                          ),
                          Divider(height: 1, color: border),
                          const SizedBox(height: 6),
                          const ProductSearchBar(),
                          const SizedBox(height: 6),
                          const CategoryBar(),
                          const SizedBox(height: 6),
                          Divider(height: 1, color: border),
                          const Expanded(child: ProductGrid()),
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
    );
  }
}

class _ShortcutHint extends StatelessWidget {
  final String keyLabel;
  final String label;
  final VoidCallback? onTap;
  const _ShortcutHint(this.keyLabel, this.label, {this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: (isDark ? AppColors.darkPrimary : AppColors.lightPrimary).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                  width: 1.0,
                ),
              ),
              child: Text(
                keyLabel,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _MobileLayout extends ConsumerWidget {
  final bool isDark;
  final Color border;

  const _MobileLayout({required this.isDark, required this.border});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posState = ref.watch(posControllerProvider);
    final cartCount = posState.cartItems.fold(0, (sum, i) => sum + i.quantity);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: Column(
          children: [
            const PosHeaderStrip(),
            const SizedBox(height: 8),
            const ProductSearchBar(),
            const SizedBox(height: 6),
            const CategoryBar(),
            const SizedBox(height: 8),
            Divider(height: 1, color: border),
            const Expanded(
              child: TabBarView(
                children: [
                  ProductGrid(),
                  CartPanel(showBorder: false),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: Container(
          height: 48,
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: border, width: 1.0)),
          ),
          child: SafeArea(
            child: TabBar(
              labelPadding: const EdgeInsets.symmetric(horizontal: 16),
              tabs: [
                const Tab(icon: Icon(Icons.grid_view, size: 16), text: 'Products'),
                Tab(
                  icon: Badge(
                    isLabelVisible: cartCount > 0,
                    label: Text('$cartCount', style: const TextStyle(fontSize: 8)),
                    child: const Icon(Icons.shopping_cart_outlined, size: 16),
                  ),
                  text: 'Cart',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ProductSearchBar extends ConsumerStatefulWidget {
  const ProductSearchBar({super.key});

  @override
  ConsumerState<ProductSearchBar> createState() => _ProductSearchBarState();
}

class _ProductSearchBarState extends ConsumerState<ProductSearchBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(productSearchQueryProvider));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: TextField(
        controller: _controller,
        onChanged: (val) {
          ref.read(productSearchQueryProvider.notifier).state = val;
          setState(() {});
        },
        decoration: InputDecoration(
          hintText: 'Search product or scan barcode...',
          hintStyle: TextStyle(fontSize: 12, color: textMuted),
          prefixIcon: Icon(Icons.search, size: 17, color: textMuted),
          suffixIcon: _controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 15),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    _controller.clear();
                    ref.read(productSearchQueryProvider.notifier).state = '';
                    setState(() {});
                  },
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          isDense: true,
          filled: true,
          fillColor: isDark ? AppColors.darkCard : AppColors.lightCard,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: primary, width: 1.2),
          ),
        ),
        style: const TextStyle(fontSize: 12),
      ),
    );
  }
}
