import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/utils/invoice_number_generator.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../billing/data/models/invoice_item_model.dart';
import '../../../billing/data/models/invoice_model.dart';
import '../../../client/data/models/client_model.dart';
import '../../../product/data/models/product_model.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../data/models/cart_item.dart';
import '../../data/models/pos_checkout_state.dart';

class PosController extends StateNotifier<PosCheckoutState> {
  final Ref ref;

  PosController(this.ref) : super(const PosCheckoutState()) {
    _syncTaxRateFromSettings();
  }

  void _syncTaxRateFromSettings() {
    final settings = ref.read(settingsProvider);
    state = state.copyWith(taxRate: settings.taxRatePercent / 100.0);
  }

  void updateTaxRate(double newTaxRatePercent) {
    state = state.copyWith(taxRate: newTaxRatePercent / 100.0);
  }

  void addProductToCart(DBProduct product) {
    final existingIndex = state.cartItems.indexWhere((item) => item.product.id == product.id);

    if (existingIndex != -1) {
      final existingItem = state.cartItems[existingIndex];
      final updatedItem = existingItem.copyWith(quantity: existingItem.quantity + 1);
      final newItems = List<CartItem>.from(state.cartItems);
      newItems[existingIndex] = updatedItem;
      state = state.copyWith(cartItems: newItems);
    } else {
      final newItem = CartItem(
        product: product,
        overridePrice: product.price,
        quantity: 1,
      );
      state = state.copyWith(cartItems: [...state.cartItems, newItem]);
    }
  }

  void updateProductPrice(int productId, double newPrice) {
    if (newPrice < 0) return;
    final newItems = state.cartItems.map((item) {
      if (item.product.id == productId) {
        return item.copyWith(overridePrice: newPrice);
      }
      return item;
    }).toList();
    state = state.copyWith(cartItems: newItems);
  }

  void updateProductQuantity(int productId, int newQty) {
    if (newQty <= 0) {
      removeProduct(productId);
      return;
    }
    final newItems = state.cartItems.map((item) {
      if (item.product.id == productId) {
        return item.copyWith(quantity: newQty);
      }
      return item;
    }).toList();
    state = state.copyWith(cartItems: newItems);
  }

  void removeProduct(int productId) {
    final newItems = state.cartItems.where((item) => item.product.id != productId).toList();
    state = state.copyWith(cartItems: newItems);
  }

  void selectClient(DBClient client) {
    state = state.copyWith(selectedClient: () => client);
  }

  void removeSelectedClient() {
    state = state.copyWith(selectedClient: () => null);
  }

  void setDiscount(double amount) {
    // Clamp so discount never exceeds Gross Subtotal
    final clamped = amount.clamp(0.0, state.grossSubtotal);
    state = state.copyWith(discount: clamped);
  }

  void clearCart() {
    final defaultClient = ref.read(dbServiceProvider).getClients().firstOrNull;
    state = state.copyWith(
      cartItems: [],
      selectedClient: () => defaultClient,
      discount: 0.0,
    );
  }

  Future<DBInvoice?> commitCheckout(BuildContext context, {String? templateStyle}) async {
    if (state.cartItems.isEmpty) return null;

    try {
      final db = ref.read(dbServiceProvider);
      final settings = ref.read(settingsProvider);
      final now = DateTime.now();
      final seq = db.getNextDailySequence(now);
      final invNumber = InvoiceNumberGenerator.generate(dailySequence: seq, date: now);

      final clientToUse = state.selectedClient ?? db.getClients().firstOrNull;

      // Create snapshot line items
      final invoiceItems = state.cartItems.map((cartItem) {
        return DBInvoiceItem(
          productName: cartItem.product.name,
          unitPrice: cartItem.overridePrice,
          quantity: cartItem.quantity,
          totalPrice: cartItem.subtotal,
        );
      }).toList();

      final invoice = DBInvoice(
        id: 0,
        invoiceNumber: invNumber,
        issueDate: now,
        subtotal: state.grossSubtotal,
        discount: state.discount,
        tax: state.taxAmount,
        totalAmount: state.netTotalPayable,
        templateStyle: templateStyle ?? settings.defaultTemplate,
        client: clientToUse,
        items: invoiceItems,
      );

      // Commit to DB
      final savedInvoice = await db.createInvoice(invoice);

      // Reset checkout cart
      clearCart();

      // Trigger Print Preview
      if (context.mounted) {
        await PrinterHelper.showPrintPreview(
          context,
          invoice: savedInvoice,
          settings: settings,
          preferredTemplate: templateStyle,
        );
      }

      return savedInvoice;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to complete checkout: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return null;
    }
  }
}

final posControllerProvider = StateNotifierProvider<PosController, PosCheckoutState>((ref) {
  return PosController(ref);
});
