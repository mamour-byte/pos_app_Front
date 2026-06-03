import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_app/models/product.dart';
import '../../core/layout/responsive_breakpoints.dart';
import '../../core/theme/custom_loader.dart';
import '../../domain/entities/product.dart' as entity;
import '../../presentation/providers/product/product_state.dart';
import '../../presentation/providers/providers.dart';
import '../../provider/app_providers.dart';
import 'crud/add_product.dart';

class ProductPage extends ConsumerStatefulWidget {
  const ProductPage({super.key});

  @override
  ConsumerState<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends ConsumerState<ProductPage> {
  final TextEditingController _searchController = TextEditingController();

  List<entity.Product> _filteredProducts = [];
  bool _isRefreshing = false;
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    // Chargement initial via Riverpod
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(productProvider.notifier).loadProducts();
      ref.read(productCategoryProvider.notifier).loadCategories();
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _applyFilters();
  }

  void _onCategoryChanged(String? categoryId) {
    setState(() {
      _selectedCategoryId = categoryId;
    });
    _applyFilters();
  }

  void _applyFilters() {
    final query = _searchController.text.toLowerCase();
    final state = ref.read(productProvider);
    setState(() {
      _filteredProducts = state.products.where((p) {
        final matchesSearch = p.name.toLowerCase().contains(query);
        final matchesCategory =
            _selectedCategoryId == null || p.categoryId == _selectedCategoryId;
        return matchesSearch && matchesCategory;
      }).toList();
    });
  }

