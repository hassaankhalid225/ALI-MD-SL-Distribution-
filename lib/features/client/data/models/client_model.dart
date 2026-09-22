class DBClient {
  int id;
  String name;
  String phoneNumber;
  String streetName;
  String streetNumber;
  String postalCode;
  String city;
  String province;
  String? email;
  String? cnic;
  String? shopName;
  double balance;
  String? notes;
  DateTime createdAt;

  DBClient({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.streetName = '',
    this.streetNumber = '',
    this.postalCode = '',
    this.city = '',
    this.province = '',
    this.email,
    this.cnic,
    this.shopName,
    this.balance = 0.0,
    this.notes,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  DBClient copyWith({
    int? id,
    String? name,
    String? phoneNumber,
    String? streetName,
    String? streetNumber,
    String? postalCode,
    String? city,
    String? province,
    String? email,
    String? cnic,
    String? shopName,
    double? balance,
    String? notes,
    DateTime? createdAt,
  }) {
    return DBClient(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      streetName: streetName ?? this.streetName,
      streetNumber: streetNumber ?? this.streetNumber,
      postalCode: postalCode ?? this.postalCode,
      city: city ?? this.city,
      province: province ?? this.province,
      email: email ?? this.email,
      cnic: cnic ?? this.cnic,
      shopName: shopName ?? this.shopName,
      balance: balance ?? this.balance,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  String get fullAddress {
    final parts = <String>[];
    if (streetName.isNotEmpty) {
      parts.add('$streetName ${streetNumber.isNotEmpty ? streetNumber : ''}'.trim());
    }
    if (postalCode.isNotEmpty) parts.add(postalCode);
    if (city.isNotEmpty) parts.add(city);
    if (province.isNotEmpty) parts.add(province);
    return parts.join(', ');
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phoneNumber': phoneNumber,
        'streetName': streetName,
        'streetNumber': streetNumber,
        'postalCode': postalCode,
        'city': city,
        'province': province,
        'email': email,
        'cnic': cnic,
        'shopName': shopName,
        'balance': balance,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
      };

  Map<String, dynamic> toBackendJson() => {
        'name': name,
        'phone_number': phoneNumber,
        'street_name': streetName,
        'street_number': streetNumber,
        'postal_code': postalCode,
        'city': city,
        'province': province,
        'email': email,
        'cnic': cnic,
        'shop_name': shopName,
        'balance': balance,
        'notes': notes,
      };

  factory DBClient.fromJson(Map<String, dynamic> json) => DBClient(
        id: json['id'] as int,
        name: json['name'] as String,
        phoneNumber: (json['phone_number'] ?? json['phoneNumber']) as String? ?? '',
        streetName: (json['street_name'] ?? json['streetName']) as String? ?? '',
        streetNumber: (json['street_number'] ?? json['streetNumber']) as String? ?? '',
        postalCode: (json['postal_code'] ?? json['postalCode']) as String? ?? '',
        city: json['city'] as String? ?? '',
        province: json['province'] as String? ?? '',
        email: json['email'] as String?,
        cnic: json['cnic'] as String?,
        shopName: (json['shop_name'] ?? json['shopName']) as String?,
        balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
        notes: json['notes'] as String?,
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
            : (json['createdAt'] != null
                ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
                : DateTime.now()),
      );
}
