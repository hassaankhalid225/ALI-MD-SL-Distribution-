import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/utils/invoice_number_generator.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../billing/data/models/invoice_item_model.dart';
import '../../../billing/data/models/invoice_model.dart';
import '../../../client/data/models/client_model.dart';
import '../../../product/data/models/product_model.dart';
import '../../../product/presentation/controllers/product_controller.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../../billing/presentation/controllers/invoice_history_controller.dart';
import '../../../client/presentation/controllers/client_controller.dart';
import '../../data/models/cart_item.dart';
import '../../data/models/pos_checkout_state.dart';
import '../widgets/payment_collection_dialog.dart';
import '../widgets/select_customer_dialog.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/no_internet_dialog.dart';

class CartOperationResult {
  final bool success;
  final String message;
  final int quantity;
  final DBProduct? product;
  final String? error;

  const CartOperationResult({
    required this.success,
    required this.message,
    this.quantity = 0,
    this.product,
    this.error,
  });
}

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

  CartOperationResult addProductToCart(DBProduct product) {
    if (product.name.trim().isEmpty) {
      return CartOperationResult(
        success: false,
        message: 'No se puede agregar: El producto no tiene un nombre válido.',
        error: 'empty_name',
        product: product,
      );
    }
    if (product.price < 0) {
      return CartOperationResult(
        success: false,
        message: 'No se puede agregar: El producto tiene precio negativo (€${product.price.toStringAsFixed(2)}).',
        error: 'negative_price',
        product: product,
      );
    }

    final existingIndex = state.cartItems.indexWhere((item) => item.product.id == product.id);

    if (existingIndex != -1) {
      final existingItem = state.cartItems[existingIndex];
      final newQty = existingItem.quantity + 1;
      final updatedItem = existingItem.copyWith(quantity: newQty);
      final newItems = List<CartItem>.from(state.cartItems);
      newItems[existingIndex] = updatedItem;
      state = state.copyWith(cartItems: newItems);
      return CartOperationResult(
        success: true,
        message: '${product.name} actualizado (x$newQty en ticket)',
        quantity: newQty,
        product: product,
      );
    } else {
      final newItem = CartItem(
        product: product,
        overridePrice: product.price,
        quantity: 1,
      );
      state = state.copyWith(cartItems: [...state.cartItems, newItem]);
      return CartOperationResult(
        success: true,
        message: '${product.name} añadido al ticket',
        quantity: 1,
        product: product,
      );
    }
  }

  CartOperationResult updateProductPrice(int productId, double newPrice) {
    if (newPrice < 0) {
      return const CartOperationResult(
        success: false,
        message: 'El precio no puede ser negativo.',
        error: 'negative_price',
      );
    }
    final index = state.cartItems.indexWhere((item) => item.product.id == productId);
    if (index == -1) {
      return const CartOperationResult(
        success: false,
        message: 'El producto no está en el carrito.',
        error: 'not_found',
      );
    }
    final item = state.cartItems[index];
    final newItems = state.cartItems.map((it) {
      if (it.product.id == productId) {
        return it.copyWith(overridePrice: newPrice);
      }
      return it;
    }).toList();
    state = state.copyWith(cartItems: newItems);
    return CartOperationResult(
      success: true,
      message: 'Precio de ${item.product.name} modificado a €${newPrice.toStringAsFixed(2)}',
      product: item.product,
    );
  }

  CartOperationResult updateProductQuantity(int productId, int newQty) {
    if (newQty <= 0) {
      final removed = removeProduct(productId);
      return CartOperationResult(
        success: true,
        message: removed != null
            ? '${removed.product.name} eliminado del ticket'
            : 'Producto eliminado del ticket',
        quantity: 0,
      );
    }
    final index = state.cartItems.indexWhere((item) => item.product.id == productId);
    if (index == -1) {
      return const CartOperationResult(
        success: false,
        message: 'El producto no está en el carrito.',
        error: 'not_found',
      );
    }
    final item = state.cartItems[index];
    final newItems = state.cartItems.map((it) {
      if (it.product.id == productId) {
        return it.copyWith(quantity: newQty);
      }
      return it;
    }).toList();
    state = state.copyWith(cartItems: newItems);
    return CartOperationResult(
      success: true,
      message: 'Cantidad de ${item.product.name} cambiada a $newQty',
      quantity: newQty,
      product: item.product,
    );
  }

  void selectCartItem(int? productId) {
    state = state.copyWith(selectedCartItemId: () => productId);
  }

  void setTableNumber(String table) {
    state = state.copyWith(tableNumber: table);
  }

  void setOrderNotes(String notes) {
    state = state.copyWith(orderNotes: notes);
  }

  CartItem? removeProduct(int productId) {
    final targetIndex = state.cartItems.indexWhere((item) => item.product.id == productId);
    if (targetIndex == -1) return null;
    final removedItem = state.cartItems[targetIndex];
    final newItems = state.cartItems.where((item) => item.product.id != productId).toList();
    final newSelectedId = state.selectedCartItemId == productId
        ? (newItems.isNotEmpty ? newItems.last.product.id : null)
        : state.selectedCartItemId;
    state = state.copyWith(
      cartItems: newItems,
      selectedCartItemId: () => newSelectedId,
    );
    return removedItem;
  }

  void selectClient(DBClient client) {
    state = state.copyWith(selectedClient: () => client);
  }

  void removeSelectedClient() {
    state = state.copyWith(selectedClient: () => null);
  }

  void setDiscount(double amount) {
    final clamped = amount.clamp(0.0, state.grossSubtotal);
    state = state.copyWith(discount: clamped);
  }

  void clearCart() {
    state = state.copyWith(
      cartItems: [],
      selectedClient: () => null,
      discount: 0.0,
      selectedCartItemId: () => null,
      tableNumber: '---',
      orderNotes: '',
      editingPendingInvoice: () => null,
    );
  }

  /// Loads an existing pending invoice back into the POS Cart for editing (matching Image 2 state)
  void loadPendingInvoice(DBInvoice invoice, LocalDatabaseService db) {
    final dbProducts = db.getProducts();
    final newCartItems = <CartItem>[];
    int customIdCounter = -1;

    for (final item in invoice.items) {
      DBProduct? matched;
      try {
        matched = dbProducts.firstWhere(
          (p) => p.name.trim().toLowerCase() == item.productName.trim().toLowerCase(),
        );
      } catch (_) {
        matched = null;
      }

      final product = matched ?? DBProduct(
        id: customIdCounter--,
        name: item.productName,
        price: item.unitPrice,
      );

      newCartItems.add(
        CartItem(
          product: product,
          overridePrice: item.unitPrice,
          quantity: item.quantity,
        ),
      );
    }

    state = state.copyWith(
      cartItems: newCartItems,
      selectedClient: () => invoice.client,
      discount: invoice.discount,
      editingPendingInvoice: () => invoice,
    );
  }

  /// "Editar pedido" in the preview of a just saved order: the order stays in
  /// the POS, now as the pending order being edited, so a forgotten product or
  /// a wrong price can be fixed and the order saved again.
  void _reopenForEditing(DBInvoice saved, LocalDatabaseService db) {
    loadPendingInvoice(saved, db);
    ref.read(productCatalogProvider.notifier).loadProducts();
    ref.read(invoiceHistoryProvider.notifier).loadInvoices();
    ref.read(clientListProvider.notifier).loadClients();
  }

  void cancelEditingPendingInvoice() {
    clearCart();
  }

  Future<bool> deleteCurrentPendingInvoice(BuildContext context) async {
    final pendingInvoice = state.editingPendingInvoice;
    if (pendingInvoice == null) {
      clearCart();
      return true;
    }

    try {
      final db = ref.read(dbServiceProvider);
      await db.deleteInvoice(pendingInvoice.id);
      clearCart();
      ref.read(invoiceHistoryProvider.notifier).loadInvoices();
      ref.read(clientListProvider.notifier).loadClients();
      return true;
    } catch (e) {
      if (context.mounted) {
        AppFeedback.showError(context, 'Error al cancelar y eliminar el pedido: $e');
      }
      return false;
    }
  }

  Future<DBInvoice?> commitCheckout(
    BuildContext context, {
    String? templateStyle,
    bool markPending = false,
    PaymentCollectionResult? paymentDetails,
  }) async {
    if (state.cartItems.isEmpty) return null;

    // 100% ONLINE Mode Check: Block checkout if offline
    if (!await NoInternetDialog.ensureOnline(context, ref)) {
      return null;
    }
    if (!context.mounted) return null;

    // STRICT REQUIREMENT: Prompt cashier to select or register a customer if not already selected
    if (state.selectedClient == null && state.editingPendingInvoice?.client == null) {
      final selected = await SelectCustomerDialog.show(context);
      if (!selected || state.selectedClient == null) {
        if (context.mounted) {
          AppFeedback.showWarning(
            context,
            'Debe seleccionar un cliente para finalizar y emitir la factura.',
          );
        }
        return null;
      }
    }

    if (!context.mounted) return null;

    // If finalizing the sale, prompt the cashier to collect/enter payment received
    PaymentCollectionResult? payment = paymentDetails;
    if (!markPending && payment == null) {
      payment = await PaymentCollectionDialog.show(
        context,
        orderTotal: state.netTotalPayable,
        itemCount: state.cartItems.length,
        initialClient: state.selectedClient ?? state.editingPendingInvoice?.client,
      );
      if (payment == null) {
        // Cashier canceled checkout dialog
        return null;
      }
    }

    try {
      final db = ref.read(dbServiceProvider);
      final settings = ref.read(settingsProvider);
      final now = DateTime.now();
      final clientToUse = payment?.client ?? state.selectedClient ?? state.editingPendingInvoice?.client;
      final totalPayable = state.netTotalPayable;
      final paidAmount = payment?.paidAmount ?? (markPending ? 0.0 : totalPayable);
      final paymentMethod = payment?.paymentMethod ?? 'Cash';
      final balanceDue = (totalPayable - paidAmount).clamp(0.0, totalPayable);

      double previousBalance = 0.0;
      double newCustomerBalance = 0.0;

      if (clientToUse != null) {
        // Fetch up-to-date live balance from DB
        final allClients = db.getClients();
        final liveClient = allClients.firstWhere((c) => c.id == clientToUse.id, orElse: () => clientToUse);
        previousBalance = liveClient.balance;

        // Only computed for display on the invoice: the backend itself updates the
        // customer's balance when the invoice is saved as completed.
        if (!markPending) {
          if (paidAmount < totalPayable) {
            // Unpaid balance added to customer ledger
            newCustomerBalance = previousBalance + balanceDue;
          } else {
            // Paid in full or surplus reduces prior debt
            final surplus = paidAmount - totalPayable;
            newCustomerBalance = (previousBalance - surplus).clamp(0.0, double.infinity);
          }
        } else {
          newCustomerBalance = previousBalance + balanceDue;
        }
      }

      final invoiceItems = state.cartItems.map((cartItem) {
        return DBInvoiceItem(
          productName: cartItem.product.name,
          unitPrice: cartItem.overridePrice,
          quantity: cartItem.quantity,
          totalPrice: cartItem.subtotal,
        );
      }).toList();

      // Case A: We are EDITING an existing pending invoice!
      if (state.editingPendingInvoice != null) {
        final existing = state.editingPendingInvoice!;
        existing.items = invoiceItems;
        existing.subtotal = state.grossSubtotal;
        existing.discount = state.discount;
        existing.tax = state.taxAmount;
        existing.totalAmount = totalPayable;
        existing.client = clientToUse;
        existing.templateStyle = templateStyle ?? settings.defaultTemplate;
        existing.paidAmount = paidAmount;
        existing.balanceDue = balanceDue;
        existing.previousBalance = previousBalance;
        existing.totalOutstanding = newCustomerBalance;
        existing.paymentMethod = paymentMethod;

        if (!markPending) {
          existing.status = 'completed';
          if (existing.ticketNumber == null) {
            final ticketSeq = db.getNextTicketSequence();
            existing.ticketNumber = 'T-${ticketSeq.toString().padLeft(4, '0')}';
          }
        } else {
          existing.status = 'pending';
        }

        final updatedInvoice = await db.updateInvoice(existing);
        if (!markPending && clientToUse != null) {
          // Show the new balance right away (the server already saved it)
          clientToUse.balance = newCustomerBalance;
        }

        if (context.mounted) {
          final editAgain = await PrinterHelper.showPrintPreview(
            context,
            invoice: updatedInvoice,
            settings: settings,
            preferredTemplate: templateStyle,
            allowEdit: markPending,
          );
          if (editAgain) {
            _reopenForEditing(updatedInvoice, db);
            return updatedInvoice;
          }

          if (context.mounted) {
            if (!markPending) {
              AppFeedback.showSuccess(
                context,
                '✓ Venta finalizada: ${updatedInvoice.invoiceNumber} (${updatedInvoice.ticketNumber})',
              );
            } else {
              AppFeedback.showSuccess(
                context,
                '✓ Pedido en espera actualizado: ${updatedInvoice.invoiceNumber}',
              );
            }
          }
        }

        clearCart();
        ref.read(productCatalogProvider.notifier).loadProducts();
        ref.read(invoiceHistoryProvider.notifier).loadInvoices();
        ref.read(clientListProvider.notifier).loadClients();

        return updatedInvoice;
      }

      // Case B: Brand new invoice creation
      final currentSection = settings.getEffectiveSection(date: now);
      final seq = db.getNextSectionSequence(currentSection);
      final invNumber = InvoiceNumberGenerator.generate(section: currentSection, sequence: seq);

      String? ticketNum;
      if (!markPending) {
        final ticketSeq = db.getNextTicketSequence();
        ticketNum = 'T-${ticketSeq.toString().padLeft(4, '0')}';
      }

      final invoice = DBInvoice(
        id: 0,
        section: currentSection,
        sectionSequence: seq,
        invoiceNumber: invNumber,
        ticketNumber: ticketNum,
        issueDate: now,
        subtotal: state.grossSubtotal,
        discount: state.discount,
        tax: state.taxAmount,
        totalAmount: totalPayable,
        templateStyle: templateStyle ?? settings.defaultTemplate,
        status: markPending ? 'pending' : 'completed',
        client: clientToUse,
        items: invoiceItems,
        paidAmount: paidAmount,
        balanceDue: balanceDue,
        previousBalance: previousBalance,
        totalOutstanding: newCustomerBalance,
        paymentMethod: paymentMethod,
      );

      final savedInvoice = await db.createInvoice(invoice);
      if (!markPending && clientToUse != null) {
        // Show the new balance right away (the server already saved it)
        clientToUse.balance = newCustomerBalance;
      }

      if (context.mounted) {
        final editAgain = await PrinterHelper.showPrintPreview(
          context,
          invoice: savedInvoice,
          settings: settings,
          preferredTemplate: templateStyle,
          allowEdit: markPending,
        );
        if (editAgain) {
          _reopenForEditing(savedInvoice, db);
          return savedInvoice;
        }

        if (context.mounted) {
          if (markPending) {
            AppFeedback.showSuccess(
              context,
              '✓ Pedido guardado en espera: ${savedInvoice.invoiceNumber}',
            );
          } else {
            AppFeedback.showSuccess(
              context,
              '✓ Venta finalizada con éxito: ${savedInvoice.invoiceNumber} (${savedInvoice.ticketNumber ?? ""})',
            );
          }
        }
      }

      clearCart();
      ref.read(productCatalogProvider.notifier).loadProducts();
      ref.read(invoiceHistoryProvider.notifier).loadInvoices();
      ref.read(clientListProvider.notifier).loadClients();

      return savedInvoice;
    } catch (e) {
      if (context.mounted) {
        if (e.toString().contains('conexión') || e.toString().contains('SocketException') || e.toString().contains('Failed host lookup')) {
          NoInternetDialog.show(context);
        } else {
          AppFeedback.showError(context, 'Error al completar la venta: $e');
        }
      }
      return null;
    }
  }

  Future<void> finalizePendingOrder(BuildContext? context, DBInvoice pendingInvoice, {List<DBInvoiceItem>? revisedItems}) async {
    if (context != null && !await NoInternetDialog.ensureOnline(context, ref)) {
      return;
    }
    if (context != null && !context.mounted) return;
    try {
      final db = ref.read(dbServiceProvider);
      final settings = ref.read(settingsProvider);

      final itemsToUse = revisedItems ?? pendingInvoice.items;
      final newSubtotal = itemsToUse.fold(0.0, (sum, item) => sum + item.totalPrice);
      final newTax = newSubtotal * (pendingInvoice.tax / (pendingInvoice.subtotal > 0 ? pendingInvoice.subtotal : 1));
      final newTotal = newSubtotal + newTax - pendingInvoice.discount;
      final effectiveTotal = newTotal > 0 ? newTotal : 0.0;

      PaymentCollectionResult? payment;
      if (context != null) {
        payment = await PaymentCollectionDialog.show(
          context,
          orderTotal: effectiveTotal,
          itemCount: itemsToUse.length,
          initialClient: pendingInvoice.client,
        );
        if (payment == null) return; // Cashier canceled
      }

      final paidAmount = payment?.paidAmount ?? effectiveTotal;
      final paymentMethod = payment?.paymentMethod ?? 'Cash';
      final clientToUse = payment?.client ?? pendingInvoice.client;
      final balanceDue = (effectiveTotal - paidAmount).clamp(0.0, effectiveTotal);

      double previousBalance = 0.0;
      double newCustomerBalance = 0.0;

      if (clientToUse != null) {
        final allClients = db.getClients();
        final liveClient = allClients.firstWhere((c) => c.id == clientToUse.id, orElse: () => clientToUse);
        previousBalance = liveClient.balance;

        // For display on the invoice only: the backend updates the customer's balance
        // when this pending invoice is saved as completed.
        if (paidAmount < effectiveTotal) {
          newCustomerBalance = previousBalance + balanceDue;
        } else {
          final surplus = paidAmount - effectiveTotal;
          newCustomerBalance = (previousBalance - surplus).clamp(0.0, double.infinity);
        }
      }

      final ticketSeq = db.getNextTicketSequence();
      final ticketNum = 'T-${ticketSeq.toString().padLeft(4, '0')}';

      pendingInvoice.items = itemsToUse;
      pendingInvoice.subtotal = newSubtotal;
      pendingInvoice.tax = newTax;
      pendingInvoice.totalAmount = effectiveTotal;
      pendingInvoice.status = 'completed';
      pendingInvoice.ticketNumber = ticketNum;
      pendingInvoice.client = clientToUse;
      pendingInvoice.paidAmount = paidAmount;
      pendingInvoice.balanceDue = balanceDue;
      pendingInvoice.previousBalance = previousBalance;
      pendingInvoice.totalOutstanding = newCustomerBalance;
      pendingInvoice.paymentMethod = paymentMethod;

      // As saved by the server (which makes sure no ticket number is used twice)
      final savedInvoice = await db.updateInvoice(pendingInvoice);
      if (clientToUse != null) {
        // Show the new balance right away (the server already saved it)
        clientToUse.balance = newCustomerBalance;
      }
      ref.read(productCatalogProvider.notifier).loadProducts();

      if (context != null && context.mounted) {
        await PrinterHelper.showPrintPreview(
          context,
          invoice: savedInvoice,
          settings: settings,
        );
      }
    } catch (e) {
      if (context != null && context.mounted) {
        AppFeedback.showError(context, 'Error al finalizar pedido: $e');
      }
    }
  }
}

final posControllerProvider = StateNotifierProvider<PosController, PosCheckoutState>((ref) {
  return PosController(ref);
});
