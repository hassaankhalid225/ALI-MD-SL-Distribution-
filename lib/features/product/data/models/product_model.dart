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
      };

  factory DBProduct.fromJson(Map<String, dynamic> json) => DBProduct(
        id: json['id'] as int,
        name: json['name'] as String,
        price: (json['price'] as num).toDouble(),
        purchasePrice: (json['purchasePrice'] as num?)?.toDouble() ?? 0.0,
        sku: json['sku'] as String?,
        company: json['company'] as String?,
        category: json['category'] != null ? DBCategory.fromJson(json['category']) : null,
        quantity: json['quantity'] as int? ?? 0,
        previousQuantity: json['previousQuantity'] as int? ?? 0,
        newQuantity: json['newQuantity'] as int? ?? 0,
      );
}
