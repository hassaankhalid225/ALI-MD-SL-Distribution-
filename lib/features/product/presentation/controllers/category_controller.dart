import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../data/models/category_model.dart';

class CategoryNotifier extends StateNotifier<List<DBCategory>> {
  final Ref ref;

  CategoryNotifier(this.ref) : super([]) {
    loadCategories();
  }

  void loadCategories() {
    final db = ref.read(dbServiceProvider);
    state = db.getCategories();
  }

  Future<void> addCategory(String name, {String? description}) async {
    final db = ref.read(dbServiceProvider);
    await db.addCategory(name, description: description);
    loadCategories();
  }

  Future<void> updateCategory(int id, String name, {String? description}) async {
    final db = ref.read(dbServiceProvider);
    await db.updateCategory(id, name, description: description);
    loadCategories();
  }

  Future<void> deleteCategory(int id) async {
    final db = ref.read(dbServiceProvider);
    await db.deleteCategory(id);
    loadCategories();
  }
}

final categoryListProvider = StateNotifierProvider<CategoryNotifier, List<DBCategory>>((ref) {
  return CategoryNotifier(ref);
});

final selectedCategoryProvider = StateProvider<int?>((ref) => null);
