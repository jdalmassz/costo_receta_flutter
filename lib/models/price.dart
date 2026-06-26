class Price {
  final int? id;
  final int ingredientId;
  final double cost;
  final double amount;
  final String unit;
  final String supplier;
  final String notes;
  final int createdAt;

  Price({
    this.id,
    required this.ingredientId,
    required this.cost,
    required this.amount,
    this.unit = 'g',
    this.supplier = '',
    this.notes = '',
    int? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  Price copyWith({
    int? id,
    int? ingredientId,
    double? cost,
    double? amount,
    String? unit,
    String? supplier,
    String? notes,
    int? createdAt,
  }) => Price(
    id: id ?? this.id,
    ingredientId: ingredientId ?? this.ingredientId,
    cost: cost ?? this.cost,
    amount: amount ?? this.amount,
    unit: unit ?? this.unit,
    supplier: supplier ?? this.supplier,
    notes: notes ?? this.notes,
    createdAt: createdAt ?? this.createdAt,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'ingredient_id': ingredientId,
    'cost': cost,
    'amount': amount,
    'unit': unit,
    'supplier': supplier,
    'notes': notes,
    'created_at': createdAt,
  };

  factory Price.fromMap(Map<String, dynamic> map) => Price(
    id: map['id'] as int?,
    ingredientId: map['ingredient_id'] as int,
    cost: (map['cost'] as num).toDouble(),
    amount: (map['amount'] as num).toDouble(),
    unit: map['unit'] as String,
    supplier: map['supplier'] as String,
    notes: map['notes'] as String,
    createdAt: map['created_at'] as int,
  );
}
