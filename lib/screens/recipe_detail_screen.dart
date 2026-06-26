import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/recipe.dart';
import '../models/recipe_ingredient.dart';
import '../widgets/app_button.dart';
import '../widgets/app_chip.dart';

final _units = ['g', 'kg', 'ml', 'L', 'unidad', 'cda', 'cdta', 'taza'];

class RecipeDetailScreen extends StatefulWidget {
  final int recipeId;
  const RecipeDetailScreen({super.key, required this.recipeId});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  bool _showAddIngredient = false;
  int? _selectedIngredientId;
  final _qtyController = TextEditingController();
  String _ingredientUnit = 'g';
  Map<int, double> _costs = {};
  double _totalCost = 0;

  // Inline editing
  bool _editing = false;
  late TextEditingController _nameController;
  late TextEditingController _servingsController;
  late TextEditingController _instructionsController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _servingsController = TextEditingController();
    _instructionsController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCosts());
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _nameController.dispose();
    _servingsController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _loadCosts() async {
    final app = context.read<AppProvider>();
    await app.loadRecipeIngredients(widget.recipeId);
    final costs = await app.calculateRecipeCosts(widget.recipeId);
    final recipe = app.recipes.where((r) => r.id == widget.recipeId).firstOrNull;
    if (mounted) {
      setState(() {
        _costs = costs;
        _totalCost = costs.values.fold<double>(0, (s, c) => s + c);
        if (recipe != null) {
          _nameController.text = recipe.name;
          _servingsController.text = recipe.servings.toString();
          _instructionsController.text = recipe.instructions;
        }
      });
    }
  }

  void _saveInlineEdits(AppProvider app) {
    final recipe = app.recipes.where((r) => r.id == widget.recipeId).firstOrNull;
    if (recipe == null) return;
    final name = _nameController.text.trim();
    final servings = int.tryParse(_servingsController.text);
    if (name.isEmpty || servings == null) return;
    app.updateRecipe(Recipe(
      id: widget.recipeId,
      name: name,
      servings: servings,
      instructions: _instructionsController.text.trim(),
      createdAt: recipe.createdAt,
    ));
    setState(() => _editing = false);
  }

  Future<void> _refreshCosts() async {
    await _loadCosts();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final theme = Theme.of(context);
    final recipe = app.recipes.where((r) => r.id == widget.recipeId).firstOrNull;
    final recipeIngredients = app.recipeIngredients;
    final availableIngredients = app.ingredients;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Receta'),
        actions: [
          if (!_editing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                if (recipe != null) {
                  _nameController.text = recipe.name;
                  _servingsController.text = recipe.servings.toString();
                  _instructionsController.text = recipe.instructions;
                }
                setState(() => _editing = true);
              },
            ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: () => _showDeleteDialog(context, app),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_editing && recipe != null) ...[
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Nombre', border: OutlineInputBorder()),
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _servingsController,
              decoration: const InputDecoration(labelText: 'Porciones', border: OutlineInputBorder()),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _instructionsController,
              decoration: const InputDecoration(labelText: 'Instrucciones', border: OutlineInputBorder()),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AppButton(text: 'Guardar', onPressed: () => _saveInlineEdits(app)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppOutlinedButton(text: 'Cancelar', onPressed: () => setState(() => _editing = false)),
                ),
              ],
            ),
          ] else if (recipe != null) ...[
            Text(recipe.name, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text('${recipe.servings} porciones', style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            if (recipe.instructions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(recipe.instructions, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ],
          ],
          const SizedBox(height: 16),
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _CostColumn(label: 'Total', value: '\$${_totalCost.toStringAsFixed(2)}', theme: theme),
                  _CostColumn(
                    label: 'Por porción',
                    value: recipe != null && recipe.servings > 0
                        ? '\$${(_totalCost / recipe.servings).toStringAsFixed(2)}'
                        : '\$0.00',
                    theme: theme,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Ingredientes', style: theme.textTheme.titleLarge),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _refreshCosts,
                    tooltip: 'Recalcular costos',
                  ),
                  FilledButton.icon(
                    onPressed: () => setState(() { _showAddIngredient = !_showAddIngredient; }),
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('Agregar'),
                  ),
                ],
              ),
            ],
          ),
          if (_showAddIngredient) ...[
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Agregar Ingrediente', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (availableIngredients.isEmpty)
                      const Text('No hay ingredientes disponibles. Crea ingredientes primero.', style: TextStyle(color: Colors.red))
                    else ...[
                      ...availableIngredients.map((ing) => RadioListTile<int>(
                        title: Text(ing.name),
                        value: ing.id!,
                        groupValue: _selectedIngredientId,
                        onChanged: (v) => setState(() => _selectedIngredientId = v),
                        dense: true,
                      )),
                      TextField(
                        controller: _qtyController,
                        decoration: const InputDecoration(labelText: 'Cantidad', border: OutlineInputBorder()),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: _units.map((u) => AppChip(
                          label: u,
                          selected: _ingredientUnit == u,
                          onTap: () => setState(() => _ingredientUnit = u),
                        )).toList(),
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        text: 'Agregar a la receta',
                        onPressed: () async {
                          final qty = double.tryParse(_qtyController.text);
                          if (qty == null || _selectedIngredientId == null) return;
                          await app.addRecipeIngredient(RecipeIngredient(
                            recipeId: widget.recipeId,
                            ingredientId: _selectedIngredientId!,
                            quantity: qty,
                            unit: _ingredientUnit,
                          ));
                          await _loadCosts();
                          setState(() { _showAddIngredient = false; _selectedIngredientId = null; _qtyController.clear(); });
                        },
                        enabled: _selectedIngredientId != null && _qtyController.text.isNotEmpty,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          if (recipeIngredients.isEmpty)
            const Card(
              child: Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No hay ingredientes en esta receta'))),
            )
          else
            ...recipeIngredients.map((ri) {
              final ingredient = availableIngredients.where((i) => i.id == ri.ingredientId).firstOrNull;
              final name = ingredient?.name ?? 'Unknown';
              final qtyStr = ri.quantity == ri.quantity.roundToDouble() ? ri.quantity.toInt().toString() : ri.quantity.toStringAsFixed(1);
              final cost = _costs[ri.id] ?? 0.0;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(name, style: theme.textTheme.titleMedium),
                  subtitle: Text('$qtyStr ${ri.unit}'),
                  trailing: Text(
                    '\$${cost.toStringAsFixed(2)}',
                    style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary),
                  ),
                  onLongPress: () => _showRemoveDialog(context, app, ri),
                ),
              );
            }),
        ],
      ),
    );
  }

  void _showRemoveDialog(BuildContext context, AppProvider app, RecipeIngredient ri) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quitar Ingrediente'),
        content: const Text('Quitar este ingrediente de la receta?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(onPressed: () async {
            await app.deleteRecipeIngredient(ri.id!);
            await _loadCosts();
            if (ctx.mounted) Navigator.pop(ctx);
          }, child: const Text('Quitar', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, AppProvider app) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar Receta'),
        content: const Text('Se eliminará esta receta. No se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(onPressed: () { app.deleteRecipe(widget.recipeId); Navigator.pop(ctx); Navigator.pop(context); }, child: const Text('Eliminar', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }
}

class _CostColumn extends StatelessWidget {
  final String label;
  final String value;
  final ThemeData theme;

  const _CostColumn({required this.label, required this.value, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: theme.textTheme.titleMedium),
        Text(value, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.onPrimaryContainer)),
      ],
    );
  }
}
