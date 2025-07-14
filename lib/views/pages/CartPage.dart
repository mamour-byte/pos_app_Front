import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pos_app/views/pages/ProductPage.dart';
import 'package:provider/provider.dart';
import '../../models/product.dart';
import '../../models/saleData.dart';
import '../../models/user.dart';
import '../../provider/CartProvider.dart';
import '../../services/sale_service.dart';
import '../../services/user_services.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> with TickerProviderStateMixin {
  bool isSubmitting = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  User? _currentUser;
  double todayRevenue = 0.0;
  double monthlyRevenue = 0.0;
  int todaySalesCount = 0;
  int monthlySalesCount = 0;
  double dailyAverage = 0.0;
  bool _isLoading = true;


  Future<void> loadUserData() async {
    if (!mounted) return;
    final userResponse = await getUserDetail();

    setState(() => _isLoading = true);

    try {
      // Récupération des données utilisateur et statistiques en parallèle
      final results = await Future.wait([
        getUserDetail(),
        getTodayTotalRevenue(),
        getMonthlyTotalRevenue(),
      ]);

      // final userResponse = results[0];
      final todayData = results[1] as SalesData;
      final monthlyData = results[2] as SalesData;

      // Vérification de la réponse utilisateur
      if (userResponse.error != null) {
        debugPrint("❌ Erreur getUserDetail: ${userResponse.error}");
        return;
      }

      if (userResponse.data == null) {
        debugPrint("❌ Donnée utilisateur introuvable");
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final user = userResponse.data as User;
      final dailyAverage = monthlyData.total / 30;

      if (mounted) {
        setState(() {
          // Données utilisateur
          _currentUser = user;

          // Données du jour
          todayRevenue = todayData.total;
          todaySalesCount = todayData.count;

          // Données du mois
          monthlyRevenue = monthlyData.total;
          monthlySalesCount = monthlyData.count;

          // Moyenne quotidienne
          this.dailyAverage = dailyAverage;

          _isLoading = false;
        });

        // Affichage optimisé des valeurs dans la console
        print("👤 === DONNÉES UTILISATEUR CHARGÉES ===");
        print("🧑‍💼 Utilisateur: ${user.name ?? 'N/A'}");
        print("📊 === STATISTIQUES DE VENTES ===");
        print("🌅 Aujourd'hui: $todaySalesCount ventes - ${formatCFA(todayData.total)}");
        print("📅 Ce mois: $monthlySalesCount ventes - ${formatCFA(monthlyData.total)}");
        print("📈 Moyenne quotidienne: ${formatCFA(dailyAverage)}");
        print("🎯 Performance du jour: ${todayData.total > dailyAverage ? '✅ Au-dessus' : '❌ En-dessous'} de la moyenne");
        print("📱 === INTERFACE MISE À JOUR ===");
      }
    } catch (e) {
      debugPrint("❌ Exception dans loadUserData: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

// Fonction utilitaire pour formater les montants (à ajouter dans votre classe)
  String formatCFA(double amount) {
    return "${amount.toStringAsFixed(0)} CFA";
  }

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> handleSaleSubmission(CartProvider cartProvider, List<dynamic> cartItems) async {
    if (cartItems.isEmpty || isSubmitting) return;

    setState(() => isSubmitting = true);

    HapticFeedback.lightImpact();

    try {
      List<Product> products = cartItems.cast<Product>();
      final success = await submitSale(products); // Appel à votre fonction de soumission

      if (success) {
        cartProvider.clearCart();
        _showSuccessNotification();
        HapticFeedback.heavyImpact();
      } else {
        _showErrorNotification();
        HapticFeedback.vibrate();
      }
    } catch (e) {
      _showErrorNotification();
      HapticFeedback.vibrate();
    } finally {
      setState(() => isSubmitting = false);
    }
  }

  void _showSuccessNotification() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Container(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Vente enregistrée !",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      "La transaction a été confirmée avec succès",
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        action: SnackBarAction(
          label: "Voir",
          textColor: Colors.white,
          onPressed: () {
            // Navigation vers l'historique des ventes
          },
        ),
      ),
    );

    // Notification système (optionnel)
    _showSystemNotification();
  }

  void _showErrorNotification() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Container(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Erreur de vente",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      "Impossible d'enregistrer la transaction",
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        action: SnackBarAction(
          label: "Réessayer",
          textColor: Colors.white,
          onPressed: () {
            final cartProvider = Provider.of<CartProvider>(context, listen: false);
            handleSaleSubmission(cartProvider, cartProvider.cartItems);
          },
        ),
      ),
    );
  }

  void _showSystemNotification() {
    // Ici vous pouvez ajouter une notification système
    // En utilisant le package flutter_local_notifications
    // Pour l'instant, on utilise juste un feedback système
    HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final cartProvider = Provider.of<CartProvider>(context);
    final cartItems = cartProvider.cartItems;
    final total = cartProvider.totalPrice;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: Text(
          "Mon Panier",
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (cartItems.isNotEmpty)
            IconButton(
              onPressed: () => _showClearCartDialog(cartProvider),
              icon: Icon(Icons.clear_all_rounded),
              tooltip: 'Vider le panier',
            ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Column(
          children: [
            // Header avec nombre d'articles
            if (cartItems.isNotEmpty) _buildCartHeader(cartItems, colors, text),

            // Liste des articles
            Expanded(
              child: cartItems.isEmpty
                  ? _buildEmptyCart(colors, text)
                  : _buildCartList(cartItems, cartProvider, colors, text),
            ),

            // Footer avec total et bouton de validation
            if (cartItems.isNotEmpty) _buildCartFooter(cartItems, total, cartProvider, colors, text),
          ],
        ),
      ),
    );
  }

  Widget _buildCartHeader(List<dynamic> cartItems, ColorScheme colors, TextTheme text) {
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
          Icon(
            Icons.shopping_cart_rounded,
            color: colors.primary,
            size: 24,
          ),
          const SizedBox(width: 12),
          Text(
            "${cartItems.length} article${cartItems.length > 1 ? 's' : ''} dans le panier",
            style: text.titleMedium?.copyWith(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCart(ColorScheme colors, TextTheme text) {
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

  Widget _buildCartList(List<dynamic> cartItems, CartProvider cartProvider, ColorScheme colors, TextTheme text) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: cartItems.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = cartItems[index];
        return _buildCartItem(item, index, cartProvider, colors, text);
      },
    );
  }

  Widget _buildCartItem(dynamic item, int index, CartProvider cartProvider, ColorScheme colors, TextTheme text) {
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
                    style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.currency_franc, size: 16, color: colors.primary),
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
                        icon: Icon(Icons.remove_rounded, size: 20),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          cartProvider.decreaseQuantity(index);
                        },
                        constraints: BoxConstraints(minWidth: 36, minHeight: 36),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          item.quantity.toString(),
                          style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.add_rounded, size: 20),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          cartProvider.increaseQuantity(index);
                        },
                        constraints: BoxConstraints(minWidth: 36, minHeight: 36),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                IconButton(
                  icon: Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    _showDeleteItemDialog(index, item.name, cartProvider);
                  },
                  constraints: BoxConstraints(minWidth: 36, minHeight: 36),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartFooter(List<dynamic> cartItems, double total, CartProvider cartProvider, ColorScheme colors, TextTheme text) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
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
                "Total à payer",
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
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isSubmitting ? null : () => handleSaleSubmission(cartProvider, cartItems),
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                  Text(
                    "Traitement...",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ],
              )
                  : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline_rounded, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    "Valider la vente",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteItemDialog(int index, String itemName, CartProvider cartProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 24),
            const SizedBox(width: 8),
            Text('Supprimer l\'article'),
          ],
        ),
        content: Text('Êtes-vous sûr de vouloir supprimer "$itemName" du panier ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              cartProvider.removeFromCart(index);
              Navigator.pop(context);
              HapticFeedback.mediumImpact();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Supprimer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showClearCartDialog(CartProvider cartProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.clear_all_rounded, color: Colors.red, size: 24),
            const SizedBox(width: 8),
            Text('Vider le panier'),
          ],
        ),
        content: Text('Êtes-vous sûr de vouloir vider complètement le panier ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              cartProvider.clearCart();
              Navigator.pop(context);
              HapticFeedback.heavyImpact();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Vider', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}