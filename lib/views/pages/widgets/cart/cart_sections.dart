import 'package:flutter/material.dart';

import '../../../../core/theme/app_metrics.dart';
import '../../../../models/product.dart';

class CartHeaderSection extends StatelessWidget {
  const CartHeaderSection({super.key, required this.itemCount});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.primary.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.shopping_cart_rounded, color: colors.primary, size: 24),
          const SizedBox(width: 12),
          Text(
            "$itemCount article${itemCount > 1 ? 's' : ''} dans le panier",
            style: text.titleMedium?.copyWith(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyCartState extends StatelessWidget {
  const EmptyCartState({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colors.surfaceVariant.withOpacity(0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.shopping_cart_outlined,
              size: 64,
              color: colors.onSurfaceVariant.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            "Votre panier est vide",
            style: text.headlineSmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Ajoutez des produits pour commencer une vente",
            style: text.bodyLarge?.copyWith(
              color: colors.onSurfaceVariant.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class CartListSection extends StatelessWidget {
  const CartListSection({
    super.key,
    required this.items,
    required this.onDecrease,
    required this.onIncrease,
    required this.onDelete,
  });

  final List<Product> items;
  final ValueChanged<int> onDecrease;
  final ValueChanged<int> onIncrease;
  final ValueChanged<int> onDelete;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = items[index];
        return _CartItemCard(
          item: item,
          onDecrease: () => onDecrease(index),
          onIncrease: () => onIncrease(index),
          onDelete: () => onDelete(index),
        );
      },
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.item,
    required this.onDecrease,
    required this.onIncrease,
    required this.onDelete,
  });

  final Product item;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outline.withOpacity(0.1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.shopping_bag_outlined,
                color: colors.onPrimaryContainer,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.currency_franc,
                        size: 16,
                        color: colors.primary,
                      ),
                      Text(
                        "${item.price.toStringAsFixed(0)} F",
                        style: text.bodyMedium?.copyWith(color: colors.primary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Total: ${(item.price * item.quantity).toStringAsFixed(0)} F CFA",
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: colors.surfaceVariant,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_rounded, size: 20),
                        tooltip: 'Diminuer la quantité',
                        onPressed: onDecrease,
                        constraints: const BoxConstraints(
                          minWidth: AppTapTarget.standard,
                          minHeight: AppTapTarget.standard,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          item.quantity.toString(),
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_rounded, size: 20),
                        tooltip: 'Augmenter la quantité',
                        onPressed: onIncrease,
                        constraints: const BoxConstraints(
                          minWidth: AppTapTarget.standard,
                          minHeight: AppTapTarget.standard,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.red,
                    size: 20,
                  ),
                  tooltip: 'Retirer du panier',
                  onPressed: onDelete,
                  constraints: const BoxConstraints(
                    minWidth: AppTapTarget.standard,
                    minHeight: AppTapTarget.standard,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class CartFooterSection extends StatelessWidget {
  const CartFooterSection({
    super.key,
    required this.total,
    required this.isSubmitting,
    required this.selectedPaymentMethod,
    required this.onPaymentMethodChanged,
    required this.onSubmit,
  });

  final double total;
  final bool isSubmitting;
  final String selectedPaymentMethod;
  final ValueChanged<String?> onPaymentMethodChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.all(AppSpace.lg),
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(
        color: colors.surfaceVariant.withOpacity(0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Total a payer",
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                "${total.toStringAsFixed(0)} F CFA",
                style: text.titleLarge?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          DropdownButtonFormField<String>(
            value: selectedPaymentMethod,
            decoration: InputDecoration(
              labelText: 'Moyen de paiement',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpace.lg,
                vertical: AppSpace.md,
              ),
            ),
            items: const [
              DropdownMenuItem(value: 'CASH', child: Text('Espèces (CASH)')),
              DropdownMenuItem(value: 'WAVE', child: Text('Wave')),
              DropdownMenuItem(
                value: 'ORANGE_MONEY',
                child: Text('Orange Money'),
              ),
              DropdownMenuItem(value: 'CARD', child: Text('Carte bancaire')),
            ],
            onChanged: isSubmitting ? null : onPaymentMethodChanged,
          ),
          const SizedBox(height: AppSpace.lg),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isSubmitting ? null : onSubmit,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(
                  double.infinity,
                  AppTapTarget.comfortable + AppSpace.sm,
                ),
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
                elevation: 2,
              ),
              child: isSubmitting
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: colors.onPrimary,
                            strokeWidth: 2,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          "Traitement...",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.check_circle_outline_rounded, size: 24),
                        SizedBox(width: 8),
                        Text(
                          "Valider la vente",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
