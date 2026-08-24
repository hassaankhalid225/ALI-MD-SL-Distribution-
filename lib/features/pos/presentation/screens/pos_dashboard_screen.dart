import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../widgets/category_bar.dart';
import '../widgets/product_grid.dart';
import '../widgets/cart_panel.dart';
import '../controllers/pos_controller.dart';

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

    return Scaffold(
      body: Column(
        children: [
          const SizedBox(height: 12),
          const CategoryBar(),
          const SizedBox(height: 8),
          Divider(height: 1, color: border),
          Expanded(
            child: Row(
              children: [
                const Expanded(
                  flex: 6,
                  child: ProductGrid(),
                ),
                const Expanded(
                  flex: 4,
                  child: CartPanel(),
                ),
              ],
            ),
          ),
        ],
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
            const SizedBox(height: 8),
            const CategoryBar(),
            const SizedBox(height: 8),
            Divider(height: 1, color: border),
            Expanded(
              child: TabBarView(
                children: [
                  const ProductGrid(),
                  const CartPanel(showBorder: false),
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
