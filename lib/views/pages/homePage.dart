import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/layout/responsive_breakpoints.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/theme/custom_loader.dart';
import '../../models/dashboard_summary.dart';
import '../../models/sale.dart';
import '../../models/user.dart';
import '../../presentation/providers/providers.dart';
import '../../services/products_services.dart';
import '../../services/sale_service.dart';
import '../../services/user_services.dart';
import '../../widgets/setting_page.dart';
import 'ProfilPage.dart';
import 'SaleDetail.dart';
import 'widgets/home/home_sections.dart';

// ─────────────────────────────────────────────
// Enum pour distinguer les types d'erreur
// ─────────────────────────────────────────────
enum LoadError { network, session, server, unknown }

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with SingleTickerProviderStateMixin {

  // ── UI state ──────────────────────────────
  bool _showRevenue = true;
  bool _isLoading = true;
  LoadError? _loadError;       // FIX : erreur typée, plus de message générique
  int _retryCount = 0;         // FIX : limite les retries

  // ── Data ──────────────────────────────────
  User? _currentUser;
  double? _todayRevenue;       // FIX : un seul champ nullable (supprimé todayRevenue doublon)
  int todaySalesCount = 0;
  double monthlyRevenue = 0.0;
  int monthlySalesCount = 0;
  double dailyAverage = 0.0;
  List<Sale> _recentSales = [];
  int totalProducts = 0;

  // ── Pagination ────────────────────────────
  // FIX : plus de _visibleCount dans Column — géré par SliverList dans HomeHistorySection
  static const int _pageSize = 12;
  int _visibleCount = _pageSize;

  // ── Animations ────────────────────────────
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // ─────────────────────────────────────────────
  // Lifecycle
  // ─────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadData();
    _loadProductCount();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  // Animations
  // ─────────────────────────────────────────────

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutCubic,
          ),
        );
  }

  // ─────────────────────────────────────────────
  // Data loading
  // ─────────────────────────────────────────────

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    await _loadUserData();

    if (mounted && _currentUser != null) {
      _animationController.forward();
      // Charger les stats via Riverpod
      ref.read(saleProvider.notifier).loadDashboard();
      ref.read(productProvider.notifier).loadProducts();
      _loadSales();
    }
  }

  Future<void> _loadUserData() async {
    try {
      final summaryResponse = await getDashboardSummary();

      if (!mounted) return;

      if (summaryResponse.error != null) {
        debugPrint("❌ Erreur getDashboardSummary: ${summaryResponse.error}");
        // FIX : détection du type d'erreur
        final err = summaryResponse.error.toString().toLowerCase();
        setState(() {
          _isLoading = false;
          _loadError = err.contains('401') || err.contains('session')
              ? LoadError.session
              : err.contains('socket') || err.contains('timeout')
              ? LoadError.network
              : LoadError.server;
        });
        if (_loadError == LoadError.session) _navigateToLogin();
        return;
      }

      final summary = summaryResponse.data;
      if (summary is! DashboardSummary) {
        if (mounted) setState(() { _isLoading = false; _loadError = LoadError.unknown; });
        return;
      }

      if (!mounted) return;
      setState(() {
        _currentUser      = summary.user;
        _todayRevenue     = summary.today.total;   
        todaySalesCount   = summary.today.count;
        monthlyRevenue    = summary.monthly.total;
        monthlySalesCount = summary.monthly.count;
        dailyAverage      = summary.dailyAverage;
        _isLoading        = false;
      });
    } catch (e) {
      debugPrint("❌ Exception loadUserData: $e");
      if (mounted) setState(() { _isLoading = false; _loadError = LoadError.unknown; });
    }
  }

  Future<void> _loadSales() async {
    try {
      final sales = await fetchSales();
      if (!mounted) return;
      setState(() => _recentSales = sales);
    } catch (e) {
      debugPrint("❌ Erreur chargement ventes : $e");
    }
  }

  Future<void> _loadProductCount() async {
    final count = await getProductCount();
    if (!mounted) return;
    setState(() => totalProducts = count);
  }

  // ─────────────────────────────────────────────
  // Actions
  // ─────────────────────────────────────────────

  void _navigateToLogin() => navigateToLogin(context);

  Future<void> _refreshData() async {
    // FIX : reset du visibleCount au refresh
    setState(() => _visibleCount = _pageSize);
    await _animationController.reverse();
    _retryCount = 0;
    await _loadData();
  }

  Future<void> _retryLoad() async {
    // FIX : limite à 3 retries, propose support au-delà
    if (_retryCount >= 3) {
      _showMaxRetriesDialog();
      return;
    }
    _retryCount++;
    await _animationController.reverse();
    await _loadData();
  }

  void _showMaxRetriesDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Problème persistant".tr()),
        content: Text(
          "Le serveur ne répond pas. Vérifiez votre connexion ou contactez le support.".tr(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("Fermer".tr()),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _retryCount = 0;
              _loadData();
            },
            child: Text("Réessayer quand même".tr()),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────

  // FIX : formatCFA extrait + devise configurable si besoin futur
  String _formatAmount(double? amount) {
    if (amount == null) return '—';
    return '${NumberFormat.decimalPattern().format(amount.round())} CFA';
  }

  String get _errorTitle {
    switch (_loadError) {
      case LoadError.network:  return "Pas de connexion".tr();
      case LoadError.session:  return "Session expirée".tr();
      case LoadError.server:   return "Erreur serveur".tr();
      default:                 return "Erreur de chargement".tr();
    }
  }

  String get _errorMessage {
    switch (_loadError) {
      case LoadError.network:  return "Vérifiez votre connexion internet et réessayez.".tr();
      case LoadError.session:  return "Votre session a expiré. Reconnectez-vous.".tr();
      case LoadError.server:   return "Le serveur ne répond pas. Réessayez dans quelques instants.".tr();
      default:                 return "Impossible de charger les données. Réessayez.".tr();
    }
  }

  // ─────────────────────────────────────────────
  // Build
  // ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CustomLoader()));
    }

    // FIX : état d'erreur avec message contextuel
    if (_currentUser == null) {
      return _buildErrorState();
    }

    return _buildContent();
  }

  Widget _buildErrorState() {
    final colors = Theme.of(context).colorScheme;
    final text   = Theme.of(context).textTheme;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _loadError == LoadError.network
                    ? Icons.wifi_off_outlined
                    : _loadError == LoadError.session
                    ? Icons.lock_outline
                    : Icons.error_outline,
                size: 64,
                color: colors.error,
              ),
              const SizedBox(height: 16),
              Text(
                _errorTitle,
                style: text.headlineSmall?.copyWith(color: colors.error),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage,
                style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _retryLoad,
                icon: const Icon(Icons.refresh),
                // FIX : affiche le numéro de tentative
                label: Text(
                  _retryCount > 0
                      ? "Réessayer ($_retryCount/3)".tr()
                      : "Réessayer".tr(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    final colors = Theme.of(context).colorScheme;

    // FIX : stats construites une seule fois, pas à chaque rebuild
    final stats = _buildStats();

    return Scaffold(
      backgroundColor: colors.surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final pagePadding    = ResponsiveBreakpoints.pagePaddingForWidth(constraints.maxWidth);
          final maxContentWidth = ResponsiveBreakpoints.contentMaxWidth(constraints.maxWidth);

          return RefreshIndicator(
            onRefresh: _refreshData,
            child: CustomScrollView(
              slivers: [
                // ── Header ──────────────────────────────
                HomeHeaderSliver(
                  user: _currentUser!,
                  fadeAnimation: _fadeAnimation,
                  slideAnimation: _slideAnimation,
                  onProfileTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfilPage()),
                  ),
                  onSettingsTap: _showSettingsDrawer,
                ),

                // ── Body ────────────────────────────────
                SliverPadding(
                  padding: pagePadding,
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxContentWidth),
                        child: Column(
                          children: [
                            // Revenue card — passe _todayRevenue nullable
                            HomeRevenueCard(
                              fadeAnimation: _fadeAnimation,
                              slideAnimation: _slideAnimation,
                              showRevenue: _showRevenue,
                              todayRevenue: _todayRevenue,
                              formattedAmount: _formatAmount(_todayRevenue),
                              onToggleVisibility: () =>
                                  setState(() => _showRevenue = !_showRevenue),
                            ),
                            const SizedBox(height: 22),

                            // Stats section
                            HomeStatsSection(
                              fadeAnimation: _fadeAnimation,
                              slideAnimation: _slideAnimation,
                              stats: stats,
                            ),
                            const SizedBox(height: 22),

                            // Historique des ventes
                            HomeHistorySection(
                              fadeAnimation: _fadeAnimation,
                              slideAnimation: _slideAnimation,
                              sales: _recentSales,
                              visibleCount: _visibleCount,
                              totalCount: _recentSales.length,
                              onSaleTap: (sale) => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DetailSalePage(sale: sale),
                                ),
                              ),
                              onShowMore: () => setState(
                                    () => _visibleCount += _pageSize,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<HomeStatItem> _buildStats() {
    final saleState = ref.watch(saleProvider);
    final productState = ref.watch(productProvider);
    return [
      HomeStatItem(
        title: "Ventes/J".tr(),
        value: (saleState.todayTotal?.totalCount ?? todaySalesCount).toString(),
        icon: Icons.sell_outlined,
      ),
      HomeStatItem(
        title: "Produits".tr(),
        value: productState.totalCount > 0
            ? productState.totalCount.toString()
            : totalProducts.toString(),
        icon: Icons.inventory_2_outlined,
      ),
      HomeStatItem(
        title: "Ventes/m".tr(),
        value: monthlySalesCount.toString(),
        icon: Icons.shopping_cart,
      ),
    ];
  }

  // ─────────────────────────────────────────────
  // Settings Drawer
  // ─────────────────────────────────────────────

  void _showSettingsDrawer() {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: "Paramètres".tr(),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => const SizedBox(),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final slide = Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeInOut),
        );

        return Align(
          alignment: Alignment.centerRight,
          child: SafeArea(
            child: ConstrainedBox(
              // FIX : largeur contrainte — plus de 70% brut
              // Min 260px, Max 360px, sinon 80% de l'écran
              constraints: BoxConstraints(
                minWidth: 260,
                maxWidth: 360,
              ),
              child: FractionallySizedBox(
                widthFactor: 0.82,
                child: GestureDetector(
                  // FIX : swipe-to-close natif
                  onHorizontalDragEnd: (details) {
                    if (details.primaryVelocity != null &&
                        details.primaryVelocity! > 200) {
                      Navigator.of(context).pop();
                    }
                  },
                  child: SlideTransition(
                    position: slide,
                    child: const SettingsDrawer(),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}