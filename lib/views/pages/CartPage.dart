import 'package:flutter/material.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  // Simule un panier avec des produits
  List<Map<String, dynamic>> cartItems = [
    {'name': 'Clou', 'quantity': 3, 'price': 500},
    {'name': 'Marteau', 'quantity': 1, 'price': 3500},
    {'name': 'Tournevis', 'quantity': 2, 'price': 1200},
  ];

  double get totalPrice {
    return cartItems.fold(0, (sum, item) => sum + item['quantity'] * item['price']);
  }

  void removeItem(int index) {
    setState(() => cartItems.removeAt(index));
  }

  void validateOrder() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Vente validée"),
        content: const Text("Le ticket de vente sera généré."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK")),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Panier"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // 🛒 Liste des articles
            Expanded(
              child: cartItems.isEmpty
                  ? const Center(child: Text("Le panier est vide."))
                  : ListView.separated(
                itemCount: cartItems.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = cartItems[index];
                  return Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      leading: const Icon(Icons.shopping_cart),
                      title: Text(item['name'], style: text.titleMedium),
                      subtitle: Text("Qté: ${item['quantity']} • ${item['price']} F"),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => removeItem(index),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            // 🧾 Total + Bouton
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Total", style: text.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                      Text("${totalPrice.toStringAsFixed(0)} F CFA",
                          style: text.titleLarge?.copyWith(color: colors.primary, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text("Valider la vente"),
                      onPressed: cartItems.isEmpty ? null : validateOrder,
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
