import '../../../product/data/models/product_model.dart';

class CartItem {
  final DBProduct product;
  final double overridePrice;
  final int quantity;

  const CartItem({
    required this.product,
    required this.overridePrice,
    required this.quantity,
  });

  double get subtotal => overridePrice * quantity;

  CartItem copyWith({
    DBProduct? product,
    double? overridePrice,
    int? quantity,
  }) {
    return CartItem(
      product: product ?? this.product,
      overridePrice: overridePrice ?? this.overridePrice,
      quantity: quantity ?? this.quantity,
    );
  }
}
