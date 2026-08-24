import '../../../client/data/models/client_model.dart';
import 'cart_item.dart';

class PosCheckoutState {
  final List<CartItem> cartItems;
  final DBClient? selectedClient;
  final double discount;
  final double taxRate; // e.g. 0.05 for 5%

  const PosCheckoutState({
    this.cartItems = const [],
    this.selectedClient,
    this.discount = 0.0,
    this.taxRate = 0.05,
  });

  // Pure calculation getters per PRD Section 11.B
  double get grossSubtotal => cartItems.fold(0.0, (sum, item) => sum + item.subtotal);

  double get taxAmount => grossSubtotal * taxRate;

  double get netTotalPayable {
    final net = grossSubtotal + taxAmount - discount;
    return net < 0.0 ? 0.0 : net;
  }

  PosCheckoutState copyWith({
    List<CartItem>? cartItems,
    DBClient? Function()? selectedClient,
    double? discount,
    double? taxRate,
  }) {
    return PosCheckoutState(
      cartItems: cartItems ?? this.cartItems,
      selectedClient: selectedClient != null ? selectedClient() : this.selectedClient,
      discount: discount ?? this.discount,
      taxRate: taxRate ?? this.taxRate,
    );
  }
}
