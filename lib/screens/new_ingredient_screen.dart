import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/ingredient.dart';
import '../widgets/app_chip.dart';

final _categories = ['Verdura', 'Fruta', 'Proteina', 'Lacteo', 'Granos', 'Especias', 'Aceites', 'Harinas', 'Conservas', 'Congelados', 'Bebidas', 'Otros'];
final _units = ['g', 'kg', 'ml', 'L', 'unidad', 'cda', 'cdta', 'taza'];

class NewIngredientScreen extends StatefulWidget {
  const NewIngredientScreen({super.key});

  @override
  State<NewIngredientScreen> createState() => _NewIngredientScreenState();
}

class _NewIngredientScreenState extends State<NewIngredientScreen> {
  final _nameController = TextEditingController();
  String _selectedCategory = '';
  String _selectedUnit = 'g';

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo Ingrediente')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nameController,
            decoration: InputDecoration(labelText: 'Nombre del ingrediente', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Text('Categoría', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: _categories.map((cat) => AppChip(
              label: cat,
              selected: _selectedCategory == cat,
              onTap: () => setState(() => _selectedCategory = cat),
            )).toList(),
          ),
          const SizedBox(height: 16),
          Text('Unidad por defecto', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: _units.map((u) => AppChip(
              label: u,
              selected: _selectedUnit == u,
              onTap: () => setState(() => _selectedUnit = u),
            )).toList(),
          ),
          const SizedBox(height: 32),
          FilledButton(
            onPressed: (_nameController.text.isNotEmpty && _selectedCategory.isNotEmpty)
              ? () async {
                  await context.read<AppProvider>().addIngredient(Ingredient(
                    name: _nameController.text.trim(),
                    category: _selectedCategory,
                    defaultUnit: _selectedUnit,
                  ));
                  if (context.mounted) Navigator.pop(context);
                }
              : null,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Guardar Ingrediente'),
          ),
        ],
      ),
    );
  }
}
