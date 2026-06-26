class RecipeIngredient {
  final int? id;
  final int recipeId;
  final int ingredientId;
  final double quantity;
  final String unit;
  final int? selectedPriceId;

  RecipeIngredient({
    this.id,
    required this.recipeId,
    required this.ingredientId,
    required this.quantity,
    this.unit = 'g',
    this.selectedPriceId,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'recipe_id': recipeId,
    'ingredient_id': ingredientId,
    'quantity': quantity,
    'unit': unit,
    'selected_price_id': selectedPriceId,
  };

  factory RecipeIngredient.fromMap(Map<String, dynamic> map) => RecipeIngredient(
    id: map['id'] as int?,
    recipeId: map['recipe_id'] as int,
    ingredientId: map['ingredient_id'] as int,
    quantity: (map['quantity'] as num).toDouble(),
    unit: map['unit'] as String,
    selectedPriceId: map['selected_price_id'] as int?,
  );
}
