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

  Map<String, dynamic> toBackendJson() => {
        'product_name': productName,
        'unit_price': unitPrice,
        'quantity': quantity,
        'discount': discount,
        'total_price': totalPrice,
      };

  factory DBInvoiceItem.fromJson(Map<String, dynamic> json) => DBInvoiceItem(
        productName: (json['product_name'] ?? json['productName']) as String? ?? '',
        unitPrice: ((json['unit_price'] ?? json['unitPrice']) as num?)?.toDouble() ?? 0.0,
        quantity: ((json['quantity']) as num?)?.toInt() ?? 0,
        discount: ((json['discount']) as num?)?.toDouble() ?? 0.0,
        totalPrice: ((json['total_price'] ?? json['totalPrice']) as num?)?.toDouble() ?? 0.0,
      );
}
