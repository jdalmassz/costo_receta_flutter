import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../database/database_helper.dart';
import '../models/ingredient.dart';
import '../models/price.dart';
import '../models/recipe.dart';
import '../models/recipe_ingredient.dart';
import '../utils/unit_converter.dart';

class AppProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();

  List<Ingredient> _ingredients = [];
  List<Recipe> _recipes = [];
  List<Price> _prices = [];
  List<RecipeIngredient> _recipeIngredients = [];
  bool _loading = true;

  List<Ingredient> get ingredients => _ingredients;
  List<Recipe> get recipes => _recipes;
  List<Price> get prices => _prices;
  List<RecipeIngredient> get recipeIngredients => _recipeIngredients;
  bool get loading => _loading;

  Future<void> loadData() async {
    _loading = true;
    notifyListeners();
    _ingredients = await _db.getIngredients();
    _recipes = await _db.getRecipes();
    _loading = false;
    notifyListeners();
  }

  // Ingredients
  Future<void> searchIngredients(String query) async {
    _ingredients = await _db.getIngredients(search: query);
    notifyListeners();
  }

  Future<void> addIngredient(Ingredient ingredient) async {
    await _db.insertIngredient(ingredient);
    await loadData();
  }

  Future<void> updateIngredient(Ingredient ingredient) async {
    await _db.updateIngredient(ingredient);
    final index = _ingredients.indexWhere((i) => i.id == ingredient.id);
    if (index != -1) {
      _ingredients[index] = ingredient;
      notifyListeners();
    }
  }

  Future<void> deleteIngredient(int id) async {
    await _db.deleteIngredient(id);
    _ingredients.removeWhere((i) => i.id == id);
    notifyListeners();
  }

  // Prices
  Future<void> loadPrices(int ingredientId) async {
    _prices = await _db.getPrices(ingredientId);
    notifyListeners();
  }

  Future<void> addPrice(Price price) async {
    await _db.insertPrice(price);
    _prices.insert(0, price);
    notifyListeners();
  }

  Future<void> updatePrice(Price price) async {
    await _db.updatePrice(price);
    final index = _prices.indexWhere((p) => p.id == price.id);
    if (index != -1) {
      _prices[index] = price;
      notifyListeners();
    }
  }

  Future<void> deletePrice(int id) async {
    await _db.deletePrice(id);
    _prices.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  Future<Price?> getBestPrice(int ingredientId) async {
    return await _db.getBestPrice(ingredientId);
  }

  // Recipes
  Future<void> searchRecipes(String query) async {
    _recipes = await _db.getRecipes(search: query);
    notifyListeners();
  }

  Future<void> addRecipe(Recipe recipe) async {
    await _db.insertRecipe(recipe);
    await loadData();
  }

  Future<void> updateRecipe(Recipe recipe) async {
    await _db.updateRecipe(recipe);
    final index = _recipes.indexWhere((r) => r.id == recipe.id);
    if (index != -1) {
      _recipes[index] = recipe;
      notifyListeners();
    }
  }

  Future<void> deleteRecipe(int id) async {
    await _db.deleteRecipe(id);
    _recipes.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  // Recipe Ingredients
  Future<void> loadRecipeIngredients(int recipeId) async {
    _recipeIngredients = await _db.getRecipeIngredients(recipeId);
    notifyListeners();
  }

  Future<void> addRecipeIngredient(RecipeIngredient ri) async {
    await _db.insertRecipeIngredient(ri);
    _recipeIngredients.add(ri);
    notifyListeners();
  }

  Future<void> deleteRecipeIngredient(int id) async {
    await _db.deleteRecipeIngredient(id);
    _recipeIngredients.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  // Cost calculation
  Future<double> calculateIngredientCost(RecipeIngredient ri) async {
    Price? price;
    if (ri.selectedPriceId != null) {
      final prices = await _db.getPrices(ri.ingredientId);
      price = prices.where((p) => p.id == ri.selectedPriceId).firstOrNull;
    } else {
      price = await _db.getBestPrice(ri.ingredientId);
    }
    if (price == null) return 0.0;

    final baseUnitCost = price.cost / convertToBaseUnit(price.amount, price.unit);
    final itemBaseAmount = convertToBaseUnit(ri.quantity, ri.unit);
    return baseUnitCost * itemBaseAmount;
  }

  Future<Map<int, double>> calculateRecipeCosts(int recipeId) async {
    final ingredients = await _db.getRecipeIngredients(recipeId);
    final Map<int, double> costs = {};
    for (final ri in ingredients) {
      final cost = await calculateIngredientCost(ri);
      costs[ri.id!] = cost;
    }
    return costs;
  }

  Future<double> calculateRecipeTotalCost(int recipeId) async {
    final costs = await calculateRecipeCosts(recipeId);
    return costs.values.fold<double>(0, (sum, c) => sum + c);
  }

  Future<double> getTotalCostOfAllRecipes() async {
    double total = 0;
    for (final recipe in _recipes) {
      total += await calculateRecipeTotalCost(recipe.id!);
    }
    return total;
  }

  Future<void> seedSampleData() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.insertIngredient(Ingredient(name: 'Pollo', category: 'Carnes', defaultUnit: 'g', createdAt: now));
    await _db.insertIngredient(Ingredient(name: 'Arroz', category: 'Granos', defaultUnit: 'g', createdAt: now));
    await _db.insertIngredient(Ingredient(name: 'Cebolla', category: 'Verduras', defaultUnit: 'unidad', createdAt: now));
    await _db.insertIngredient(Ingredient(name: 'Ajo', category: 'Verduras', defaultUnit: 'unidad', createdAt: now));
    await _db.insertIngredient(Ingredient(name: 'Aceite de Oliva', category: 'Condimentos', defaultUnit: 'ml', createdAt: now));
    await _db.insertIngredient(Ingredient(name: 'Sal', category: 'Condimentos', defaultUnit: 'g', createdAt: now));
    await _db.insertIngredient(Ingredient(name: 'Papa', category: 'Verduras', defaultUnit: 'kg', createdAt: now));
    await _db.insertIngredient(Ingredient(name: 'Zanahoria', category: 'Verduras', defaultUnit: 'g', createdAt: now));
    await _db.insertIngredient(Ingredient(name: 'Huevo', category: 'Lácteos', defaultUnit: 'unidad', createdAt: now));
    await _db.insertIngredient(Ingredient(name: 'Leche', category: 'Lácteos', defaultUnit: 'L', createdAt: now));

    await _db.insertPrice(Price(ingredientId: 1, cost: 85, amount: 1, unit: 'kg', supplier: 'Carnicería', notes: 'Pechuga deshuesada', createdAt: now));
    await _db.insertPrice(Price(ingredientId: 2, cost: 24, amount: 1, unit: 'kg', supplier: 'Supermercado', notes: 'Arroz blanco', createdAt: now));
    await _db.insertPrice(Price(ingredientId: 3, cost: 12, amount: 1, unit: 'unidad', supplier: 'Supermercado', createdAt: now));
    await _db.insertPrice(Price(ingredientId: 4, cost: 5, amount: 1, unit: 'unidad', supplier: 'Supermercado', createdAt: now));
    await _db.insertPrice(Price(ingredientId: 5, cost: 89, amount: 500, unit: 'ml', supplier: 'Supermercado', notes: 'Virgen extra', createdAt: now));
    await _db.insertPrice(Price(ingredientId: 6, cost: 15, amount: 1, unit: 'kg', supplier: 'Supermercado', createdAt: now));
    await _db.insertPrice(Price(ingredientId: 7, cost: 30, amount: 2, unit: 'kg', supplier: 'Mercado', createdAt: now));
    await _db.insertPrice(Price(ingredientId: 8, cost: 18, amount: 1, unit: 'kg', supplier: 'Supermercado', createdAt: now));
    await _db.insertPrice(Price(ingredientId: 9, cost: 28, amount: 12, unit: 'unidad', supplier: 'Supermercado', createdAt: now));
    await _db.insertPrice(Price(ingredientId: 10, cost: 24, amount: 1, unit: 'L', supplier: 'Supermercado', createdAt: now));

    await _db.insertRecipe(Recipe(name: 'Arroz con Pollo', servings: 4, instructions: '1. Cortar pollo en trozos\n2. Cocinar en aceite\n3. Agregar arroz y agua\n4. Cocinar 20 min', createdAt: now));
    await _db.insertRecipe(Recipe(name: 'Puré de Papas', servings: 3, instructions: '1. Hervir papas\n2. Hacer puré\n3. Agregar leche y sal\n4. Revolver hasta cremoso', createdAt: now));

    await _db.insertRecipeIngredient(RecipeIngredient(recipeId: 1, ingredientId: 1, quantity: 300, unit: 'g'));
    await _db.insertRecipeIngredient(RecipeIngredient(recipeId: 1, ingredientId: 2, quantity: 200, unit: 'g'));
    await _db.insertRecipeIngredient(RecipeIngredient(recipeId: 1, ingredientId: 3, quantity: 1, unit: 'unidad'));
    await _db.insertRecipeIngredient(RecipeIngredient(recipeId: 1, ingredientId: 4, quantity: 2, unit: 'unidad'));
    await _db.insertRecipeIngredient(RecipeIngredient(recipeId: 1, ingredientId: 5, quantity: 30, unit: 'ml'));
    await _db.insertRecipeIngredient(RecipeIngredient(recipeId: 1, ingredientId: 6, quantity: 5, unit: 'g'));
    await _db.insertRecipeIngredient(RecipeIngredient(recipeId: 2, ingredientId: 7, quantity: 1, unit: 'kg'));
    await _db.insertRecipeIngredient(RecipeIngredient(recipeId: 2, ingredientId: 10, quantity: 200, unit: 'ml'));
    await _db.insertRecipeIngredient(RecipeIngredient(recipeId: 2, ingredientId: 6, quantity: 3, unit: 'g'));

    await loadData();
  }

  Future<String> exportDatabase() async {
    final data = await _db.exportAllData();
    final json = const JsonEncoder.withIndent('  ').convert(data);
    final dir = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/costo_receta_backup_$timestamp.json');
    await file.writeAsString(json);
    return file.path;
  }

  Future<String> importDatabase(String filePath) async {
    final file = File(filePath);
    final json = await file.readAsString();
    final data = jsonDecode(json) as Map<String, dynamic>;
    await _db.importAllData(data);
    await loadData();
    return 'Datos restaurados correctamente';
  }

  Future<void> resetDatabase() async {
    await _db.deleteAllData();
    await loadData();
  }
}
