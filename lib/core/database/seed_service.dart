import 'isar_service.dart';

class SeedService {
  SeedService._();

  static Future<void> seedIfEmpty(LocalDatabaseService db) async {
    if (db.getCategories().isEmpty) {
      final envases = await db.addCategory('Envases pp redondo', description: 'Envases redondos con tapa');
      final rollos = await db.addCategory('Rollo', description: 'Rollos de papel termico y aluminio');
      final aluminio = await db.addCategory('Envases de aluminio', description: 'Contenedores de aluminio');
      final servilletas = await db.addCategory('Servilleta', description: 'Servilletas y tenedores');
      final alimentos = await db.addCategory('Alimentos', description: 'Aceites, salsas y especias');
      final bebidas = await db.addCategory('Bebidas', description: 'Refrescos y bebidas');
      final granos = await db.addCategory('Granos', description: 'Arroz, harina y legumbres');

      await db.addProduct(name: '300ud Envases pp redondo 1000cc + tapa', price: 55.00, purchasePrice: 35.00, sku: 'ENV-001', category: envases, quantity: 100);
      await db.addProduct(name: '125ud envase de pollo 1400+tapa', price: 16.50, purchasePrice: 10.00, sku: 'ENV-002', category: envases, quantity: 80);

      await db.addProduct(name: 'Rollo papel termico 50ud 57x50', price: 4.50, purchasePrice: 2.50, sku: 'ROL-001', category: rollos, quantity: 150);
      await db.addProduct(name: '4ud rollo papel termico 80x80', price: 11.00, purchasePrice: 6.50, sku: 'ROL-002', category: rollos, quantity: 120);

      await db.addProduct(name: '500ud hb7 caja', price: 28.00, purchasePrice: 18.00, sku: 'ALU-001', category: aluminio, quantity: 60);

      await db.addProduct(name: '100ud Tenedores', price: 26.00, purchasePrice: 15.00, sku: 'SER-001', category: servilletas, quantity: 90);
      await db.addProduct(name: 'Servilleta 30x30 AMO', price: 22.00, purchasePrice: 12.00, sku: 'SER-002', category: servilletas, quantity: 70);

      await db.addProduct(name: 'Mayonesa Amd 10L', price: 14.00, purchasePrice: 8.50, sku: 'ALI-001', category: alimentos, company: 'AMD', quantity: 50);
      await db.addProduct(name: 'Ketchup Mad 5L', price: 14.00, purchasePrice: 8.50, sku: 'ALI-002', category: alimentos, company: 'MAD', quantity: 50);
      await db.addProduct(name: 'Aceite amd freir 25L', price: 38.00, purchasePrice: 24.00, sku: 'ALI-003', category: alimentos, company: 'AMD', quantity: 40);
      await db.addProduct(name: '10L picante', price: 31.00, purchasePrice: 19.00, sku: 'ALI-004', category: alimentos, quantity: 30);
      await db.addProduct(name: 'Duram tortillas 30cc', price: 16.50, purchasePrice: 10.00, sku: 'ALI-005', category: alimentos, quantity: 45);
      await db.addProduct(name: 'Ajo granulado', price: 6.50, purchasePrice: 3.50, sku: 'ALI-006', category: alimentos, quantity: 40);

      await db.addProduct(name: 'Coca-Cola 1.5L', price: 2.75, purchasePrice: 1.50, sku: 'BEB-001', category: bebidas, company: 'Coca-Cola', quantity: 80);
      await db.addProduct(name: 'Agua Mineral 500ml', price: 0.40, purchasePrice: 0.20, sku: 'BEB-002', category: bebidas, quantity: 120);

      await db.addProduct(name: 'Arroz Basmati 5kg', price: 9.50, purchasePrice: 6.00, sku: 'GRA-001', category: granos, company: 'Tilda', quantity: 40);
      await db.addProduct(name: 'Azucar 1kg', price: 1.10, purchasePrice: 0.60, sku: 'GRA-002', category: granos, quantity: 60);
    }

    if (db.getClients().isEmpty) {
      await db.registerClient(
        name: 'd\u00f6ner_kebab',
        phoneNumber: '657390839',
        streetName: 'Antojitos de mi jesus',
        streetNumber: '64',
        postalCode: '12600',
        city: 'La Vall d\'Uix\u00f3',
        province: 'Castell\u00f3',
        email: 'doner@kebab.local',
        shopName: 'D\u00f6ner Kebab',
      );

      await db.registerClient(
        name: 'Restaurante delio',
        phoneNumber: '632112233',
        streetName: 'Calle mayor',
        streetNumber: '12',
        postalCode: '28001',
        city: 'Madrid',
        province: 'Madrid',
        shopName: 'Restaurante Delio',
      );

      await db.registerClient(
        name: 'Hot & spicy kebab',
        phoneNumber: '654998877',
        streetName: 'Av. de la Paz',
        streetNumber: '8',
        postalCode: '45001',
        city: 'Toledo',
        province: 'Toledo',
        shopName: 'Hot & Spicy',
      );

      await db.registerClient(
        name: 'Turkish kebab pozuelo',
        phoneNumber: '677112233',
        streetName: 'Calle Real',
        streetNumber: '45',
        postalCode: '28223',
        city: 'Pozuelo de Alarc\u00f3n',
        province: 'Madrid',
        shopName: 'Turkish Kebab',
      );

      await db.registerClient(
        name: 'Cliente General',
        phoneNumber: '0000000000',
        streetName: 'Sin Direccion',
        streetNumber: '0',
        postalCode: '28000',
        city: 'Madrid',
        province: 'Madrid',
        email: 'general@tienda.local',
        shopName: 'Tienda',
      );
    }
  }
}
