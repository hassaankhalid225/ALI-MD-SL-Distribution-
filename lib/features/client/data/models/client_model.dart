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

  factory DBClient.fromJson(Map<String, dynamic> json) => DBClient(
        id: json['id'] as int,
        name: json['name'] as String,
        phoneNumber: json['phoneNumber'] as String,
        streetName: json['streetName'] as String? ?? '',
        streetNumber: json['streetNumber'] as String? ?? '',
        postalCode: json['postalCode'] as String? ?? '',
        city: json['city'] as String? ?? '',
        province: json['province'] as String? ?? '',
        email: json['email'] as String?,
        cnic: json['cnic'] as String?,
        shopName: json['shopName'] as String?,
        balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
        notes: json['notes'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
