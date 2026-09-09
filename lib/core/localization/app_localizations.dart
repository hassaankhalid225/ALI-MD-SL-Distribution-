import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/settings/presentation/controllers/settings_controller.dart';

class AppLocalizations {
  final String languageCode;

  AppLocalizations(this.languageCode);

  static final Map<String, Map<String, String>> _localizedValues = {
    'es': {
      // Navigation & Titles
      'pos_dashboard': 'Panel POS',
      'products': 'Productos',
      'categories': 'Categorías',
      'customers': 'Clientes',
      'invoices': 'Pedidos',
      'settings': 'Ajustes',

      // POS Dashboard & Cart
      'cart_empty_title': 'El carrito está vacío',
      'cart_empty_msg': 'Toque un producto a la izquierda para agregarlo.',
      'search_products': 'Buscar productos...',
      'search_customers': 'Buscar cliente (nombre, teléfono, dirección)...',
      'register_customer': 'Registrar Cliente',
      'customer_history': 'Historial',
      'clear': 'Limpiar',
      'pendiente': 'Pendiente',
      'print': 'Imprimir',
      'subtotal': 'Subtotal',
      'tax': 'Impuesto',
      'discount': 'Descuento',
      'total': 'TOTAL',
      'apply_discount': 'Aplicar Descuento',

      // Customer Previous Invoices Dialog
      'client_history_title': 'Historial de Pedidos del Cliente',
      'search_invoice_ticket_hint': 'Buscar por número de albarán o ticket...',
      'load_to_cart': 'Cargar al Carrito',
      'view_print_invoice': 'Ver / Imprimir',
      'no_past_invoices': 'No hay pedidos anteriores registrados para este cliente.',
      'items_bought': 'Artículos comprados anteriormente:',

      // Invoice History Screen
      'invoice_history_title': 'Historial de Pedidos',
      'invoice_history_subtitle': 'Buscar, revisar, reimprimir y finalizar pedidos pendientes.',
      'all': 'Todos',
      'pending': 'Pendientes',
      'completed': 'Completados',
      'finalize_order': 'Finalizar Pedido',
      'reprint': 'Reimprimir',

      // Finalize Sheet
      'finalize_sheet_title': 'Finalizar Pedido',
      'finalize_sheet_subtitle': 'Ajuste cantidades o desmarque productos devueltos antes de finalizar.',
      'confirm_finalize': 'Confirmar y Finalizar',

      // Settings Screen
      'settings_title': 'Ajustes de la Aplicación',
      'business_info': 'Información del Negocio',
      'business_name': 'Nombre del Negocio',
      'shop_nif': 'NIF / CIF / ID Fiscal',
      'shop_phone': 'Teléfono',
      'shop_address': 'Dirección',
      'invoice_tax': 'Facturación e Impuestos',
      'tax_rate': 'Tasa de Impuesto (%)',
      'currency_symbol': 'Símbolo de Moneda',
      'language': 'Idioma de la Aplicación',
      'spanish': 'Español',
      'english': 'English',
      'save_settings': 'Guardar Ajustes',
      'settings_saved': '¡Ajustes guardados con éxito!',
    },
    'en': {
      // Navigation & Titles
      'pos_dashboard': 'POS Dashboard',
      'products': 'Products',
      'categories': 'Categories',
      'customers': 'Customers',
      'invoices': 'Orders',
      'settings': 'Settings',

      // POS Dashboard & Cart
      'cart_empty_title': 'Cart is empty',
      'cart_empty_msg': 'Tap a product on the left to add items.',
      'search_products': 'Search products...',
      'search_customers': 'Search customer (name, phone, address)...',
      'register_customer': 'Register Customer',
      'customer_history': 'History',
      'clear': 'Clear',
      'pendiente': 'Pending',
      'print': 'Print',
      'subtotal': 'Subtotal',
      'tax': 'Tax',
      'discount': 'Discount',
      'total': 'TOTAL',
      'apply_discount': 'Apply Discount',

      // Customer Previous Invoices Dialog
      'client_history_title': 'Customer Order History',
      'search_invoice_ticket_hint': 'Search by invoice or ticket number...',
      'load_to_cart': 'Load to Cart',
      'view_print_invoice': 'View / Print',
      'no_past_invoices': 'No previous orders found for this customer.',
      'items_bought': 'Previously purchased items:',

      // Invoice History Screen
      'invoice_history_title': 'Order History',
      'invoice_history_subtitle': 'Search, review, reprint and finalize pending orders.',
      'all': 'All',
      'pending': 'Pending',
      'completed': 'Completed',
      'finalize_order': 'Finalize Order',
      'reprint': 'Reprint',

      // Finalize Sheet
      'finalize_sheet_title': 'Finalize Order',
      'finalize_sheet_subtitle': 'Adjust quantities or uncheck returned items before finalizing.',
      'confirm_finalize': 'Confirm & Finalize',

      // Settings Screen
      'settings_title': 'Application Settings',
      'business_info': 'Business Information',
      'business_name': 'Business Name',
      'shop_nif': 'Tax ID / NIF / CIF',
      'shop_phone': 'Phone Number',
      'shop_address': 'Address',
      'invoice_tax': 'Invoice & Tax',
      'tax_rate': 'Tax Rate (%)',
      'currency_symbol': 'Currency Symbol',
      'language': 'Application Language',
      'spanish': 'Español',
      'english': 'English',
      'save_settings': 'Save Settings',
      'settings_saved': 'Settings saved successfully!',
    },
  };

  String translate(String key) {
    return _localizedValues[languageCode]?[key] ?? _localizedValues['en']?[key] ?? _localizedValues['es']?[key] ?? key;
  }
}

final appLocalizationsProvider = Provider<AppLocalizations>((ref) {
  final settings = ref.watch(settingsProvider);
  return AppLocalizations(settings.languageCode);
});
