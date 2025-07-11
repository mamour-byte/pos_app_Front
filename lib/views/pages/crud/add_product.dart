import 'package:flutter/material.dart';

import '../../../services/products_services.dart';
import '../../../widgets/custom_input.dart';

class AddProduct extends StatefulWidget {
  const AddProduct({super.key});

  @override
  State<AddProduct> createState() => _AddProductState();
}

class _AddProductState extends State<AddProduct> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();
  bool _loading = false;

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _loading = true);

      final response = await createProduct(
        _nameController.text.trim(),
        double.tryParse(_priceController.text.trim()) ?? 0,
        int.tryParse(_stockController.text.trim()) ?? 0,
      );

      setState(() => _loading = false);

      if (response.error == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Produit ajouté avec succès')),
        );
        Navigator.pop(context, true); // pour recharger automatiquement la liste
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ ${response.error}')),
        );
      }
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
                validator: (value) => value!.isEmpty ? "Ce champ est requis" : null,
              ),
              const SizedBox(height: 16),
              CustomInput(
                controller: _priceController,
                label: "Prix (FCFA)",
                hintText: "Ex: 2500",
                icon: Icons.attach_money,
                validator: (value) {
                  if (value == null || value.isEmpty) return "Ce champ est requis";
                  final parsed = double.tryParse(value);
                  if (parsed == null || parsed <= 0) return "Entrez un prix valide";
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomInput(
                controller: _stockController,
                label: "Stock disponible",
                hintText: "Ex: 10",
                icon: Icons.inventory_2,
                validator: (value) {
                  if (value == null || value.isEmpty) return "Ce champ est requis";
                  final parsed = int.tryParse(value);
                  if (parsed == null || parsed < 0) return "Entrez une quantité valide";
                  return null;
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
                    textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
