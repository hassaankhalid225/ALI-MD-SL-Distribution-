import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../data/models/client_model.dart';

class ClientNotifier extends StateNotifier<List<DBClient>> {
  final Ref ref;

  ClientNotifier(this.ref) : super([]) {
    loadClients();
  }

  void loadClients() {
    final db = ref.read(dbServiceProvider);
    state = db.getClients();
  }

  List<DBClient> search(String query) {
    final db = ref.read(dbServiceProvider);
    return db.searchClients(query);
  }

  Future<DBClient> registerClient({
    required String name,
    required String phoneNumber,
    required String streetName,
    required String streetNumber,
    required String postalCode,
    required String city,
    required String province,
    String? email,
    String? cnic,
    String? shopName,
    double balance = 0.0,
    String? notes,
  }) async {
    final db = ref.read(dbServiceProvider);
    final client = await db.registerClient(
      name: name,
      phoneNumber: phoneNumber,
      streetName: streetName,
      streetNumber: streetNumber,
      postalCode: postalCode,
      city: city,
      province: province,
      email: email,
      cnic: cnic,
      shopName: shopName,
      balance: balance,
      notes: notes,
    );
    loadClients();
    return client;
  }

  Future<DBClient> updateClient(DBClient client) async {
    final db = ref.read(dbServiceProvider);
    final updated = await db.updateClient(client);
    loadClients();
    return updated;
  }

  Future<void> deleteClient(int id) async {
    final db = ref.read(dbServiceProvider);
    await db.deleteClient(id);
    loadClients();
  }
}

final clientListProvider = StateNotifierProvider<ClientNotifier, List<DBClient>>((ref) {
  return ClientNotifier(ref);
});

final clientSearchQueryProvider = StateProvider<String>((ref) => '');

final clientSearchResultsProvider = Provider<List<DBClient>>((ref) {
  final query = ref.watch(clientSearchQueryProvider);
  final db = ref.read(dbServiceProvider);
  return db.searchClients(query);
});
