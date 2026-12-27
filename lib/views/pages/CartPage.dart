import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/product.dart';
import '../../models/recipt.dart';
import '../../models/user.dart';
import '../../domain/entities/sale.dart';
import '../../presentation/providers/providers.dart';
import '../../presentation/providers/offline/offline_providers.dart';
import '../../presentation/providers/permissions/permissions_provider.dart';
import '../../services/user_services.dart';
import '../../data/repositories/settings_repository.dart';
import 'widgets/cart/cart_sections.dart';

class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key});

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage>
    with TickerProviderStateMixin {
  bool isSubmitting = false;
  String _selectedPaymentMethod = 'CASH';
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  User? _currentUser;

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
    _loadCurrentUser();
    _initializePrinter();
  }

  @override
  void dispose() {
    _animationController.dispose();
    ReceiptPrinter.disconnect();
    super.dispose();
  }

  Future<void> _initializePrinter() async {
    final ip = await SettingsRepository().getPrinterIp() ?? '192.168.1.100';
    await ReceiptPrinter.connectPrinter(ip);
  }

  Future<void> _loadCurrentUser() async {
    final response = await getUserDetail();
    if (!mounted) return;

    final user = response.data;
    if (response.error == null && user is User) {
      setState(() {
        _currentUser = user;
      });
    }
  }

  Future<User?> _fetchCurrentUserForReceipt() async {
    if (_currentUser != null) return _currentUser;

    final response = await getUserDetail();
    final user = response.data;
    if (response.error == null && user is User) {
      if (mounted) {
        setState(() {
          _currentUser = user;
        });
      }
      return user;
    }

    return _currentUser;
  }

  Future<void> handleSaleSubmission(
    List<dynamic> cartItems,
    String paymentMethod,
  ) async {
    if (cartItems.isEmpty || isSubmitting) return;

    // Vérifier la permission de créer une vente
    final canCreateSale = ref.read(hasPermissionProvider('sales.create'));
    if (!canCreateSale) {
      _showErrorNotification(
        'Permission refusée : vous ne pouvez pas créer de ventes.',
      );
      return;
    }

    setState(() => isSubmitting = true);
    HapticFeedback.lightImpact();

    try {
      final products = cartItems
          .whereType<Product>()
          .map(
            (item) => Product(
              id: item.id,
              name: item.name,
              price: item.price,
              stock: item.stock,
              isActive: item.isActive,
              companyId: item.companyId,
              trackStock: item.trackStock,
              createdAt: item.createdAt,
              quantity: item.quantity,
            ),
          )
          .toList();

      final saleItems = products
          .map(
            (p) =>
                SaleItem(productId: p.id, quantity: p.quantity, price: p.price),
          )
          .toList();

      final connectivityService = ref.read(connectivityServiceProvider);

      // Récupérer l'utilisateur courant depuis authProvider
      final currentUser = ref.read(authProvider).user;

      if (currentUser == null || currentUser.branchId == null) {
        _showErrorNotification('Erreur: utilisateur ou boutique non configuré');
        return;
      }

      final sale = await ref
          .read(saleProvider.notifier)
          .createSale(
            items: saleItems,
            paymentMethod: paymentMethod,
            branchId: currentUser.branchId,
          );

      if (sale == null) {
        final error =
            ref.read(saleProvider).error ??
            "Échec de l'enregistrement de la vente";
        throw Exception(error);
      }

      if (!mounted) return;

      final printed = await _printReceiptAutomatically(products);
      if (!mounted) return;

      ref.read(cartProvider.notifier).clearCart();

      if (printed) {
        final isOnline = await connectivityService.isOnline();
        _showSuccessNotification(
          isOnline
              ? 'Vente enregistrée et synchronisée'
              : 'Vente enregistrée hors-ligne',
        );
        HapticFeedback.heavyImpact();
      } else {
        _showPrintErrorNotification();
        HapticFeedback.mediumImpact();
      }
    } catch (e) {
      debugPrint("Erreur lors de la soumission: $e");
      if (mounted) {
        _showErrorNotification(e.toString());
      }
      HapticFeedback.vibrate();
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  Future<bool> _printReceiptAutomatically(List<Product> products) async {
    if (products.isEmpty) return false;

    final user = await _fetchCurrentUserForReceipt();
    final company = user?.company;

    final storeName = (company?.name?.trim().isNotEmpty ?? false)
        ? company!.name!.trim()
        : 'POS App';
    final storeAddress = (company?.address?.trim().isNotEmpty ?? false)
        ? company!.address!.trim()
        : 'Adresse non renseignee';
    final cashierName = (user?.name?.trim().isNotEmpty ?? false)
        ? user!.name!.trim()
        : 'Caissier';

    try {
      return await ReceiptPrinter.printReceipt(
        products: products,
        storeName: storeName,
        storeAddress: storeAddress,
        cashierName: cashierName,
        phoneNumber: company?.phone,
      );
    } catch (e) {
      debugPrint("Erreur lors de l'impression: $e");
      return false;
    }
  }

  Future<void> reprintLastReceipt(List<Product> products) async {
    final printed = await _printReceiptAutomatically(products);
    if (!mounted) return;

    if (printed) {
      _showPrintSuccessNotification();
    } else {
      _showPrintErrorNotification();
    }
  }

  void _showSuccessNotification([String message = 'Vente réussie']) {
    ScaffoldMessenger.of(context).clearSnackBars();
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
                      message,
                      style: const TextStyle(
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
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
    _showSystemNotification();
  }

  void _showErrorNotification([String message = 'Erreur lors de la vente']) {
    ScaffoldMessenger.of(context).clearSnackBars();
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
                    const Text(
                      "Erreur de vente",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      message,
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
            final cartItems = ref.read(cartProvider);
            handleSaleSubmission(cartItems, _selectedPaymentMethod);
          },
        ),
      ),
    );
  }

  void _showPrintSuccessNotification() {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.print, color: Colors.white),
            SizedBox(width: 8),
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
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.print_disabled, color: Colors.white),
            SizedBox(width: 8),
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
    final cartItemsList = ref.watch(cartProvider);
    final cartItems = cartItemsList.cast<Product>();
    final total = ref.watch(cartProvider.notifier).totalPrice;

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
              onPressed: () => _showClearCartDialog(),
              icon: Icon(Icons.clear_all_rounded),
              tooltip: 'Vider le panier',
            ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Column(
          children: [
            if (cartItems.isNotEmpty)
              CartHeaderSection(itemCount: cartItems.length),
            Expanded(
              child: cartItems.isEmpty
                  ? const EmptyCartState()
                  : CartListSection(
                      items: cartItems,
                      onDecrease: (index) {
                        HapticFeedback.lightImpact();
                        ref.read(cartProvider.notifier).decreaseQuantity(index);
                      },
                      onIncrease: (index) {
                        HapticFeedback.lightImpact();
                        ref.read(cartProvider.notifier).increaseQuantity(index);
                      },
                      onDelete: (index) {
                        HapticFeedback.mediumImpact();
                        _showDeleteItemDialog(index, cartItems[index].name);
                      },
                    ),
            ),
            if (cartItems.isNotEmpty)
              CartFooterSection(
                total: total,
                isSubmitting: isSubmitting,
                selectedPaymentMethod: _selectedPaymentMethod,
                onPaymentMethodChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedPaymentMethod = value);
                  }
                },
                onSubmit: () =>
                    handleSaleSubmission(cartItems, _selectedPaymentMethod),
              ),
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
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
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
              final ipAddress = ipController.text;

              Navigator.pop(context);
              await SettingsRepository().setPrinterIp(ipAddress);

              final success = await ReceiptPrinter.connectPrinter(ipAddress);

              // VÉRIFIER SI LE WIDGET EST TOUJOURS LÀ AVANT D'UTILISER LE CONTEXT
              if (!mounted) return;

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
  void _showDeleteItemDialog(int index, String itemName) {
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
        content: Text(
          'Êtes-vous sûr de vouloir supprimer "$itemName" du panier ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              ref.read(cartProvider.notifier).removeFromCart(index);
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

  void _showClearCartDialog() {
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
        content: Text(
          'Êtes-vous sûr de vouloir vider complètement le panier ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              ref.read(cartProvider.notifier).clearCart();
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
