import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/product.dart';
import '../../models/recipt.dart';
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

    // Initialiser l'imprimante
    _initializePrinter();
  }

  @override
  void dispose() {
    _animationController.dispose();
    ReceiptPrinter.disconnect();
    super.dispose();
  }

  // Initialisation de l'imprimante
  Future<void> _initializePrinter() async {
    // Remplacez par l'IP de votre imprimante
    // Vous pouvez aussi sauvegarder cette IP dans SharedPreferences
    const String printerIp = '192.168.1.100'; // Changez cette IP

    final success = await ReceiptPrinter.connectPrinter(printerIp);
    if (success) {
      print('🖨️ Imprimante initialisée avec succès');
    } else {
      print('⚠️ Impossible d\'initialiser l\'imprimante');
    }
  }

  Future<void> loadUserData() async {
    if (!mounted) return;
    final userResponse = await getUserDetail();

    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        getUserDetail(),
        getTodayTotalRevenue(),
        getMonthlyTotalRevenue(),
      ]);

      final todayData = results[1] as SalesData;
      final monthlyData = results[2] as SalesData;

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
          _currentUser = user;
          todayRevenue = todayData.total;
          todaySalesCount = todayData.count;
          monthlyRevenue = monthlyData.total;
          monthlySalesCount = monthlyData.count;
          this.dailyAverage = dailyAverage;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("❌ Exception dans loadUserData: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String formatCFA(double amount) {
    return "${amount.toStringAsFixed(0)} CFA";
  }

  // Fonction principale de soumission avec impression
  Future<void> handleSaleSubmission(CartProvider cartProvider, List<dynamic> cartItems) async {
    if (cartItems.isEmpty || isSubmitting) return;

    setState(() => isSubmitting = true);
    HapticFeedback.lightImpact();

    try {
      List<Product> products = cartItems.cast<Product>();
      final success = await submitSale(products);

      if (success) {
        // Vider le panier
        cartProvider.clearCart();

        // Impression automatique du ticket
        await _printReceiptAutomatically(products);

        // Recharger les données utilisateur
        await loadUserData();

        _showSuccessNotification();
        HapticFeedback.heavyImpact();
      } else {
        _showErrorNotification();
        HapticFeedback.vibrate();
      }
    } catch (e) {
      debugPrint('❌ Erreur lors de la soumission: $e');
      _showErrorNotification();
      HapticFeedback.vibrate();
    } finally {
      setState(() => isSubmitting = false);
    }
  }

  // Fonction privée pour l'impression automatique
  Future<void> _printReceiptAutomatically(List<Product> products) async {
    try {
      final bool printed = await ReceiptPrinter.printReceipt(
        products: products,
        storeName: 'BOUTIQUE MODERNE',
        storeAddress: 'Dakar, Sénégal',
        cashierName: _currentUser?.name ?? 'Caissier',
        transactionId: 'T${DateTime.now().millisecondsSinceEpoch}',
        phoneNumber: '+221 77 123 45 67',
      );

      if (!printed) {
        _showPrintErrorNotification();
      } else {
        // Notification de succès d'impression
        _showPrintSuccessNotification();
      }
    } catch (e) {
      debugPrint('❌ Erreur lors de l\'impression: $e');
      _showPrintErrorNotification();
    }
  }

  // Méthode pour réimprimer le dernier ticket
  Future<void> reprintLastReceipt(List<Product> products) async {
    await _printReceiptAutomatically(products);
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
                      "Transaction confirmée et ticket imprimé",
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
      ),
    );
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

  void _showPrintSuccessNotification() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.print, color: Colors.white),
            const SizedBox(width: 8),
            Text("Ticket imprimé avec succès"),
          ],
        ),
        backgroundColor: Colors.blue,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showPrintErrorNotification() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.print_disabled, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text("Vente enregistrée mais erreur d'impression")),
          ],
        ),
        backgroundColor: Colors.orange,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        margin: const EdgeInsets.all(16),
        action: SnackBarAction(
          label: "Réessayer",
          textColor: Colors.white,
          onPressed: () => _initializePrinter(),
        ),
      ),
    );
  }

  void _showSystemNotification() {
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
          // Bouton pour configurer l'imprimante
          IconButton(
            onPressed: () => _showPrinterConfigDialog(),
            icon: Icon(Icons.print_rounded),
            tooltip: 'Configurer imprimante',
          ),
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
            if (cartItems.isNotEmpty) _buildCartHeader(cartItems, colors, text),
            Expanded(
              child: cartItems.isEmpty
                  ? _buildEmptyCart(colors, text)
                  : _buildCartList(cartItems, cartProvider, colors, text),
            ),
            if (cartItems.isNotEmpty) _buildCartFooter(cartItems, total, cartProvider, colors, text),
          ],
        ),
      ),
    );
  }

  // Dialog pour configurer l'imprimante
  void _showPrinterConfigDialog() {
    final TextEditingController ipController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.print_rounded, color: Colors.blue),
            const SizedBox(width: 8),
            Text('Configuration Imprimante'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ipController,
              decoration: InputDecoration(
                labelText: 'Adresse IP de l\'imprimante',
                hintText: '192.168.1.100',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Assurez-vous que l\'imprimante est connectée au réseau',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await ReceiptPrinter.connectPrinter(ipController.text);
              if (success) {
                _showPrintSuccessNotification();
              } else {
                _showPrintErrorNotification();
              }
            },
            child: Text('Connecter'),
          ),
        ],
      ),
    );
  }

  // Méthodes de construction de l'interface (conservées telles quelles)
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