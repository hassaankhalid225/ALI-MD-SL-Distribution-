class DBCategory {
  int id;
  String name;
  String? description;
  /// Place in the category bar: lowest first, equal values in creation order
  int sortOrder;

  DBCategory({
    required this.id,
    required this.name,
    this.description,
    this.sortOrder = 0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'sortOrder': sortOrder,
      };

  factory DBCategory.fromJson(Map<String, dynamic> json) => DBCategory(
        id: json['id'] as int,
        name: json['name'] as String,
        description: json['description'] as String?,
        sortOrder: ((json['sort_order'] ?? json['sortOrder']) as num?)?.toInt() ?? 0,
      );
}
