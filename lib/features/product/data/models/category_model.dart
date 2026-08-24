class DBCategory {
  int id;
  String name;
  String? description;

  DBCategory({
    required this.id,
    required this.name,
    this.description,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
      };

  factory DBCategory.fromJson(Map<String, dynamic> json) => DBCategory(
        id: json['id'] as int,
        name: json['name'] as String,
        description: json['description'] as String?,
      );
}
