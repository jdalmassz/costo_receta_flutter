import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import 'new_ingredient_screen.dart';
import 'new_recipe_screen.dart';
import 'recipe_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  double _totalCost = 0;
  bool _loadingCost = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadTotalCost();
  }

  Future<void> _loadTotalCost() async {
    final app = context.read<AppProvider>();
    if (app.recipes.isEmpty) {
      setState(() => _totalCost = 0);
      return;
    }
    setState(() => _loadingCost = true);
    final total = await app.getTotalCostOfAllRecipes();
    if (mounted) setState(() { _totalCost = total; _loadingCost = false; });
  }

  void _showSettingsSheet(AppProvider app) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Configuración', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.file_upload_outlined),
                title: const Text('Exportar datos'),
                subtitle: const Text('Guardar copia de seguridad'),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    final path = await app.exportDatabase();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('Exportado: $path'),
                        action: SnackBarAction(label: 'Copiar ruta', onPressed: () => Clipboard.setData(ClipboardData(text: path))),
                      ));
                    }
                  } catch (e) {
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.file_download_outlined),
                title: const Text('Importar datos'),
                subtitle: const Text('Restaurar desde copia'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showImportDialog(app);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_forever, color: Colors.red),
                title: const Text('Eliminar todos los datos', style: TextStyle(color: Colors.red)),
                subtitle: const Text('Empezar de nuevo (no se puede deshacer)'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showResetConfirmDialog(app);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showImportDialog(AppProvider app) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Importar datos'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Pega la ruta del archivo JSON de respaldo:'),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              decoration: const InputDecoration(hintText: 'ruta/al/archivo.json', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(onPressed: () async {
            final path = controller.text.trim();
            if (path.isEmpty) return;
            Navigator.pop(ctx);
            try {
              final msg = await app.importDatabase(path);
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
            } catch (e) {
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
            }
          }, child: const Text('Importar')),
        ],
      ),
    );
  }

  void _showResetConfirmDialog(AppProvider app) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar todo'),
        content: const Text('¿Estás seguro? Se borrarán todos los ingredientes, precios y recetas.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () async {
              Navigator.pop(ctx);
              await app.resetDatabase();
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Datos eliminados')));
            },
            child: const Text('Eliminar todo'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final theme = Theme.of(context);
    final recentRecipes = app.recipes.take(5).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Costo Receta'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => _showSettingsSheet(app),
          ),
        ],
      ),
      body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Costo Receta', style: theme.textTheme.headlineLarge?.copyWith(color: theme.colorScheme.primary)),
        const SizedBox(height: 4),
        Text('Calcula el costo de tus recetas', style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _StatCard(label: 'Ingredientes', value: '${app.ingredients.length}', color: theme.colorScheme.primaryContainer)),
            const SizedBox(width: 12),
            Expanded(child: _StatCard(label: 'Recetas', value: '${app.recipes.length}', color: theme.colorScheme.secondaryContainer)),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          color: theme.colorScheme.tertiaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.attach_money, color: theme.colorScheme.onTertiaryContainer, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Costo Total Recetas', style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onTertiaryContainer)),
                      Text(
                        _loadingCost ? 'Calculando...' : '\$${_totalCost.toStringAsFixed(2)}',
                        style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.onTertiaryContainer),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewIngredientScreen())),
          icon: const Icon(Icons.add),
          label: const Text('Nuevo Ingrediente'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewRecipeScreen())),
          icon: const Icon(Icons.add),
          label: const Text('Nueva Receta'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
        ),
        if (app.ingredients.isEmpty && app.recipes.isEmpty) ...[
          const SizedBox(height: 24),
          Card(
            color: theme.colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text('¿Primera vez?', style: TextStyle(fontSize: 16)),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () async {
                      await context.read<AppProvider>().seedSampleData();
                      await _loadTotalCost();
                    },
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Cargar datos de ejemplo'),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        if (app.recipes.isNotEmpty) ...[
          Text('Recetas', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          ...recentRecipes.map((recipe) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(recipe.name),
              subtitle: Text('${recipe.servings} porciones'),
              trailing: Icon(Icons.receipt_long, color: theme.colorScheme.primary),
              onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipeId: recipe.id!)));
                _loadTotalCost();
              },
            ),
          )),
        ],
      ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatCard({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(value, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
            Text(label),
          ],
        ),
      ),
    );
  }
}
