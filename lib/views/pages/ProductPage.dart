import 'package:flow/domain/entities/product_category.dart' as cat_entity;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flow/models/product.dart' as model;
import '../../core/database/app_database.dart';
import '../../core/layout/responsive_breakpoints.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/custom_loader.dart';
import '../../domain/entities/product.dart' as entity;
import '../../presentation/providers/providers.dart';
import '../../presentation/providers/offline/offline_providers.dart';
import '../../presentation/providers/permissions/permissions_provider.dart';
import '../../widgets/app_state_view.dart';
import 'crud/add_product.dart';

class ProductPage extends ConsumerStatefulWidget {
  const ProductPage({super.key});

  @override
  ConsumerState<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends ConsumerState<ProductPage> {
  final TextEditingController _searchController = TextEditingController();

  List<entity.Product> _filteredProducts = [];
  List<cat_entity.ProductCategory> _categories = [];
  bool _isRefreshing = false;
  String? _selectedCategoryId;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    // Chargement initial depuis la base locale
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProductsFromDB();
      _loadCategoriesFromDB();
    });
  }

  Future<void> _loadProductsFromDB() async {
    try {
      final db = ref.read(appDatabaseProvider);
      final products = await db.getActiveProducts(
        categoryId: _selectedCategoryId,
      );

      // Récupérer les stocks pour chaque produit
      final currentUser = ref.read(authProvider).user;
      final branchId = currentUser?.branchId;

      final productsWithStock = await Future.wait(
        products.map((p) async {
          final stockValue = branchId != null
              ? await db.getStock(p.id, branchId)
              : 0;

          return entity.Product(
            id: p.id,
            name: p.name,
            price: p.price,
            stock: stockValue,
            companyId: '', // Information manquante en local
            trackStock: p.trackStock,
            categoryId: p.categoryId,
            categoryName: p.categoryName,
            isArchived: !p.isActive,
          );
        }),
      );

      if (!mounted) return;
      setState(() {
        _filteredProducts = productsWithStock;
        _loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadError = e.toString());
    }
  }

  Future<void> _loadCategoriesFromDB() async {
    final db = ref.read(appDatabaseProvider);
    final categories = await db.watchCategories().first;
    setState(() {
      _categories = categories
          .map(
            (c) => cat_entity.ProductCategory(
              id: c.id,
              name: c.name,
              companyId: '',
            ),
          )
          .toList();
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
    _loadProductsFromDB();
  }

  void _applyFilters() {
    if (_loadError != null) return;
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredProducts = _filteredProducts.where((p) {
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

    // Tenter de rafraîchir depuis le serveur si connecté
    final connectivityService = ref.read(connectivityServiceProvider);
    if (await connectivityService.isOnline()) {
      try {
        await ref.read(syncServiceProvider).refreshAll();
      } catch (e) {
        // Erreur de refresh - continuer avec le cache local
        print('Erreur lors du refresh: $e');
      }
    }

    // Recharger depuis la base locale
    await _loadProductsFromDB();

    if (mounted) setState(() => _isRefreshing = false);
  }

  void _addToCart(entity.Product product) {
    if (product.trackStock && product.stock <= 0) {
      _showSnackBar(
        message: 'Ce produit est épuisé et ne peut pas être ajouté au panier',
        backgroundColor: Colors.red,
        icon: Icons.block,
      );
      return;
    }

    final cartProduct = model.Product(
      id: product.id,
      name: product.name,
      price: product.price,
      stock: product.stock,
      isActive: !product.isArchived,
      companyId: product.companyId,
      trackStock: product.trackStock,
      createdAt: product.createdAt ?? DateTime.now(),
    );
    ref.read(cartProvider.notifier).addToCart(cartProduct);
    _showSnackBar(
      message: '${product.name} ajouté au panier',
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

    // Pour l'instant, on ne permet pas la suppression offline
    // Il faut être connecté pour archiver un produit
    final connectivityService = ref.read(connectivityServiceProvider);
    if (await connectivityService.isOnline()) {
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
      if (success) await _loadProductsFromDB();
    } else {
      _showSnackBar(
        message: 'Connexion requise pour désactiver un produit',
        backgroundColor: Colors.orange,
        icon: Icons.cloud_off,
      );
    }
  }

  void _showSnackBar({
    required String message,
    required Color backgroundColor,
    required IconData icon,
  }) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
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
    final canManageProducts = ref.watch(
      hasPermissionProvider('products.manage'),
    );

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
      floatingActionButton: canManageProducts
          ? FloatingActionButton.extended(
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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 3,
            )
          : null,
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
              borderRadius: BorderRadius.circular(AppRadius.lg),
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
                  horizontal: AppSpace.lg,
                  vertical: AppSpace.md + 2,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.md),
        Container(
          constraints: const BoxConstraints(
            minHeight: AppTapTarget.comfortable,
          ),
          decoration: BoxDecoration(
            color: colors.surfaceVariant.withOpacity(0.5),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: colors.outline.withOpacity(0.2)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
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
                ..._categories.map((category) {
                  return DropdownMenuItem(
                    value: category.id,
                    child: Text(category.name),
                  );
                }),
              ],
              onChanged: _onCategoryChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProductsView(double width) {
    if (_isRefreshing) {
      return const Center(child: CustomLoader());
    }

    if (_loadError != null) {
      return _buildScrollableState(child: _buildErrorState(_loadError!));
    }

    // Use filtered products from local database
    final products = _filteredProducts;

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
                        onPressed: (product.trackStock && product.stock <= 0)
                            ? null
                            : () => _addToCart(product),
                        icon: const Icon(Icons.add_shopping_cart_outlined),
                        label: Text(
                          product.trackStock && product.stock <= 0
                              ? 'Épuisé'
                              : 'Ajouter au panier',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              product.trackStock && product.stock <= 0
                              ? colors.surfaceVariant
                              : null,
                        ),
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
        if (product.trackStock) ...[
          if (product.stock <= 0)
            _ProductMetaChip(
              icon: Icons.block,
              label: 'Épuisé',
              color: colors.error,
              textStyle: text.bodyMedium?.copyWith(
                color: colors.error,
                fontWeight: FontWeight.w600,
              ),
            )
          else if (product.stock < 5)
            _ProductMetaChip(
              icon: Icons.warning_amber_rounded,
              label: 'Stock faible (${product.stock})',
              color: Colors.orange,
              textStyle: text.bodyMedium?.copyWith(
                color: Colors.orange,
                fontWeight: FontWeight.w500,
              ),
            )
          else
            _ProductMetaChip(
              icon: Icons.inventory_2_outlined,
              label: '${product.stock} en stock',
              color: colors.onSurfaceVariant,
              textStyle: text.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildProductMenu(entity.Product product, ColorScheme colors) {
    final canManage = ref.watch(hasPermissionProvider('products.manage'));
    // Si l'utilisateur ne peut pas gérer, ne pas afficher le menu
    if (!canManage) return const SizedBox.shrink();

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
    final hasFilters =
        _searchController.text.trim().isNotEmpty || _selectedCategoryId != null;

    return AppEmptyState(
      title: hasFilters
          ? 'Aucun produit ne correspond'
          : 'Aucun produit trouvé',
      message: hasFilters
          ? 'Modifiez votre recherche ou votre catégorie pour élargir les résultats.'
          : 'Ajoutez des produits pour commencer à vendre.',
      icon: Icons.shopping_bag_outlined,
      actionLabel: hasFilters ? 'Réinitialiser les filtres' : null,
      onAction: hasFilters ? _resetFilters : null,
    );
  }

  Widget _buildErrorState(String error) {
    return AppErrorState(
      title: 'Erreur de chargement',
      message: 'Impossible de lire les produits localement : $error',
      onRetry: _refreshProducts,
    );
  }

  void _resetFilters() {
    _searchController.clear();
    _onCategoryChanged(null);
  }

  void _showEditProductDialog(entity.Product product) {
    final nameController = TextEditingController(text: product.name);
    final priceController = TextEditingController(
      text: product.price.toString(),
    );
    final stockController = TextEditingController(
      text: product.stock.toString(),
    );
    String? selectedCategoryId = product.categoryId;
    bool trackStock = product.trackStock;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final colors = Theme.of(dialogContext).colorScheme;
        return StatefulBuilder(
          builder: (context, setDialogState) {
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
                      SwitchListTile(
                        title: const Text('Suivre le stock'),
                        subtitle: const Text(
                          'Activer le suivi des stocks pour ce produit',
                        ),
                        value: trackStock,
                        onChanged: (value) {
                          setDialogState(() {
                            trackStock = value;
                            if (!value) {
                              stockController.clear();
                            }
                          });
                        },
                        contentPadding: EdgeInsets.zero,
                      ),
                      if (trackStock) ...[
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
                      const SizedBox(height: 16),
                      Consumer(
                        builder: (context, ref, child) {
                          final categoryState = ref.watch(
                            productCategoryProvider,
                          );
                          return Container(
                            decoration: BoxDecoration(
                              color: colors.surfaceVariant.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: colors.outline.withOpacity(0.2),
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: selectedCategoryId,
                                hint: Text(
                                  'Catégorie',
                                  style: TextStyle(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                                isExpanded: true,
                                dropdownColor: colors.surface,
                                items: [
                                  const DropdownMenuItem(
                                    value: null,
                                    child: Text('Aucune catégorie'),
                                  ),
                                  ...categoryState.hasData
                                      ? categoryState.categories.map((
                                          category,
                                        ) {
                                          return DropdownMenuItem(
                                            value: category.id,
                                            child: Text(category.name),
                                          );
                                        })
                                      : [],
                                ],
                                onChanged: (value) {
                                  selectedCategoryId = value;
                                },
                              ),
                            ),
                          );
                        },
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
                      price:
                          double.tryParse(priceController.text) ??
                          product.price,
                      stock: trackStock
                          ? (int.tryParse(stockController.text) ??
                                product.stock)
                          : product.stock,
                      categoryId: selectedCategoryId,
                      trackStock: trackStock,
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