  Future<void> _refreshProducts() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    await ref.read(productProvider.notifier).loadProducts();
    if (mounted) setState(() => _isRefreshing = false);
  }

  void _addToCart(entity.Product product) {
    final cartProduct = Product(
      id: product.id,
      name: product.name,
      price: product.price,
      stock: product.stock,
      isActive: !product.isArchived,
      companyId: product.companyId,
      createdAt: DateTime.now(),
    );
    ref.read(cartProvider.notifier).addToCart(cartProduct);
    _showSnackBar(
      message: '${product.name} ajoute au panier',
      backgroundColor: Colors.green,
      icon: Icons.check_circle,
    );
  }

  Future<void> _deleteProduct(entity.Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 24),
            SizedBox(width: 8),
            Expanded(child: Text('Confirmer la suppression')),
          ],
        ),
        content: Text(
          'Etes-vous sur de vouloir desactiver le produit "${product.name}" ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text(
              'Supprimer',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final success = await ref
        .read(productProvider.notifier)
        .archiveProduct(product.id);
    _showSnackBar(
      message: success
          ? 'Produit desactive avec succes'
          : 'Echec de la desactivation',
      backgroundColor: success ? Colors.green : Colors.red,
      icon: success ? Icons.check_circle : Icons.error,
    );
  }

  void _showSnackBar({
    required String message,
    required Color backgroundColor,
    required IconData icon,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: Text(
          'Produits',
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _isRefreshing ? null : _refreshProducts,
            icon: _isRefreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddProduct()),
          );
          if (result == true) {
            _refreshProducts();
          }
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nouveau produit'),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 3,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final pagePadding = ResponsiveBreakpoints.pagePaddingForWidth(
            constraints.maxWidth,
          );
          final maxContentWidth = ResponsiveBreakpoints.contentMaxWidth(
            constraints.maxWidth,
          );

          return RefreshIndicator(
            onRefresh: _refreshProducts,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxContentWidth),
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        pagePadding.left,
                        8,
                        pagePadding.right,
                        16,
                      ),
                      child: _buildSearchBar(colors),
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          pagePadding.left,
                          0,
                          pagePadding.right,
                          0,
                        ),
                        child: _buildProductsView(maxContentWidth),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSearchBar(ColorScheme colors) {
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: colors.surfaceVariant.withOpacity(0.5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.outline.withOpacity(0.2)),
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Rechercher un produit...',
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: colors.onSurfaceVariant,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear_rounded,
                          color: colors.onSurfaceVariant,
                        ),
                        onPressed: _searchController.clear,
                      )
                    : null,
                filled: false,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Consumer(
          builder: (context, ref, child) {
            final categoryState = ref.watch(productCategoryProvider);
            return Container(
              decoration: BoxDecoration(
                color: colors.surfaceVariant.withOpacity(0.5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.outline.withOpacity(0.2)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedCategoryId,
                  hint: Text(
                    'Catégorie',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  icon: Icon(Icons.filter_list, color: colors.onSurfaceVariant),
                  dropdownColor: colors.surface,
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Toutes les catégories'),
                    ),
                    ...categoryState.hasData
                        ? categoryState.categories.map((category) {
                            return DropdownMenuItem(
                              value: category.id,
                              child: Text(category.name),
                            );
                          })
                        : [],
                  ],
                  onChanged: _onCategoryChanged,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildProductsView(double width) {
    final state = ref.watch(productProvider);

    if (state.isLoading) {
      return const Center(child: CustomLoader());
    }

    if (state.status == ProductStatus.error) {
      return _buildScrollableState(
        child: _buildErrorState(state.error ?? 'Erreur inconnue'),
      );
    }

    // Sync filtered list when state changes and no search active
    final products = _searchController.text.isEmpty
        ? state.products
        : _filteredProducts;

    if (products.isEmpty) {
      return _buildScrollableState(child: _buildEmptyState());
    }

    final layout = ResponsiveBreakpoints.ofWidth(width);
    if (layout == ResponsiveLayoutSize.mobile) {
      return ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) =>
            _buildProductCard(products[index], layout: layout),
      );
    }

    final crossAxisCount = layout == ResponsiveLayoutSize.tablet ? 2 : 3;
    final childAspectRatio = layout == ResponsiveLayoutSize.tablet ? 1.3 : 1.15;

    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 96),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: childAspectRatio,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) =>
          _buildProductCard(products[index], layout: layout),
    );
  }

  Widget _buildProductCard(
    entity.Product product, {
    required ResponsiveLayoutSize layout,
  }) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final isGridCard = layout != ResponsiveLayoutSize.mobile;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outline.withOpacity(0.1)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _addToCart(product),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: isGridCard
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _buildProductIcon(colors),
                        const Spacer(),
                        _buildProductMenu(product, colors),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      product.name,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 12),
                    _buildProductMeta(product, colors, text),
                    const Spacer(),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _addToCart(product),
                        icon: const Icon(Icons.add_shopping_cart_outlined),
                        label: const Text('Ajouter au panier'),
                      ),
                    ),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProductIcon(colors),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            style: text.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          _buildProductMeta(product, colors, text),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildProductMenu(product, colors),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildProductIcon(ColorScheme colors) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        Icons.shopping_bag_outlined,
        color: colors.onPrimaryContainer,
        size: 24,
      ),
    );
  }

  Widget _buildProductMeta(
    entity.Product product,
    ColorScheme colors,
    TextTheme text,
  ) {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        _ProductMetaChip(
          icon: Icons.attach_money_rounded,
          label: '${product.price.toStringAsFixed(0)} F CFA',
          color: colors.primary,
          textStyle: text.bodyMedium?.copyWith(
            color: colors.primary,
            fontWeight: FontWeight.w500,
          ),
        ),
        _ProductMetaChip(
          icon: Icons.inventory_2_outlined,
          label: 'Stock: ${product.stock}',
          color: colors.onSurfaceVariant,
          textStyle: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _buildProductMenu(entity.Product product, ColorScheme colors) {
    return PopupMenuButton<String>(
      onSelected: (value) async {
        if (value == 'edit') {
          _showEditProductDialog(product);
        } else if (value == 'delete') {
          await _deleteProduct(product);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 20),
              SizedBox(width: 12),
              Text('Modifier'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outline, size: 20, color: Colors.red),
              SizedBox(width: 12),
              Text('Supprimer', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
      ],
      icon: Icon(Icons.more_vert_rounded, color: colors.onSurfaceVariant),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Widget _buildScrollableState({required Widget child}) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [SizedBox(height: 420, child: Center(child: child))],
    );
  }

  Widget _buildEmptyState() {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.shopping_bag_outlined,
          size: 64,
          color: colors.onSurfaceVariant.withOpacity(0.5),
        ),
        const SizedBox(height: 16),
        Text(
          'Aucun produit trouve',
          style: text.titleMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        Text(
          'Ajoutez des produits pour commencer',
          style: text.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant.withOpacity(0.7),
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildErrorState(String error) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.error_outline, size: 64, color: colors.error),
        const SizedBox(height: 16),
        Text(
          'Erreur de chargement',
          style: text.titleMedium?.copyWith(color: colors.error),
        ),
        const SizedBox(height: 8),
        Text(
          error,
          style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _refreshProducts,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Reessayer'),
        ),
      ],
    );
  }

  void _showEditProductDialog(entity.Product product) {
    final nameController = TextEditingController(text: product.name);
    final priceController = TextEditingController(
      text: product.price.toString(),
    );
    final stockController = TextEditingController(
      text: product.stock.toString(),
    );

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: const [
              Icon(Icons.edit_outlined, size: 24),
              SizedBox(width: 8),
              Expanded(child: Text('Modifier le produit')),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Nom du produit',
                      prefixIcon: const Icon(Icons.shopping_bag_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: priceController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Prix (F CFA)',
                      prefixIcon: const Icon(Icons.attach_money_rounded),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: stockController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Stock',
                      prefixIcon: const Icon(Icons.inventory_2_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                final updatedProduct = product.copyWith(
                  name: nameController.text.trim(),
                  price: double.tryParse(priceController.text) ?? product.price,
                  stock: int.tryParse(stockController.text) ?? product.stock,
                );

                final success = await ref
                    .read(productProvider.notifier)
                    .updateProduct(updatedProduct);
                if (!mounted || !dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                _showSnackBar(
                  message: success
                      ? 'Produit mis a jour avec succes'
                      : 'Erreur lors de la mise a jour',
                  backgroundColor: success ? Colors.green : Colors.red,
                  icon: success ? Icons.check_circle : Icons.error,
                );
              },
              child: const Text('Enregistrer'),
            ),
          ],
        );
      },
    );
  }
}

class _ProductMetaChip extends StatelessWidget {
  const _ProductMetaChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.textStyle,
  });

  final IconData icon;
  final String label;
  final Color color;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(label, style: textStyle),
      ],
    );
  }
}
