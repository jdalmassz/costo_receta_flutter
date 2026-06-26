class Recipe {
  final int? id;
  final String name;
  final String instructions;
  final int servings;
  final int createdAt;

  Recipe({
    this.id,
    required this.name,
    this.instructions = '',
    required this.servings,
    int? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'instructions': instructions,
    'servings': servings,
    'created_at': createdAt,
  };

  factory Recipe.fromMap(Map<String, dynamic> map) => Recipe(
    id: map['id'] as int?,
    name: map['name'] as String,
    instructions: map['instructions'] as String,
    servings: map['servings'] as int,
    createdAt: map['created_at'] as int,
  );
}
