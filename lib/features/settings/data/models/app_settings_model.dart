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

  AppSettings({
    this.shopName = 'ALI MD SL',
    this.shopContact,
    this.shopAddress,
    this.shopNif,
    this.shopSubtitle,
    this.taxRatePercent = 5.0,
    this.currencySymbol = '€',
    this.defaultTemplate = 'classic',
    this.themeMode = 'system',
    this.languageCode = 'es',
  });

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
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        shopName: json['shopName'] as String? ?? 'ALI MD SL',
        shopContact: json['shopContact'] as String?,
        shopAddress: json['shopAddress'] as String?,
        shopNif: json['shopNif'] as String?,
        shopSubtitle: json['shopSubtitle'] as String?,
        taxRatePercent: (json['taxRatePercent'] as num?)?.toDouble() ?? 5.0,
        currencySymbol: json['currencySymbol'] as String? ?? '€',
        defaultTemplate: json['defaultTemplate'] as String? ?? 'classic',
        themeMode: json['themeMode'] as String? ?? 'system',
        languageCode: json['languageCode'] as String? ?? 'es',
      );
}
