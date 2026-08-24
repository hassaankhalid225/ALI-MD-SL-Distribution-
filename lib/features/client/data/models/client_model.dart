class DBClient {
  int id;
  String name;
  String phoneNumber;
  String? email;
  String? address;
  String? cnic;
  String? shopName;
  String? city;
  double balance;
  String? notes;
  DateTime createdAt;

  DBClient({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.email,
    this.address,
    this.cnic,
    this.shopName,
    this.city,
    this.balance = 0.0,
    this.notes,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phoneNumber': phoneNumber,
        'email': email,
        'address': address,
        'cnic': cnic,
        'shopName': shopName,
        'city': city,
        'balance': balance,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
      };

  factory DBClient.fromJson(Map<String, dynamic> json) => DBClient(
        id: json['id'] as int,
        name: json['name'] as String,
        phoneNumber: json['phoneNumber'] as String,
        email: json['email'] as String?,
        address: json['address'] as String?,
        cnic: json['cnic'] as String?,
        shopName: json['shopName'] as String?,
        city: json['city'] as String?,
        balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
        notes: json['notes'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
