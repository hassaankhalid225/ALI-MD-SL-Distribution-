class AppSettings {
  String shopName;
  String? shopContact;
  String? shopAddress;
  String? shopNif;
  String? shopSubtitle;
  double taxRatePercent;
  String currencySymbol;
  String defaultTemplate; // "classic" or "thermal"
  String themeMode; // "system", "light", "dark"
  String languageCode; // "es", "en"
  String invoiceSection; // "A" to "Z", yearly series
  int sectionBaseYear; // Starting year for Section A, default 2026
  double invoiceFontSize; // Base header font size in points, default 8.0
  double invoiceProductFontSize; // Product table font size in points, default 11.0
  bool showInvoiceDisclaimer; // Whether disclaimer is printed, default true
  bool enableInvoiceEditEveryTime; // Whether to show edit preview dialog on every print/checkout, default false

  AppSettings({
    this.shopName = 'ALI MD SL',
    this.shopContact,
    this.shopAddress,
    this.shopNif,
    this.shopSubtitle,
    this.taxRatePercent = 0.0,
    this.currencySymbol = '€',
    this.defaultTemplate = 'classic',
    this.themeMode = 'light',
    this.languageCode = 'en',
    this.invoiceSection = 'A',
    this.sectionBaseYear = 2026,
    this.invoiceFontSize = 8.0,
    this.invoiceProductFontSize = 11.0,
    this.showInvoiceDisclaimer = true,
    this.enableInvoiceEditEveryTime = false,
  });

  /// Computes the active section letter ('A' - 'Z') based on the current year.
  /// Rollover happens automatically each year on Jan 1.
  String getEffectiveSection({DateTime? date}) {
    final year = (date ?? DateTime.now()).year;
    int offset = year - sectionBaseYear;
    if (offset < 0) offset = 0;
    if (offset > 25) offset = 25;
    return String.fromCharCode('A'.codeUnitAt(0) + offset);
  }

  /// Returns the calendar year corresponding to a section letter.
  int getYearForSection(String section) {
    final clean = section.trim().toUpperCase();
    if (clean.isEmpty) return sectionBaseYear;
    final code = clean.codeUnitAt(0);
    final aCode = 'A'.codeUnitAt(0);
    final offset = (code - aCode).clamp(0, 25);
    return sectionBaseYear + offset;
  }

  AppSettings copyWith({
    String? shopName,
    String? shopContact,
    String? shopAddress,
    String? shopNif,
    String? shopSubtitle,
    double? taxRatePercent,
    String? currencySymbol,
    String? defaultTemplate,
    String? themeMode,
    String? languageCode,
    String? invoiceSection,
    int? sectionBaseYear,
    double? invoiceFontSize,
    double? invoiceProductFontSize,
    bool? showInvoiceDisclaimer,
    bool? enableInvoiceEditEveryTime,
  }) {
    return AppSettings(
      shopName: shopName ?? this.shopName,
      shopContact: shopContact ?? this.shopContact,
      shopAddress: shopAddress ?? this.shopAddress,
      shopNif: shopNif ?? this.shopNif,
      shopSubtitle: shopSubtitle ?? this.shopSubtitle,
      taxRatePercent: taxRatePercent ?? this.taxRatePercent,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      defaultTemplate: defaultTemplate ?? this.defaultTemplate,
      themeMode: themeMode ?? this.themeMode,
      languageCode: languageCode ?? this.languageCode,
      invoiceSection: invoiceSection ?? this.invoiceSection,
      sectionBaseYear: sectionBaseYear ?? this.sectionBaseYear,
      invoiceFontSize: invoiceFontSize ?? this.invoiceFontSize,
      invoiceProductFontSize: invoiceProductFontSize ?? this.invoiceProductFontSize,
      showInvoiceDisclaimer: showInvoiceDisclaimer ?? this.showInvoiceDisclaimer,
      enableInvoiceEditEveryTime: enableInvoiceEditEveryTime ?? this.enableInvoiceEditEveryTime,
    );
  }

  Map<String, dynamic> toJson() => {
        'shopName': shopName,
        'shopContact': shopContact,
        'shopAddress': shopAddress,
        'shopNif': shopNif,
        'shopSubtitle': shopSubtitle,
        'taxRatePercent': taxRatePercent,
        'currencySymbol': currencySymbol,
        'defaultTemplate': defaultTemplate,
        'themeMode': themeMode,
        'languageCode': languageCode,
        'invoiceSection': invoiceSection,
        'sectionBaseYear': sectionBaseYear,
        'invoiceFontSize': invoiceFontSize,
        'invoiceProductFontSize': invoiceProductFontSize,
        'showInvoiceDisclaimer': showInvoiceDisclaimer,
        'enableInvoiceEditEveryTime': enableInvoiceEditEveryTime,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        shopName: json['shopName'] as String? ?? 'ALI MD SL',
        shopContact: json['shopContact'] as String?,
        shopAddress: json['shopAddress'] as String?,
        shopNif: json['shopNif'] as String?,
        shopSubtitle: json['shopSubtitle'] as String?,
        taxRatePercent: (json['taxRatePercent'] as num?)?.toDouble() ?? 0.0,
        currencySymbol: json['currencySymbol'] as String? ?? '€',
        defaultTemplate: json['defaultTemplate'] as String? ?? 'classic',
        themeMode: json['themeMode'] as String? ?? 'light',
        languageCode: json['languageCode'] as String? ?? 'en',
        invoiceSection: json['invoiceSection'] as String? ?? 'A',
        sectionBaseYear: json['sectionBaseYear'] as int? ?? 2026,
        invoiceFontSize: (json['invoiceFontSize'] as num?)?.toDouble() ?? 8.0,
        invoiceProductFontSize: (json['invoiceProductFontSize'] as num?)?.toDouble() ?? 11.0,
        showInvoiceDisclaimer: json['showInvoiceDisclaimer'] as bool? ?? true,
        enableInvoiceEditEveryTime: json['enableInvoiceEditEveryTime'] as bool? ?? false,
      );
}
