import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/ingredient.dart';
import '../models/price.dart';
import '../models/recipe.dart';
import '../models/recipe_ingredient.dart';
import '../utils/unit_converter.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'costo_receta.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ingredients(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        default_unit TEXT NOT NULL DEFAULT 'g',
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE prices(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ingredient_id INTEGER NOT NULL,
        cost REAL NOT NULL,
        amount REAL NOT NULL,
        unit TEXT NOT NULL DEFAULT 'g',
        supplier TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL,
        FOREIGN KEY (ingredient_id) REFERENCES ingredients(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE recipes(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        instructions TEXT NOT NULL DEFAULT '',
        servings INTEGER NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE recipe_ingredients(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        recipe_id INTEGER NOT NULL,
        ingredient_id INTEGER NOT NULL,
        quantity REAL NOT NULL,
        unit TEXT NOT NULL DEFAULT 'g',
        selected_price_id INTEGER,
        FOREIGN KEY (recipe_id) REFERENCES recipes(id) ON DELETE CASCADE,
        FOREIGN KEY (ingredient_id) REFERENCES ingredients(id) ON DELETE CASCADE
      )
    ''');
  }

  // Ingredients
  Future<List<Ingredient>> getIngredients({String? search}) async {
    final db = await database;
    if (search != null && search.isNotEmpty) {
      final maps = await db.query('ingredients',
        where: 'name LIKE ?',
        whereArgs: ['%$search%'],
        orderBy: 'name ASC');
      return maps.map((m) => Ingredient.fromMap(m)).toList();
    }
    final maps = await db.query('ingredients', orderBy: 'name ASC');
    return maps.map((m) => Ingredient.fromMap(m)).toList();
  }

  Future<Ingredient?> getIngredient(int id) async {
    final db = await database;
    final maps = await db.query('ingredients', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Ingredient.fromMap(maps.first);
  }

  Future<int> insertIngredient(Ingredient ingredient) async {
    final db = await database;
    return await db.insert('ingredients', ingredient.toMap()..remove('id'));
  }

  Future<void> updateIngredient(Ingredient ingredient) async {
    final db = await database;
    await db.update('ingredients', ingredient.toMap(), where: 'id = ?', whereArgs: [ingredient.id]);
  }

  Future<void> deleteIngredient(int id) async {
    final db = await database;
    await db.delete('prices', where: 'ingredient_id = ?', whereArgs: [id]);
    await db.delete('recipe_ingredients', where: 'ingredient_id = ?', whereArgs: [id]);
    await db.delete('ingredients', where: 'id = ?', whereArgs: [id]);
  }

  // Prices
  Future<List<Price>> getPrices(int ingredientId) async {
    final db = await database;
    final maps = await db.query('prices',
      where: 'ingredient_id = ?',
      whereArgs: [ingredientId],
      orderBy: 'created_at DESC');
    return maps.map((m) => Price.fromMap(m)).toList();
  }

  Future<Price?> getBestPrice(int ingredientId) async {
    final db = await database;
    final maps = await db.query('prices',
      where: 'ingredient_id = ?',
      whereArgs: [ingredientId]);
    if (maps.isEmpty) return null;
    final prices = maps.map((m) => Price.fromMap(m)).toList();
    prices.sort((a, b) {
      final aCost = getCostPerUnit(a.cost, a.amount, a.unit);
      final bCost = getCostPerUnit(b.cost, b.amount, b.unit);
      return aCost.compareTo(bCost);
    });
    return prices.first;
  }

  Future<int> insertPrice(Price price) async {
    final db = await database;
    return await db.insert('prices', price.toMap()..remove('id'));
  }

  Future<void> updatePrice(Price price) async {
    final db = await database;
    await db.update('prices', price.toMap(), where: 'id = ?', whereArgs: [price.id]);
  }

  Future<void> deletePrice(int id) async {
    final db = await database;
    await db.delete('prices', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> getPriceCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM prices');
    return (result.first['count'] as int?) ?? 0;
  }

  // Recipes
  Future<List<Recipe>> getRecipes({String? search}) async {
    final db = await database;
    if (search != null && search.isNotEmpty) {
      final maps = await db.query('recipes',
        where: 'name LIKE ?',
        whereArgs: ['%$search%'],
        orderBy: 'name ASC');
      return maps.map((m) => Recipe.fromMap(m)).toList();
    }
    final maps = await db.query('recipes', orderBy: 'name ASC');
    return maps.map((m) => Recipe.fromMap(m)).toList();
  }

  Future<Recipe?> getRecipe(int id) async {
    final db = await database;
    final maps = await db.query('recipes', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Recipe.fromMap(maps.first);
  }

  Future<int> insertRecipe(Recipe recipe) async {
    final db = await database;
    return await db.insert('recipes', recipe.toMap()..remove('id'));
  }

  Future<void> updateRecipe(Recipe recipe) async {
    final db = await database;
    await db.update('recipes', recipe.toMap(), where: 'id = ?', whereArgs: [recipe.id]);
  }

  Future<void> deleteRecipe(int id) async {
    final db = await database;
    await db.delete('recipe_ingredients', where: 'recipe_id = ?', whereArgs: [id]);
    await db.delete('recipes', where: 'id = ?', whereArgs: [id]);
  }

  // Recipe Ingredients
  Future<List<RecipeIngredient>> getRecipeIngredients(int recipeId) async {
    final db = await database;
    final maps = await db.query('recipe_ingredients',
      where: 'recipe_id = ?',
      whereArgs: [recipeId]);
    return maps.map((m) => RecipeIngredient.fromMap(m)).toList();
  }

  Future<int> insertRecipeIngredient(RecipeIngredient ri) async {
    final db = await database;
    return await db.insert('recipe_ingredients', ri.toMap()..remove('id'));
  }

  Future<void> deleteRecipeIngredient(int id) async {
    final db = await database;
    await db.delete('recipe_ingredients', where: 'id = ?', whereArgs: [id]);
  }

  // Export / Import / Reset
  Future<Map<String, dynamic>> exportAllData() async {
    final db = await database;
    final ingredients = await db.query('ingredients', orderBy: 'id ASC');
    final prices = await db.query('prices', orderBy: 'id ASC');
    final recipes = await db.query('recipes', orderBy: 'id ASC');
    final recipeIngredients = await db.query('recipe_ingredients', orderBy: 'id ASC');
    return {
      'ingredients': ingredients,
      'prices': prices,
      'recipes': recipes,
      'recipe_ingredients': recipeIngredients,
    };
  }

  Future<void> importAllData(Map<String, dynamic> data) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('recipe_ingredients');
      await txn.delete('recipes');
      await txn.delete('prices');
      await txn.delete('ingredients');

      for (final row in (data['ingredients'] as List)) {
        await txn.insert('ingredients', Map<String, dynamic>.from(row as Map));
      }
      for (final row in (data['prices'] as List)) {
        await txn.insert('prices', Map<String, dynamic>.from(row as Map));
      }
      for (final row in (data['recipes'] as List)) {
        await txn.insert('recipes', Map<String, dynamic>.from(row as Map));
      }
      for (final row in (data['recipe_ingredients'] as List)) {
        await txn.insert('recipe_ingredients', Map<String, dynamic>.from(row as Map));
      }
    });
  }

  Future<void> deleteAllData() async {
    final db = await database;
    await db.delete('recipe_ingredients');
    await db.delete('recipes');
    await db.delete('prices');
    await db.delete('ingredients');
  }
}
