import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../data/models/category_model.dart';
import '../../data/models/product_model.dart';
import 'category_controller.dart';

class ProductNotifier extends StateNotifier<List<DBProduct>> {
  final Ref ref;

  ProductNotifier(this.ref) : super([]) {
    loadProducts();
  }

  void loadProducts() {
    final db = ref.read(dbServiceProvider);
    state = db.getProducts();
  }

  Future<void> addProduct({
    required String name,
    required double price,
    double purchasePrice = 0.0,
    String? sku,
    String? company,
    DBCategory? category,
    int quantity = 0,
  }) async {
    final db = ref.read(dbServiceProvider);
    await db.addProduct(
      name: name,
      price: price,
      purchasePrice: purchasePrice,
      sku: sku,
      company: company,
      category: category,
      quantity: quantity,
    );
    loadProducts();
  }

  Future<void> updateProduct({
    required int id,
    required String name,
    required double price,
    double purchasePrice = 0.0,
    String? sku,
    String? company,
    DBCategory? category,
    int quantity = 0,
  }) async {
    final db = ref.read(dbServiceProvider);
    await db.updateProduct(
      id: id,
      name: name,
      price: price,
      purchasePrice: purchasePrice,
      sku: sku,
      company: company,
      category: category,
      quantity: quantity,
    );
    loadProducts();
  }

  Future<void> deleteProduct(int id) async {
    final db = ref.read(dbServiceProvider);
    await db.deleteProduct(id);
    loadProducts();
  }
}

final productCatalogProvider = StateNotifierProvider<ProductNotifier, List<DBProduct>>((ref) {
  return ProductNotifier(ref);
});

final productSearchQueryProvider = StateProvider<String>((ref) => '');

final filteredProductCatalogProvider = Provider<List<DBProduct>>((ref) {
  final products = ref.watch(productCatalogProvider);
  final selectedCatId = ref.watch(selectedCategoryProvider);
  final query = ref.watch(productSearchQueryProvider).trim().toLowerCase();

  var list = products;
  if (selectedCatId != null) {
    list = list.where((p) => p.category?.id == selectedCatId).toList();
  }
  if (query.isNotEmpty) {
    list = list.where((p) =>
      p.name.toLowerCase().contains(query) ||
      (p.sku?.toLowerCase().contains(query) ?? false) ||
      (p.company?.toLowerCase().contains(query) ?? false)
    ).toList();
  }
  return list;
});
