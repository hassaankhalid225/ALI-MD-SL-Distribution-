class DBInvoiceItem {
  String productName;
  double unitPrice;
  int quantity;
  double discount;
  double totalPrice;

  DBInvoiceItem({
    required this.productName,
    required this.unitPrice,
    required this.quantity,
    this.discount = 0.0,
    required this.totalPrice,
  });

  double get lineTotal => (unitPrice * quantity) - discount;

  Map<String, dynamic> toJson() => {
        'productName': productName,
        'unitPrice': unitPrice,
        'quantity': quantity,
        'discount': discount,
        'totalPrice': totalPrice,
      };

  factory DBInvoiceItem.fromJson(Map<String, dynamic> json) => DBInvoiceItem(
        productName: json['productName'] as String,
        unitPrice: (json['unitPrice'] as num).toDouble(),
        quantity: json['quantity'] as int,
        discount: (json['discount'] as num?)?.toDouble() ?? 0.0,
        totalPrice: (json['totalPrice'] as num).toDouble(),
      );
}
