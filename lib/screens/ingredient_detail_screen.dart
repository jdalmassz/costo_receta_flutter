import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/ingredient.dart';
import '../models/price.dart';
import '../utils/unit_converter.dart';
import '../widgets/app_button.dart';
import '../widgets/app_chip.dart';

final _units = ['g', 'kg', 'ml', 'L', 'unidad', 'cda', 'cdta', 'taza'];
final _categories = ['Verduras', 'Frutas', 'Carnes', 'Lácteos', 'Granos', 'Condimentos', 'Otros'];

class IngredientDetailScreen extends StatefulWidget {
  final int ingredientId;
  const IngredientDetailScreen({super.key, required this.ingredientId});

  @override
  State<IngredientDetailScreen> createState() => _IngredientDetailScreenState();
}

class _IngredientDetailScreenState extends State<IngredientDetailScreen> {
  bool _showPriceForm = false;
  Price? _editingPrice;
  final _costController = TextEditingController();
  final _amountController = TextEditingController();
  String _priceUnit = 'g';
  final _supplierController = TextEditingController();
  final _notesController = TextEditingController();

  // Inline editing
  bool _editing = false;
  late TextEditingController _nameController;
  String _category = '';
  String _defaultUnit = 'g';

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().loadPrices(widget.ingredientId);
    });
  }

  @override
  void dispose() {
    _costController.dispose();
    _amountController.dispose();
    _supplierController.dispose();
    _notesController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _resetPriceForm() {
    _costController.clear();
    _amountController.clear();
    _priceUnit = 'g';
    _supplierController.clear();
    _notesController.clear();
    _editingPrice = null;
  }

  void _fillPriceForm(Price p) {
    _costController.text = p.cost.toString();
    _amountController.text = p.amount.toString();
    _priceUnit = p.unit;
    _supplierController.text = p.supplier;
    _notesController.text = p.notes;
    _editingPrice = p;
  }

  void _startEditing(Ingredient ingredient) {
    _nameController.text = ingredient.name;
    _category = ingredient.category;
    _defaultUnit = ingredient.defaultUnit;
    setState(() => _editing = true);
  }

  void _saveInlineEdits(AppProvider app, Ingredient ingredient) {
    final name = _nameController.text.trim();
    if (name.isEmpty || _category.isEmpty) return;
    app.updateIngredient(Ingredient(
      id: widget.ingredientId,
      name: name,
      category: _category,
      defaultUnit: _defaultUnit,
      createdAt: ingredient.createdAt,
    ));
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final theme = Theme.of(context);
    final ingredient = app.ingredients.where((i) => i.id == widget.ingredientId).firstOrNull;
    final prices = app.prices;
    final totalSpent = prices.fold<double>(0, (sum, p) => sum + p.cost);

    Price? bestPrice;
    double? bestUnitCost;
    if (prices.isNotEmpty) {
      prices.sort((a, b) {
        final aCost = getCostPerUnit(a.cost, a.amount, a.unit);
        final bCost = getCostPerUnit(b.cost, b.amount, b.unit);
        return aCost.compareTo(bCost);
      });
      bestPrice = prices.first;
      bestUnitCost = getCostPerUnit(bestPrice.cost, bestPrice.amount, bestPrice.unit);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ingrediente'),
        actions: [
          if (!_editing && ingredient != null)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => _startEditing(ingredient),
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
          if (_editing && ingredient != null) ...[
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Nombre', border: OutlineInputBorder()),
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text('Categoría', style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: _categories.map((c) => AppChip(
                label: c,
                selected: _category == c,
                onTap: () => setState(() => _category = c),
              )).toList(),
            ),
            const SizedBox(height: 8),
            Text('Unidad por defecto', style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: _units.map((u) => AppChip(
                label: u,
                selected: _defaultUnit == u,
                onTap: () => setState(() => _defaultUnit = u),
              )).toList(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AppButton(text: 'Guardar', onPressed: () => _saveInlineEdits(app, ingredient)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppOutlinedButton(text: 'Cancelar', onPressed: () => setState(() => _editing = false)),
                ),
              ],
            ),
          ] else if (ingredient != null) ...[
            Text(ingredient.name, style: theme.textTheme.headlineMedium),
            Text('${ingredient.category} - ${ingredient.defaultUnit}', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
          const SizedBox(height: 16),
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text('Total Gastado', style: theme.textTheme.titleMedium),
                  Text('\$${totalSpent.toStringAsFixed(2)}', style: theme.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.onPrimaryContainer)),
                ],
              ),
            ),
          ),
          if (bestPrice != null) ...[
            const SizedBox(height: 8),
            Card(
              color: theme.colorScheme.tertiaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.star, color: theme.colorScheme.onTertiaryContainer, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Mejor precio', style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onTertiaryContainer)),
                          Text('\$${bestPrice.cost.toStringAsFixed(2)} - ${bestPrice.supplier.isNotEmpty ? bestPrice.supplier : 'Sin proveedor'}',
                            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onTertiaryContainer)),
                        ],
                      ),
                    ),
                    Text('\$${bestUnitCost!.toStringAsFixed(3)}/unidad', style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onTertiaryContainer)),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Precios', style: theme.textTheme.titleLarge),
              FilledButton.icon(
                onPressed: () => setState(() { _showPriceForm = !_showPriceForm; _resetPriceForm(); }),
                icon: const Icon(Icons.add, size: 20),
                label: const Text('Agregar'),
              ),
            ],
          ),
          if (_showPriceForm) ...[
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_editingPrice != null ? 'Editar Precio' : 'Nuevo Precio', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: TextField(
                          controller: _costController,
                          decoration: const InputDecoration(labelText: 'Costo', border: OutlineInputBorder()),
                          keyboardType: TextInputType.number,
                        )),
                        const SizedBox(width: 8),
                        Expanded(child: TextField(
                          controller: _amountController,
                          decoration: const InputDecoration(labelText: 'Cantidad', border: OutlineInputBorder()),
                          keyboardType: TextInputType.number,
                        )),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: _units.map((u) => AppChip(
                        label: u,
                        selected: _priceUnit == u,
                        onTap: () => setState(() => _priceUnit = u),
                      )).toList(),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _supplierController,
                      decoration: const InputDecoration(labelText: 'Proveedor', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _notesController,
                      decoration: const InputDecoration(labelText: 'Notas', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    AppButton(
                      text: _editingPrice != null ? 'Actualizar Precio' : 'Guardar Precio',
                      onPressed: () {
                        final cost = double.tryParse(_costController.text);
                        final amount = double.tryParse(_amountController.text);
                        if (cost == null || amount == null) return;
                        if (_editingPrice != null) {
                          app.updatePrice(_editingPrice!.copyWith(
                            cost: cost, amount: amount, unit: _priceUnit,
                            supplier: _supplierController.text.trim(), notes: _notesController.text.trim(),
                          ));
                        } else {
                          app.addPrice(Price(
                            ingredientId: widget.ingredientId,
                            cost: cost, amount: amount, unit: _priceUnit,
                            supplier: _supplierController.text.trim(), notes: _notesController.text.trim(),
                          ));
                        }
                        setState(() { _showPriceForm = false; _resetPriceForm(); });
                      },
                      enabled: _costController.text.isNotEmpty && _amountController.text.isNotEmpty,
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (prices.isEmpty)
            const Card(
              child: Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No hay precios registrados'))),
            )
          else
            ...prices.map((price) {
              final baseUnit = ['ml', 'L', 'taza', 'cda', 'cdta'].contains(price.unit) ? 'ml' : 'g';
              final costPerUnit = getCostPerUnit(price.cost, price.amount, price.unit);
              final isBest = bestPrice != null && price.id == bestPrice.id;
              final amtStr = price.amount == price.amount.roundToDouble() ? price.amount.toInt().toString() : price.amount.toStringAsFixed(1);
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                color: isBest ? theme.colorScheme.tertiaryContainer.withValues(alpha: 0.3) : null,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text('\$${price.cost.toStringAsFixed(2)} / $amtStr ${price.unit}', style: theme.textTheme.titleMedium),
                                if (isBest) ...[
                                  const SizedBox(width: 6),
                                  Icon(Icons.star, size: 14, color: theme.colorScheme.tertiary),
                                ],
                              ],
                            ),
                            if (price.supplier.isNotEmpty) Text(price.supplier, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                            if (price.notes.isNotEmpty) Text(price.notes, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('\$${costPerUnit.toStringAsFixed(3)}/$baseUnit', style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, size: 18),
                                onPressed: () => setState(() { _fillPriceForm(price); _showPriceForm = true; }),
                                constraints: const BoxConstraints(),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                                onPressed: () => app.deletePrice(price.id!),
                                constraints: const BoxConstraints(),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, AppProvider app) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar Ingrediente'),
        content: const Text('Se eliminará este ingrediente y todos sus precios. No se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(onPressed: () { app.deleteIngredient(widget.ingredientId); Navigator.pop(ctx); Navigator.pop(context); }, child: const Text('Eliminar', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }
}
