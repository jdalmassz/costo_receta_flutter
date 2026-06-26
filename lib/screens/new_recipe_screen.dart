import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/recipe.dart';

class NewRecipeScreen extends StatefulWidget {
  const NewRecipeScreen({super.key});

  @override
  State<NewRecipeScreen> createState() => _NewRecipeScreenState();
}

class _NewRecipeScreenState extends State<NewRecipeScreen> {
  final _nameController = TextEditingController();
  final _servingsController = TextEditingController();
  final _instructionsController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _servingsController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva Receta')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Nombre de la receta', border: OutlineInputBorder()),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _servingsController,
            decoration: const InputDecoration(labelText: 'Porciones', border: OutlineInputBorder()),
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _instructionsController,
            decoration: const InputDecoration(labelText: 'Instrucciones (opcional)', border: OutlineInputBorder()),
            maxLines: 5,
          ),
          const SizedBox(height: 32),
          FilledButton(
            onPressed: (_nameController.text.isNotEmpty && _servingsController.text.isNotEmpty)
              ? () async {
                  final servings = int.tryParse(_servingsController.text);
                  if (servings == null) return;
                  await context.read<AppProvider>().addRecipe(Recipe(
                    name: _nameController.text.trim(),
                    servings: servings,
                    instructions: _instructionsController.text.trim(),
                  ));
                  if (context.mounted) Navigator.pop(context);
                }
              : null,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Guardar Receta'),
          ),
        ],
      ),
    );
  }
}
