import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../product/data/models/product_model.dart';
import '../../../product/presentation/controllers/category_controller.dart';
import '../../../product/presentation/controllers/product_controller.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../controllers/pos_controller.dart';

class LegacyTouchTerminalPanel extends ConsumerStatefulWidget {
  const LegacyTouchTerminalPanel({super.key});

  @override
  ConsumerState<LegacyTouchTerminalPanel> createState() => _LegacyTouchTerminalPanelState();
}

class _LegacyTouchTerminalPanelState extends ConsumerState<LegacyTouchTerminalPanel> {
  int _activeTab = 0; // 0 = Touch Terminal, 1 = Barcode / Manual
  int _selectedKitchenCourse = 1;
  final TextEditingController _barcodeController = TextEditingController();
  final FocusNode _barcodeFocusNode = FocusNode();

  // Manual entry controllers
  final TextEditingController _manualNameController = TextEditingController();
  final TextEditingController _manualPriceController = TextEditingController();

  @override
  void dispose() {
    _barcodeController.dispose();
    _barcodeFocusNode.dispose();
    _manualNameController.dispose();
    _manualPriceController.dispose();
    super.dispose();
  }

  void _onBarcodeSubmitted(String code) {
    if (code.trim().isEmpty) return;
    final allProducts = ref.read(filteredProductCatalogProvider);
    final match = allProducts.where((p) =>
        (p.sku ?? '').toLowerCase() == code.trim().toLowerCase() ||
        p.name.toLowerCase().contains(code.trim().toLowerCase())).firstOrNull;

    if (match != null) {
      ref.read(posControllerProvider.notifier).addProductToCart(match);
      _barcodeController.clear();
      _barcodeFocusNode.requestFocus();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added: ${match.name}'), duration: const Duration(milliseconds: 1000)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Product not found: $code'), backgroundColor: Colors.orange),
      );
    }
  }

  void _addManualProduct() {
    final name = _manualNameController.text.trim();
    final price = double.tryParse(_manualPriceController.text.trim()) ?? 0.0;
    if (name.isEmpty || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter valid product name and price')),
      );
      return;
    }

    final customProduct = DBProduct(
      id: 999900 + (DateTime.now().millisecondsSinceEpoch % 1000),
      name: name,
      price: price,
    );

    ref.read(posControllerProvider.notifier).addProductToCart(customProduct);
    _manualNameController.clear();
    _manualPriceController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Custom item added: $name')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF1F5F9),
      child: Column(
        children: [
          // 1. TOP TABS STRIP (Touch Terminal | Barcode/Manual & Kitchen Course)
          Container(
            height: 38,
            color: const Color(0xFF1E293B), // Dark slate header matching Image 2
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                _tabButton(
                  title: 'Touch Terminal',
                  icon: Icons.touch_app_outlined,
                  isSelected: _activeTab == 0,
                  onTap: () => setState(() => _activeTab = 0),
                ),
                const SizedBox(width: 4),
                _tabButton(
                  title: 'Barcode / Manual',
                  icon: Icons.barcode_reader,
                  isSelected: _activeTab == 1,
                  onTap: () {
                    setState(() => _activeTab = 1);
                    Future.delayed(const Duration(milliseconds: 100), () {
                      _barcodeFocusNode.requestFocus();
                    });
                  },
                ),
                const Spacer(),

                // Kitchen Order radio selector matching Image 2
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Kitchen Order: ',
                      style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontWeight: FontWeight.w500),
                    ),
                    for (int i = 1; i <= 4; i++) ...[
                      InkWell(
                        onTap: () => setState(() => _selectedKitchenCourse = i),
                        child: Container(
                          width: 20,
                          height: 20,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: _selectedKitchenCourse == i ? const Color(0xFF38BDF8) : const Color(0xFF334155),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$i',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: _selectedKitchenCourse == i ? Colors.black : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // 2. MAIN BODY (Touch Terminal vs Barcode / Manual)
          Expanded(
            child: _activeTab == 0 ? _buildTouchTerminalView() : _buildBarcodeManualView(),
          ),
        ],
      ),
    );
  }

  Widget _tabButton({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isSelected ? const Color(0xFFF1F5F9) : const Color(0xFF334155),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: isSelected ? const Color(0xFF0F172A) : Colors.white70),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? const Color(0xFF0F172A) : Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- TOUCH TERMINAL VIEW (Category grid top + Product grid bottom) ---
  Widget _buildTouchTerminalView() {
    final categories = ref.watch(categoryListProvider);
    final selectedCatId = ref.watch(selectedCategoryProvider);
    final products = ref.watch(filteredProductCatalogProvider);
    final settings = ref.watch(settingsProvider);

    return Column(
      children: [
        // Category Buttons Grid (Top section matching Image 2)
        Container(
          height: 115,
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(
            color: Color(0xFFE2E8F0),
            border: Border(bottom: BorderSide(color: Color(0xFFCBD5E1), width: 1.2)),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              const crossAxisCount = 6;
              final totalItems = categories.length + 1;

              return GridView.builder(
                physics: const ClampingScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 3,
                  crossAxisSpacing: 3,
                  childAspectRatio: 2.2,
                ),
                itemCount: totalItems,
                itemBuilder: (context, index) {
                  final isFavorites = index == 0;
                  final cat = isFavorites ? null : categories[index - 1];
                  final isSelected = isFavorites ? selectedCatId == null : selectedCatId == cat?.id;

                  final label = isFavorites ? 'FAVORITES' : cat!.name;

                  return _categoryTouchTile(
                    label: label,
                    isFavorites: isFavorites,
                    isSelected: isSelected,
                    onTap: () {
                      ref.read(selectedCategoryProvider.notifier).state = isFavorites ? null : cat?.id;
                    },
                  );
                },
              );
            },
          ),
        ),

        // Product Buttons Grid (Bottom section matching Image 2 touch buttons)
        Expanded(
          child: Container(
            color: const Color(0xFFF8FAFC),
            padding: const EdgeInsets.all(4),
            child: products.isEmpty
                ? const Center(
                    child: Text(
                      'No products found in this category',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      return GridView.builder(
                        physics: const BouncingScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 6, // 6 columns touch layout matching Image 2
                          mainAxisSpacing: 4,
                          crossAxisSpacing: 4,
                          childAspectRatio: 1.35,
                        ),
                        itemCount: products.length,
                        itemBuilder: (context, index) {
                          final p = products[index];
                          return _productTouchTile(p, settings.currencySymbol);
                        },
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _categoryTouchTile({
    required String label,
    required bool isFavorites,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final bg = isSelected
        ? const Color(0xFF0284C7) // Sky blue highlight for active category
        : (isFavorites ? const Color(0xFFFDE047) : const Color(0xFFF8FAFC));

    final fg = isSelected
        ? Colors.white
        : (isFavorites ? const Color(0xFF713F12) : const Color(0xFF1E293B));

    final borderColor = isSelected
        ? const Color(0xFF0369A1)
        : (isFavorites ? const Color(0xFFEAB308) : const Color(0xFFCBD5E1));

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(3),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(3),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: borderColor, width: 1.0),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isFavorites) ...[
                const Icon(Icons.star, size: 13, color: Color(0xFF854D0E)),
                const SizedBox(width: 3),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _productTouchTile(DBProduct product, String currencySymbol) {
    final formattedPrice = CurrencyFormatter.format(product.price, symbol: currencySymbol);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(3),
      child: InkWell(
        onTap: () {
          ref.read(posControllerProvider.notifier).addProductToCart(product);
        },
        borderRadius: BorderRadius.circular(3),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: const Color(0xFFCBD5E1), width: 1.0),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Name (2-3 lines clean wrap)
              Expanded(
                child: Text(
                  product.name,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.normal,
                    color: Color(0xFF1E293B),
                    height: 1.15,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              // Bottom row with Price and touch indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    formattedPrice,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0284C7),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.add, size: 12, color: Colors.white),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- BARCODE & MANUAL ENTRY VIEW ---
  Widget _buildBarcodeManualView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Barcode Scanner Section
          const Text(
            'Barcode Scanner & Quick Search',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _barcodeController,
                  focusNode: _barcodeFocusNode,
                  decoration: const InputDecoration(
                    hintText: 'Scan or type SKU / Barcode / Name and press Enter...',
                    prefixIcon: Icon(Icons.qr_code_scanner),
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  onSubmitted: _onBarcodeSubmitted,
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.add_shopping_cart, size: 16),
                label: const Text('Add Item'),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16)),
                onPressed: () => _onBarcodeSubmitted(_barcodeController.text),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),

          // Manual / Custom Product Entry
          const Text(
            'Add Custom / Open Item to Ticket',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _manualNameController,
                  decoration: const InputDecoration(
                    labelText: 'Item Description / Name *',
                    hintText: 'e.g. Custom service or open item',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _manualPriceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Price (€) *',
                    hintText: '0.00',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.check, size: 16),
                label: const Text('Add to Ticket'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0284C7),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
                onPressed: _addManualProduct,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
