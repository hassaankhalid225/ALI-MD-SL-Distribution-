class SeedService {
  SeedService._();

  /// Intentionally left empty - database starts clean without sample data.
  /// All products, categories, clients, and sales are added by the client.
  static Future<void> seedIfEmpty(dynamic db) async {
    // No-op
  }
}
