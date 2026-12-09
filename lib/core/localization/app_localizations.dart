import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/settings/presentation/controllers/settings_controller.dart';

class AppLocalizations {
  final String languageCode;

  AppLocalizations(this.languageCode);

  static final Map<String, Map<String, String>> _localizedValues = {
    'es': {
      // Navigation & Shell
      'pos_dashboard': 'Panel POS',
      'products': 'Productos',
      'categories': 'Categorías',
      'customers': 'Clientes',
      'payments': 'Cobros',
      'invoices': 'Pedidos',
      'tickets': 'Tickets',
      'settings': 'Ajustes',
      'refresh': 'Actualizar',
      'refresh_success': 'Página y datos actualizados correctamente',

      // POS Header Strip / Bar
      'sale': 'Venta:',
      'ticket': 'Ticket:',
      'cashier': 'Cajero:',
      'warehouse': 'Almacén:',
      'rate': 'Tarifa:',
      'pos': 'TPV:',
      'table': 'Mesa:',
      'customer': 'Cliente:',
      'change_rate': 'Cambiar Tarifa',
      'table_map': 'Mesas',
      'pending_sales': 'Ventas Pendientes',
      'change_cashier': 'Cambiar Cajero',
      'printer_ready': 'Impresora Lista',
      'open_drawer': 'Abrir Cajón',
      'exit': 'SALIR',
      'general_customer': '1 - Cliente General',

      // POS Dashboard & Category Bar
      'all': 'Todos',
      'search_products': 'Buscar productos...',
      'hold_sale': 'Guardar Pedido',
      'finalize_sale': 'Cobrar / Finalizar',
      'finalize_with_invoice': 'Cobrar e Imprimir',
      'cancel_sale': 'Cancelar Venta',

      // Cart Panel & Table
      'cart_empty_title': 'El carrito está vacío',
      'cart_empty_msg': 'Toque un producto a la derecha para agregarlo.',
      'item_number': '#',
      'product': 'Producto',
      'price': 'Precio',
      'qty': 'Cant',
      'disc': 'Dto%',
      'total': 'Total',
      'options': 'Opt',
      'observations': 'Obs',
      'quantity_label': 'Cantidad:',
      'price_label': 'Precio:',
      'scanner_active': 'Escáner [F6]',
      'assign_customer': 'Asignar Cliente',
      'assign_table': 'Asignar Mesa',
      'add_notes': 'Añadir Notas',
      'send_to_kitchen': 'Enviar a Cocina',
      'apply_coupon': 'Cupón / Descuento',
      'print_draft': 'Imprimir Borrador',
      'quick_keypad': 'Teclado Rápido',
      'apply': 'Aplicar',

      // Order Summary Card
      'subtotal': 'Subtotal',
      'tax': 'Impuesto',
      'discount': 'Descuento',
      'total_capital': 'TOTAL',
      'apply_discount': 'Aplicar Descuento',
      'cancel_sale_confirm_title': '¿Cancelar la venta actual?',
      'cancel_sale_confirm_msg': 'Todos los productos seleccionados se eliminarán del ticket.',
      'hold_sale_confirm_title': 'Guardar venta pendiente',
      'hold_sale_confirm_msg': 'El pedido se guardará como pendiente y la pantalla quedará lista para una nueva venta.',
      'yes': 'SÍ',
      'no': 'NO',

      // Customer Dialog & Management
      'select_or_register_customer': 'Seleccionar o Registrar Cliente',
      'new_customer': 'Nuevo Cliente',
      'register_customer': 'Registrar Cliente',
      'customer_history': 'Historial',
      'search_customers': 'Buscar cliente (nombre, teléfono, dirección)...',
      'client_history_title': 'Historial de Pedidos del Cliente',
      'search_invoice_ticket_hint': 'Buscar por número de pedido, ticket o artículo...',
      'load_to_cart': 'Cargar al Carrito',
      'view_print_invoice': 'Ver / Imprimir',
      'no_past_invoices': 'No hay pedidos anteriores registrados para este cliente.',
      'items_bought': 'Artículos comprados anteriormente:',
      'city': 'Ciudad',
      'postal_code': 'Código Postal',
      'address': 'Dirección',
      'phone': 'Teléfono',
      'tax_id_nie': 'NIF / CIF / NIE',
      'total_debt': 'Saldo Pendiente:',
      'payment_history': 'Cobros',

      // Invoice History Screen
      'invoice_history_title': 'Historial de Pedidos',
      'invoice_history_subtitle': 'Buscar, revisar, reimprimir y finalizar pedidos pendientes.',
      'pending': 'Pendientes',
      'completed': 'Completados',
      'finalize_order': 'Finalizar Pedido',
      'reprint': 'Reimprimir',
      'all_sections': 'Todas las Series',
      'section': 'Serie',
      'status': 'Estado',
      'date': 'Fecha',
      'paid': 'Pagado',
      'pending_balance': 'Pendiente',

      // Finalize Sheet
      'finalize_sheet_title': 'Finalizar Pedido',
      'finalize_sheet_subtitle': 'Ajuste cantidades o desmarque productos devueltos antes de finalizar.',
      'confirm_finalize': 'Confirmar y Finalizar',

      // Settings Screen
      'settings_title': 'Ajustes de la Aplicación',
      'settings_subtitle': 'Configuración del comercio, impuestos, plantilla de impresión, idioma y tema.',
      'business_info': 'Información del Negocio',
      'business_name': 'Nombre del Negocio *',
      'subtitle_tagline': 'Subtítulo / Lema',
      'shop_nif': 'NIF / CIF / ID Fiscal',
      'shop_phone': 'Teléfono de Contacto',
      'shop_address': 'Dirección Comercial',
      'invoice_tax': 'Impuestos y Moneda',
      'tax_rate': 'Tasa de Impuesto (%)',
      'currency_symbol': 'Símbolo de Moneda',
      'language': 'Idioma de la Aplicación',
      'spanish': 'Español',
      'english': 'English',
      'default_template': 'Plantilla de Impresión Predeterminada',
      'classic_a4': 'A4 Clásico',
      'thermal': 'Ticket Térmico (80mm)',
      'header_font_size': 'Tamaño de Letra Cabecera / Cliente',
      'product_font_size': 'Tamaño de Letra Tabla Productos',
      'show_logo': 'Mostrar Logotipo en Facturas',
      'show_logo_desc': 'Muestra el logotipo de la empresa en la cabecera de las facturas impresas y compartidas por defecto.',
      'show_disclaimer': 'Mostrar Pie de Página / Garantía',
      'show_disclaimer_desc': 'Imprime caja de garantía, aviso de revisión y firmas al pie del documento.',
      'preview_edit_every_time': 'Editar Vista Previa en Cada Impresión',
      'preview_edit_desc': 'Abre diálogo de vista previa para ajustar tamaño y disclaimer antes de imprimir.',
      'billing_section': 'Serie de Facturación / Pedidos (A - Z)',
      'appearance_theme': 'Tema Visual',
      'theme_system': 'Sistema',
      'theme_light': 'Claro',
      'theme_dark': 'Oscuro',
      'save_settings': 'Guardar Ajustes',
      'settings_saved': '¡Ajustes guardados con éxito!',

      // Common
      'clear': 'Limpiar',
      'search': 'Buscar',
      'save': 'Guardar',
      'cancel': 'Cancelar',
      'delete': 'Eliminar',
      'edit': 'Editar',
      'add': 'Añadir',
      'back': 'Volver',
      'close': 'Cerrar',
    },
    'en': {
      // Navigation & Shell
      'pos_dashboard': 'POS Dashboard',
      'products': 'Products',
      'categories': 'Categories',
      'customers': 'Customers',
      'payments': 'Payments',
      'invoices': 'Orders',
      'tickets': 'Tickets',
      'settings': 'Settings',
      'refresh': 'Refresh',
      'refresh_success': 'Page and server data refreshed successfully',

      // POS Header Strip / Bar
      'sale': 'Sale:',
      'ticket': 'Ticket:',
      'cashier': 'Cashier:',
      'warehouse': 'Warehouse:',
      'rate': 'Rate:',
      'pos': 'POS:',
      'table': 'Table:',
      'customer': 'Customer:',
      'change_rate': 'Change Rate',
      'table_map': 'Table Map',
      'pending_sales': 'Pending Sales',
      'change_cashier': 'Change Cashier',
      'printer_ready': 'Printer Ready',
      'open_drawer': 'Open Drawer',
      'exit': 'EXIT',
      'general_customer': '1 - General Customer',

      // POS Dashboard & Category Bar
      'all': 'All',
      'search_products': 'Search products...',
      'hold_sale': 'Hold Sale',
      'finalize_sale': 'Finalize Sale',
      'finalize_with_invoice': 'Finalize w/ Invoice',
      'cancel_sale': 'Cancel Sale',

      // Cart Panel & Table
      'cart_empty_title': 'Cart is empty',
      'cart_empty_msg': 'Tap a product on the right to add items.',
      'item_number': '#',
      'product': 'Product',
      'price': 'Price',
      'qty': 'Qty',
      'disc': 'Disc%',
      'total': 'Total',
      'options': 'Opt',
      'observations': 'Obs',
      'quantity_label': 'Quantity:',
      'price_label': 'Price:',
      'scanner_active': 'Scanner [F6]',
      'assign_customer': 'Assign Customer',
      'assign_table': 'Assign Table',
      'add_notes': 'Add Notes',
      'send_to_kitchen': 'Send to Kitchen',
      'apply_coupon': 'Apply Coupon',
      'print_draft': 'Print Draft',
      'quick_keypad': 'Quick Keypad',
      'apply': 'Apply',

      // Order Summary Card
      'subtotal': 'Subtotal',
      'tax': 'Tax',
      'discount': 'Discount',
      'total_capital': 'TOTAL',
      'apply_discount': 'Apply Discount',
      'cancel_sale_confirm_title': 'Cancel current sale?',
      'cancel_sale_confirm_msg': 'All selected products will be cleared from the ticket.',
      'hold_sale_confirm_title': 'Hold Sale (Pending)',
      'hold_sale_confirm_msg': 'The order will be saved as pending and the screen cleared.',
      'yes': 'YES',
      'no': 'NO',

      // Customer Dialog & Management
      'select_or_register_customer': 'Select or Register Customer',
      'new_customer': 'New Customer',
      'register_customer': 'Register Customer',
      'customer_history': 'History',
      'search_customers': 'Search customer (name, phone, address)...',
      'client_history_title': 'Customer Order History',
      'search_invoice_ticket_hint': 'Search by order number, ticket, or purchased items...',
      'load_to_cart': 'Load to Cart',
      'view_print_invoice': 'View / Print',
      'no_past_invoices': 'No previous orders found for this customer.',
      'items_bought': 'Previously purchased items:',
      'city': 'City',
      'postal_code': 'Postal Code',
      'address': 'Address',
      'phone': 'Phone',
      'tax_id_nie': 'Tax ID / NIF / NIE',
      'total_debt': 'Pending Balance:',
      'payment_history': 'Payments',

      // Invoice History Screen
      'invoice_history_title': 'Order History',
      'invoice_history_subtitle': 'Search, review, reprint and finalize pending orders.',
      'pending': 'Pending',
      'completed': 'Completed',
      'finalize_order': 'Finalize Order',
      'reprint': 'Reprint',
      'all_sections': 'All Sections',
      'section': 'Section',
      'status': 'Status',
      'date': 'Date',
      'paid': 'Paid',
      'pending_balance': 'Pending',

      // Finalize Sheet
      'finalize_sheet_title': 'Finalize Order',
      'finalize_sheet_subtitle': 'Adjust quantities or uncheck returned items before finalizing.',
      'confirm_finalize': 'Confirm & Finalize',

      // Settings Screen
      'settings_title': 'Application Settings',
      'settings_subtitle': 'Configure shop details, tax rate %, print template, language, and theme.',
      'business_info': 'Business Information',
      'business_name': 'Business Name *',
      'subtitle_tagline': 'Subtitle / Tagline',
      'shop_nif': 'Tax ID / NIF / CIF',
      'shop_phone': 'Contact Phone Number',
      'shop_address': 'Business Address',
      'invoice_tax': 'Tax & Currency',
      'tax_rate': 'Tax Rate (%)',
      'currency_symbol': 'Currency Symbol',
      'language': 'Application Language',
      'spanish': 'Español',
      'english': 'English',
      'default_template': 'Default Print Template',
      'classic_a4': 'Classic A4',
      'thermal': 'Thermal Receipt (80mm)',
      'header_font_size': 'Header & Customer Font Size',
      'product_font_size': 'Product Table Font Size',
      'show_logo': 'Show Logo on Invoices',
      'show_logo_desc': 'Display company logo header on printed and exported invoices by default.',
      'show_disclaimer': 'Show Footer Disclaimer',
      'show_disclaimer_desc': 'Prints warranty, tax notice, and inspection disclaimer box at the bottom.',
      'preview_edit_every_time': 'Edit Preview Every Time',
      'preview_edit_desc': 'Opens preview dialog to adjust font size and disclaimer before printing.',
      'billing_section': 'Billing / Order Section (A - Z)',
      'appearance_theme': 'Appearance Theme',
      'theme_system': 'System',
      'theme_light': 'Light',
      'theme_dark': 'Dark',
      'save_settings': 'Save Settings',
      'settings_saved': 'Settings saved successfully!',

      // Common
      'clear': 'Clear',
      'search': 'Search',
      'save': 'Save',
      'cancel': 'Cancel',
      'delete': 'Delete',
      'edit': 'Edit',
      'add': 'Add',
      'back': 'Back',
      'close': 'Close',
    },
  };

  String translate(String key) {
    return _localizedValues[languageCode]?[key] ??
        _localizedValues['es']?[key] ??
        _localizedValues['en']?[key] ??
        key;
  }

  String tr(String key) => translate(key);
}

final appLocalizationsProvider = Provider<AppLocalizations>((ref) {
  final settings = ref.watch(settingsProvider);
  return AppLocalizations(settings.languageCode);
});

extension WidgetRefLocalizationExtension on WidgetRef {
  String tr(String key) => watch(appLocalizationsProvider).translate(key);
}
