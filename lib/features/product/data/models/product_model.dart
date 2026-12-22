import 'category_model.dart';

class DBProduct {
  int id;
  String name;
  double price;
  double purchasePrice;
  String? sku;
  String? company;
  DBCategory? category;
  int quantity;
  int previousQuantity;
  int newQuantity;
  /// Place among the products of its category: lowest first, equal values in creation order
  int sortOrder;

  DBProduct({
    required this.id,
    required this.name,
    required this.price,
    this.purchasePrice = 0.0,
    this.sku,
    this.company,
    this.category,
    this.quantity = 0,
    this.previousQuantity = 0,
    this.newQuantity = 0,
    this.sortOrder = 0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'purchasePrice': purchasePrice,
        'sku': sku,
        'company': company,
        'category': category?.toJson(),
        'quantity': quantity,
        'previousQuantity': previousQuantity,
        'newQuantity': newQuantity,
        'sortOrder': sortOrder,
      };

  Map<String, dynamic> toBackendJson() => {
        'name': name,
        'price': price,
        'purchase_price': purchasePrice,
        'sku': sku,
        'company': company,
        'category_id': category?.id,
        'quantity': quantity,
      };

  factory DBProduct.fromJson(Map<String, dynamic> json) => DBProduct(
        id: json['id'] as int,
        name: json['name'] as String,
        price: (json['price'] as num).toDouble(),
        purchasePrice: ((json['purchase_price'] ?? json['purchasePrice']) as num?)?.toDouble() ?? 0.0,
        sku: json['sku'] as String?,
        company: json['company'] as String?,
        category: json['category'] != null ? DBCategory.fromJson(json['category'] as Map<String, dynamic>) : null,
        quantity: ((json['quantity']) as num?)?.toInt() ?? 0,
        previousQuantity: ((json['previous_quantity'] ?? json['previousQuantity']) as num?)?.toInt() ?? 0,
        newQuantity: ((json['new_quantity'] ?? json['newQuantity']) as num?)?.toInt() ?? 0,
        sortOrder: ((json['sort_order'] ?? json['sortOrder']) as num?)?.toInt() ?? 0,
      );
}
