class Ingredient {
  final int? id;
  final String name;
  final String category;
  final String defaultUnit;
  final int createdAt;

  Ingredient({
    this.id,
    required this.name,
    required this.category,
    this.defaultUnit = 'g',
    int? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'category': category,
    'default_unit': defaultUnit,
    'created_at': createdAt,
  };

  factory Ingredient.fromMap(Map<String, dynamic> map) => Ingredient(
    id: map['id'] as int?,
    name: map['name'] as String,
    category: map['category'] as String,
    defaultUnit: map['default_unit'] as String,
    createdAt: map['created_at'] as int,
  );
}
