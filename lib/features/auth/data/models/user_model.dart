class UserModel {
  final int id;
  final String email;
  final String? fullName;
  final String role;
  final bool isActive;
  final String? token;

  const UserModel({
    required this.id,
    required this.email,
    this.fullName,
    this.role = 'admin',
    this.isActive = true,
    this.token,
  });

  factory UserModel.fromJson(Map<String, dynamic> json, {String? token}) {
    return UserModel(
      id: json['id'] as int? ?? 1,
      email: json['email'] as String? ?? '',
      fullName: json['full_name'] as String?,
      role: json['role'] as String? ?? 'admin',
      isActive: json['is_active'] as bool? ?? true,
      token: token ?? json['token'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'full_name': fullName,
      'role': role,
      'is_active': isActive,
      'token': token,
    };
  }

  UserModel copyWith({
    int? id,
    String? email,
    String? fullName,
    String? role,
    bool? isActive,
    String? token,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      token: token ?? this.token,
    );
  }

  @override
  String toString() => 'UserModel(id: $id, email: $email, role: $role)';
}
