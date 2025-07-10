import 'package:flutter/material.dart';
import 'package:expandable_page_view/expandable_page_view.dart';

class ProductPage extends StatefulWidget {
  const ProductPage({super.key});

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  final TextEditingController _searchController = TextEditingController();
  int _currentPage = 0;

  final List<List<String>> allProductPages = [
    ['Clou', 'Marteau', 'Tournevis'],
    ['Perceuse', 'Visseuse', 'Mètre ruban', 'Laser'],
    ['Peinture', 'Pinceau', 'Roulette'],
  ];

  List<List<String>> filteredProductPages = [];

  @override
  void initState() {
    super.initState();
    filteredProductPages = List.from(allProductPages);
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();

    setState(() {
      if (query.isEmpty) {
        filteredProductPages = List.from(allProductPages);
      } else {
        filteredProductPages = allProductPages
            .map((page) => page.where((p) => p.toLowerCase().contains(query)).toList())
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Produits"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // 🔍 Barre de recherche
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Rechercher un produit...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: colors.surfaceVariant,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 📄 Liste de produits paginée
            Expanded(
              child: ExpandablePageView.builder(
                itemCount: filteredProductPages.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, pageIndex) {
                  final products = filteredProductPages[pageIndex];

                  if (products.isEmpty) {
                    return const Center(child: Text("Aucun produit trouvé."));
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          leading: const Icon(Icons.shopping_bag_outlined),
                          title: Text(product, style: text.titleMedium),
                          subtitle: const Text("Prix : 2 500 F CFA"),
                          trailing: IconButton(
                            icon: const Icon(Icons.add_shopping_cart),
                            onPressed: () {
                              // Ajouter au panier
                            },
                          ),
                        ),
                      );
                    },
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
