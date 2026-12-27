import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../widgets/custom_input.dart';
import '../../../presentation/providers/providers.dart';
import '../../../presentation/providers/offline/offline_providers.dart';

class AddProduct extends ConsumerStatefulWidget {
  const AddProduct({super.key});

  @override
  ConsumerState<AddProduct> createState() => _AddProductState();
}

class _AddProductState extends ConsumerState<AddProduct> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _costPriceController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();
  final TextEditingController _newCategoryController = TextEditingController();
  bool _loading = false;
  String? _selectedCategoryId;
  bool _trackStock = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(productCategoryProvider.notifier).loadCategories();
    });
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _loading = true);

      final stockValue = _trackStock
          ? (int.tryParse(_stockController.text.trim()) ?? 0)
          : null;
      final costPriceValue = _costPriceController.text.trim().isNotEmpty
          ? double.tryParse(_costPriceController.text.trim())
          : null;
      final createdProduct = await ref
          .read(productProvider.notifier)
          .createProduct(
            name: _nameController.text.trim(),
            price: double.tryParse(_priceController.text.trim()) ?? 0,
            costPrice: costPriceValue,
            stock: stockValue,
            categoryId: _selectedCategoryId,
            trackStock: _trackStock,
          );

      setState(() => _loading = false);

      if (createdProduct != null) {
        // Rafraîchir les produits pour synchroniser les stocks depuis le serveur
        try {
          await ref.read(syncServiceProvider).refreshAll();
        } catch (e) {
          print('Erreur lors du refresh: $e');
        }

        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Produit ajouté avec succès'),
            duration: Duration(seconds: 3),
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Erreur lors de la création du produit'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _showCreateCategoryDialog() async {
    _newCategoryController.clear();
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Nouvelle catégorie'),
        content: TextField(
          controller: _newCategoryController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nom de la catégorie',
            hintText: 'Ex: Boissons',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_newCategoryController.text.trim().isEmpty) {
                ScaffoldMessenger.of(dialogContext).clearSnackBars();
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Le nom est requis'),
                    duration: Duration(seconds: 2),
                  ),
                );
                return;
              }
              final success = await ref
                  .read(productCategoryProvider.notifier)
                  .createCategory(_newCategoryController.text.trim());
              if (dialogContext.mounted) {
                Navigator.pop(dialogContext, success);
              }
            },
            child: const Text('Créer'),
          ),
        ],
      ),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Catégorie créée avec succès'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Ajouter un produit"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              CustomInput(
                controller: _nameController,
                label: "Nom du produit",
                hintText: "Ex: Marteau",
                icon: Icons.shopping_bag,
                validator: (value) =>
                    value!.isEmpty ? "Ce champ est requis" : null,
              ),
              const SizedBox(height: 16),
              CustomInput(
                controller: _priceController,
                label: "Prix de vente (FCFA)",
                hintText: "Ex: 2500",
                icon: Icons.attach_money,
                validator: (value) {
                  if (value == null || value.isEmpty)
                    return "Ce champ est requis";
                  final parsed = double.tryParse(value);
                  if (parsed == null || parsed <= 0)
                    return "Entrez un prix valide";
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomInput(
                controller: _costPriceController,
                label: "Prix d'achat (FCFA) - Optionnel",
                hintText: "Ex: 1500",
                icon: Icons.shopping_cart,
                validator: (value) {
                  if (value != null && value.isNotEmpty) {
                    final parsed = double.tryParse(value);
                    if (parsed == null || parsed < 0)
                      return "Entrez un prix valide";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Suivre le stock'),
                subtitle: const Text(
                  'Activer le suivi des stocks pour ce produit',
                ),
                value: _trackStock,
                onChanged: (value) {
                  setState(() {
                    _trackStock = value;
                    if (!value) {
                      _stockController.clear();
                    }
                  });
                },
                contentPadding: EdgeInsets.zero,
              ),
              if (_trackStock) ...[
                const SizedBox(height: 16),
                CustomInput(
                  controller: _stockController,
                  label: "Stock disponible",
                  hintText: "Ex: 10",
                  icon: Icons.inventory_2,
                  validator: (value) {
                    if (value == null || value.isEmpty)
                      return "Ce champ est requis";
                    final parsed = int.tryParse(value);
                    if (parsed == null || parsed < 0)
                      return "Entrez une quantité valide";
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 16),
              Consumer(
                builder: (context, ref, child) {
                  final categoryState = ref.watch(productCategoryProvider);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedCategoryId,
                              decoration: InputDecoration(
                                labelText: 'Catégorie',
                                hintText: 'Sélectionner une catégorie',
                                prefixIcon: const Icon(Icons.category_outlined),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: categoryState.hasData
                                  ? [
                                      const DropdownMenuItem(
                                        value: null,
                                        child: Text('Aucune catégorie'),
                                      ),
                                      ...categoryState.categories.map((
                                        category,
                                      ) {
                                        return DropdownMenuItem(
                                          value: category.id,
                                          child: Text(category.name),
                                        );
                                      }),
                                    ]
                                  : [],
                              onChanged: (value) {
                                setState(() {
                                  _selectedCategoryId = value;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: categoryState.isLoading
                                ? null
                                : _showCreateCategoryDialog,
                            icon: const Icon(Icons.add_circle_outline),
                            tooltip: 'Créer une catégorie',
                          ),
                        ],
                      ),
                      if (categoryState.isLoading)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _loading ? null : _submit,
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check),
                  label: Text(_loading ? "Enregistrement..." : "Enregistrer"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    textStyle: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
