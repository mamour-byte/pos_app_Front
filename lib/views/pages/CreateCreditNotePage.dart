import 'package:flutter/material.dart';
import '../../models/credit_note.dart';
import '../../models/sale.dart' as sale_models;
import '../../services/credit_note_service.dart';
import '../../core/security/auth_storage.dart';

class CreateCreditNotePage extends StatefulWidget {
  final sale_models.Sale sale;

  const CreateCreditNotePage({super.key, required this.sale});

  @override
  State<CreateCreditNotePage> createState() => _CreateCreditNotePageState();
}

class _CreateCreditNotePageState extends State<CreateCreditNotePage> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  bool _isLoading = false;

  // Map pour stocker les quantités sélectionnées pour chaque produit
  final Map<String, int> _selectedQuantities = {};
  final Map<String, bool> _selectedProducts = {};

  @override
  void initState() {
    super.initState();
    // Pré-remplir avec tous les produits de la vente
    for (final item in widget.sale.products) {
      _selectedQuantities[item.productId] = item.quantity;
      _selectedProducts[item.productId] = true;
    }
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  double _getTotalAmount() {
    double total = 0;
    for (final item in widget.sale.products) {
      if (_selectedProducts[item.productId] == true) {
        final quantity = _selectedQuantities[item.productId] ?? 0;
        total += quantity * item.price;
      }
    }
    return total;
  }

  Future<void> _submitCreditNote() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Vérifier les permissions
    final permissions = await AuthStorage.getPermissions();
    print('[DEBUG] User permissions: $permissions');

    // Selon la documentation, seuls admin et manager peuvent créer des avoirs
    // On vérifie si l'utilisateur a le rôle admin (les admins ont toutes les permissions)
    // ou si on peut déduire le rôle depuis les permissions
    // Pour simplifier, on va tenter la requête et laisser le backend valider

    // Vérifier qu'au moins un produit est sélectionné
    if (_selectedProducts.values.every((selected) => !selected)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner au moins un produit'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Créer la liste des items pour l'avoir
      final items = <CreditNoteItemRequest>[];
      for (final item in widget.sale.products) {
        if (_selectedProducts[item.productId] == true) {
          final quantity = _selectedQuantities[item.productId] ?? 0;
          if (quantity > 0) {
            items.add(
              CreditNoteItemRequest(
                productId: item.productId,
                quantity: quantity,
              ),
            );
          }
        }
      }

      final request = CreateCreditNoteRequest(
        reason: _reasonController.text.trim(),
        items: items,
      );

      print('Sale ID: ${widget.sale.id}');
      print('Request: ${request.toJson()}');

      final creditNote = await createCreditNoteFromSale(
        widget.sale.id,
        request,
      );

      if (!mounted) return;

      // Afficher le succès avec le numéro d'avoir
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => _SuccessDialog(
          creditNote: creditNote,
          onNewSale: () {
            Navigator.of(dialogContext).pop();
            Navigator.of(context).pop(creditNote);
          },
          onClose: () {
            Navigator.of(dialogContext).pop();
            Navigator.of(context).pop();
          },
        ),
      );
    } on CreditNoteException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Générer un avoir'),
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info sur la vente originale
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Vente originale',
                      style: text.titleMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Montant: ${widget.sale.total.toStringAsFixed(0)} F',
                      style: text.bodyLarge?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    Text(
                      '${widget.sale.products.length} article(s)',
                      style: text.bodyMedium?.copyWith(
                        color: colors.onPrimaryContainer.withOpacity(0.8),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Champ motif
              TextFormField(
                controller: _reasonController,
                decoration: InputDecoration(
                  labelText: 'Motif de l\'avoir *',
                  hintText: 'Ex: Produit défectueux retourné par le client',
                  prefixIcon: const Icon(Icons.description_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Le motif est obligatoire';
                  }
                  if (value.trim().length < 5) {
                    return 'Le motif doit contenir au moins 5 caractères';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 24),

              // Liste des produits
              Text(
                'Produits à inclure dans l\'avoir',
                style: text.titleMedium?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              ...widget.sale.products.map((item) {
                return _ProductItemCard(
                  saleItem: item,
                  isSelected: _selectedProducts[item.productId] ?? false,
                  selectedQuantity: _selectedQuantities[item.productId] ?? 0,
                  onSelectionChanged: (selected) {
                    setState(() {
                      _selectedProducts[item.productId] = selected;
                    });
                  },
                  onQuantityChanged: (quantity) {
                    setState(() {
                      _selectedQuantities[item.productId] = quantity;
                    });
                  },
                );
              }),

              const SizedBox(height: 24),

              // Total de l'avoir
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Montant de l\'avoir',
                      style: text.titleMedium?.copyWith(
                        color: colors.onSecondaryContainer,
                      ),
                    ),
                    Text(
                      '${_getTotalAmount().toStringAsFixed(0)} F',
                      style: text.headlineSmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Bouton de soumission
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submitCreditNote,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Générer l\'avoir'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductItemCard extends StatelessWidget {
  final sale_models.SaleItem saleItem;
  final bool isSelected;
  final int selectedQuantity;
  final ValueChanged<bool> onSelectionChanged;
  final ValueChanged<int> onQuantityChanged;

  const _ProductItemCard({
    required this.saleItem,
    required this.isSelected,
    required this.selectedQuantity,
    required this.onSelectionChanged,
    required this.onQuantityChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isSelected ? colors.primary : colors.outline.withOpacity(0.3),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Checkbox(
                value: isSelected,
                onChanged: (value) {
                  onSelectionChanged(value ?? false);
                },
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      saleItem.product?.name ?? 'Produit inconnu',
                      style: text.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${saleItem.price.toStringAsFixed(0)} F / unité',
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isSelected) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Quantité à retourner:',
                  style: text.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove),
                        onPressed: selectedQuantity > 1
                            ? () => onQuantityChanged(selectedQuantity - 1)
                            : null,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                      ),
                      SizedBox(
                        width: 40,
                        child: Text(
                          '$selectedQuantity',
                          textAlign: TextAlign.center,
                          style: text.bodyLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: selectedQuantity < saleItem.quantity
                            ? () => onQuantityChanged(selectedQuantity + 1)
                            : null,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '/ ${saleItem.quantity} disponible(s)',
                  style: text.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SuccessDialog extends StatelessWidget {
  final CreditNote creditNote;
  final VoidCallback onNewSale;
  final VoidCallback onClose;

  const _SuccessDialog({
    required this.creditNote,
    required this.onNewSale,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      actionsPadding: const EdgeInsets.all(16),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.green.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_circle,
              color: Colors.green.shade700,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Avoir généré avec succès',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Numéro: ${creditNote.number}',
            style: text.bodyLarge?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Montant: ${creditNote.totalAmount.toStringAsFixed(0)} F',
            style: text.bodyMedium,
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: onClose, child: const Text('Fermer')),
        ElevatedButton(
          onPressed: onNewSale,
          style: ElevatedButton.styleFrom(
            backgroundColor: colors.primary,
            foregroundColor: colors.onPrimary,
          ),
          child: const Text('Créer une nouvelle vente'),
        ),
      ],
    );
  }
}
