import '../../../billing/data/models/invoice_model.dart';
import '../../../client/data/models/client_model.dart';
import 'cart_item.dart';

class PosCheckoutState {
  final List<CartItem> cartItems;
  final DBClient? selectedClient;
  final double discount;
  final double taxRate;
  final int? selectedCartItemId;
  final String tableNumber;
  final String orderNotes;
  final DBInvoice? editingPendingInvoice;

  const PosCheckoutState({
    this.cartItems = const [],
    this.selectedClient,
    this.discount = 0.0,
    this.taxRate = 0.05,
    this.selectedCartItemId,
    this.tableNumber = '---',
    this.orderNotes = '',
    this.editingPendingInvoice,
  });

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
    int? Function()? selectedCartItemId,
    String? tableNumber,
    String? orderNotes,
    DBInvoice? Function()? editingPendingInvoice,
  }) {
    return PosCheckoutState(
      cartItems: cartItems ?? this.cartItems,
      selectedClient: selectedClient != null ? selectedClient() : this.selectedClient,
      discount: discount ?? this.discount,
      taxRate: taxRate ?? this.taxRate,
      selectedCartItemId: selectedCartItemId != null ? selectedCartItemId() : this.selectedCartItemId,
      tableNumber: tableNumber ?? this.tableNumber,
      orderNotes: orderNotes ?? this.orderNotes,
      editingPendingInvoice: editingPendingInvoice != null ? editingPendingInvoice() : this.editingPendingInvoice,
    );
  }
}
