import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/layout/responsive_breakpoints.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/theme/app_metrics.dart';
import '../../models/dashboard_summary.dart';
import '../../presentation/providers/offline/offline_providers.dart';
import '../../presentation/providers/providers.dart';
import '../../presentation/widgets/common/sync_status_widget.dart';
import '../../services/products_services.dart';
import '../../services/sale_service.dart';
import '../../services/user_services.dart';
import 'widgets/report/report_sections.dart';

class ReportPage extends ConsumerStatefulWidget {
  const ReportPage({super.key});

  @override
  ConsumerState<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends ConsumerState<ReportPage>
    with TickerProviderStateMixin {
  late final AnimationController _animationController;
  StreamSubscription<ConnectionStatus>? _connectivitySubscription;

  bool _isLoading = true;
  double todayRevenue = 0.0;
  int todaySalesCount = 0;
  double monthlyRevenue = 0.0;
  int monthlySalesCount = 0;

  List<double> weeklySales = [];
  List<double> monthlyRevenueData = [];
  bool isLoadingMonthly = true;
  bool isLoadingTop = true;
  List<Map<String, dynamic>> topProducts = [];

  // ─── Stock (nouveau) ─────────────────────────
  bool isLoadingStock = true;
  int totalStockCount = 0;
  int lowStockCount = 0;
  double stockValue = 0.0;

  // ─── Rentabilité (nouveau avec costPrice) ───────────
  bool isLoadingProfitability = true;
  double grossMargin = 0.0;
  double marginRate = 0.0;
  double totalRevenue = 0.0;
  double totalCost = 0.0;

  final List<Color> _top7ProductColors = const [
    Color(0xFF42A5F5),
    Color(0xFF66BB6A),
    Color(0xFFFFCA28),
    Color(0xFFEF5350),
    Color(0xFFAB47BC),
    Color(0xFF26A69A),
    Color(0xFFFFA726),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshData();
      _subscribeToConnectivityChanges();
    });
  }

  void _subscribeToConnectivityChanges() {
    final connectivityService = ref.read(connectivityServiceProvider);
    _connectivitySubscription = connectivityService.statusStream.listen((
      status,
    ) {
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      if (status == ConnectionStatus.offline) {
        messenger.showSnackBar(
          SnackBar(
            content: const Text(
              'Vous êtes hors ligne. Rafraîchissement limité.',
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: const Duration(seconds: 3),
          ),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: const Text(
              'Connexion rétablie, les données vont se synchroniser.',
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  // Data loading
  // ─────────────────────────────────────────────

  Future<void> _loadSummary() async {
    final summaryResponse = await getDashboardSummary();

    if (summaryResponse.error != null) {
      if (mounted) _navigateToLogin();
      return;
    }

    // getDashboardSummary() retourne un DashboardSummary, pas un Map
    final summary = summaryResponse.data;
    if (summary is! DashboardSummary) {
      debugPrint('❌ ReportPage._loadSummary: data is not DashboardSummary');
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    if (!mounted) return;

    setState(() {
      todayRevenue = summary.today.total;
      todaySalesCount = summary.today.count;
      monthlyRevenue = summary.monthly.total;
      monthlySalesCount = summary.monthly.count;
      _isLoading = false;
    });
  }

  Future<void> loadWeeklySalesData() async {
    final response = await getWeeklySalesSummary();
    if (!mounted) return;

    if (response.error == null) {
      final data = response.data as Map<String, dynamic>?;
      final days = (data?['days'] as List<dynamic>? ?? [])
          .map((e) => (e as num).toDouble())
          .toList();

      setState(() {
        weeklySales = days;
      });
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Erreur: ${response.error}"),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> loadMonthlyRevenueData() async {
    if (mounted) {
      setState(() => isLoadingMonthly = true);
    }

    final response = await getMonthlyRevenueSummary();
    if (!mounted) return;

    if (response.error == null) {
      final data = response.data as Map<String, dynamic>?;
      final months = (data?['revenues'] as List<dynamic>? ?? [])
          .map((e) => (e as num).toDouble())
          .toList();

      setState(() {
        monthlyRevenueData = months;
        isLoadingMonthly = false;
      });
      return;
    }

    setState(() => isLoadingMonthly = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Erreur: ${response.error}"),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> loadTopProducts() async {
    if (mounted) {
      setState(() => isLoadingTop = true);
    }

    final response = await getTopSellingProducts();
    if (!mounted) return;

    if (response.error == null && response.data is Map<String, dynamic>) {
      final dataMap = response.data as Map<String, dynamic>;
      final productsApiList = dataMap['topProducts'];

      if (productsApiList is List && productsApiList.isNotEmpty) {
        final processedProducts = <Map<String, dynamic>>[];

        for (int i = 0; i < productsApiList.length; i++) {
          final raw = productsApiList[i];
          if (raw is! Map<String, dynamic>) continue;

          final name = raw['name'] as String?;
          final quantity = (raw['quantity'] as num?)?.toInt();
          if (name == null || quantity == null) continue;

          processedProducts.add({
            'name': name,
            'quantity_sold': quantity,
            'color': _top7ProductColors[i % _top7ProductColors.length],
          });
        }

        setState(() {
          topProducts = processedProducts;
          isLoadingTop = false;
        });
        return;
      }
    }

    setState(() {
      topProducts = [];
      isLoadingTop = false;
    });
  }

  /// Charge les KPIs de stock (nouveau).
  ///
  Future<void> loadStockSummary() async {
    if (mounted) {
      setState(() => isLoadingStock = true);
    }

    try {
      final response = await getStockSummary();
      if (!mounted) return;

      if (response.error == null && response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;

        setState(() {
          totalStockCount = (data['totalProducts'] as num?)?.toInt() ?? 0;
          lowStockCount = (data['lowStockCount'] as num?)?.toInt() ?? 0;
          stockValue = (data['totalStockValue'] as num?)?.toDouble() ?? 0.0;
          isLoadingStock = false;
        });
        return;
      }
    } catch (e) {
      debugPrint('❌ ReportPage.loadStockSummary: $e');
    }

    if (mounted) {
      setState(() {
        isLoadingStock = false;
      });
    }
  }

  /// Charge les KPIs de rentabilité (nouveau avec costPrice).
  ///
  Future<void> loadProfitabilityKPIs() async {
    if (mounted) {
      setState(() => isLoadingProfitability = true);
    }

    try {
      final now = DateTime.now();
      final from = DateTime(now.year, 1, 1).toIso8601String().split('T')[0];
      final to = DateTime(now.year, 12, 31).toIso8601String().split('T')[0];

      final response = await getProfitabilityKPIs(from: from, to: to);
      if (!mounted) return;

      if (response.error == null && response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;

        setState(() {
          grossMargin = (data['grossMargin'] as num?)?.toDouble() ?? 0.0;
          marginRate = (data['marginRate'] as num?)?.toDouble() ?? 0.0;
          totalRevenue = (data['totalRevenue'] as num?)?.toDouble() ?? 0.0;
          totalCost = (data['totalCost'] as num?)?.toDouble() ?? 0.0;
          isLoadingProfitability = false;
        });
        return;
      }
    } catch (e) {
      debugPrint('❌ ReportPage.loadProfitabilityKPIs: $e');
    }

    if (mounted) {
      setState(() {
        isLoadingProfitability = false;
      });
    }
  }

  Future<void> _refreshData() async {
    final connectivityService = ref.read(connectivityServiceProvider);
    final isOnline = await connectivityService.isOnline();
    if (!mounted) return;

    if (!isOnline) {
      setState(() {
        _isLoading = false;
        isLoadingMonthly = false;
        isLoadingTop = false;
        isLoadingStock = false;
        isLoadingProfitability = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Vous êtes hors ligne. Les données locales restent affichées.',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
          duration: const Duration(seconds: 3),
        ),
      );

      await ref.read(saleProvider.notifier).loadDashboard();
      return;
    }

    if (mounted) setState(() => _isLoading = true);
    _animationController.reset();

    // Stats via Riverpod
    await ref.read(saleProvider.notifier).loadDashboard();

    await Future.wait([
      _loadSummary(),
      loadWeeklySalesData(),
      loadMonthlyRevenueData(),
      loadTopProducts(),
      loadStockSummary(),
      loadProfitabilityKPIs(),
    ]);

    if (mounted) _animationController.forward();
  }

  void _navigateToLogin() {
    navigateToLogin(context);
  }

  // ─────────────────────────────────────────────
  // Formatage
  // ─────────────────────────────────────────────

  String _formatCurrency(double amount) {
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(0)}K';
    }
    return amount.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    // ─── Statistiques ventes ────────────────────
    // 1. Ventes du jour (nombre) — suivi quotidien
    // 2. Revenu du jour (montant) — performance journalière
    // 3. Revenu mensuel — vue d'ensemble
    final salesStats = [
      ReportStatItem(
        title: "Ventes du jour",
        value: todaySalesCount.toString(),
        subtitle: todaySalesCount == 1 ? "vente" : "ventes",
        icon: Icons.receipt_long_outlined,
        color: const Color(0xFF7C4DFF),
      ),
      ReportStatItem(
        title: "Revenu du jour",
        value: "${_formatCurrency(todayRevenue)} F",
        subtitle: "aujourd'hui",
        icon: Icons.trending_up_rounded,
        color: const Color(0xFF00BFA5),
      ),
      ReportStatItem(
        title: "Revenu mensuel",
        value: "${_formatCurrency(monthlyRevenue)} F",
        subtitle: "$monthlySalesCount ventes",
        icon: Icons.calendar_month_outlined,
        color: const Color(0xFFFF6D00),
      ),
    ];

    // ─── Statistiques marges (nouveau avec costPrice) ─
    // 5. Marge brute — profit total
    // 6. Taux de marge — rentabilité en pourcentage
    final marginStats = [
      ReportStatItem(
        title: "Marge brute",
        value: "${_formatCurrency(grossMargin)} F",
        subtitle: "profit total",
        icon: Icons.account_balance_outlined,
        color: const Color(0xFF43A047),
      ),
      ReportStatItem(
        title: "Taux de marge",
        value: "${marginRate.toStringAsFixed(1)}%",
        subtitle: "rentabilité",
        icon: Icons.percent_outlined,
        color: const Color(0xFF5C6BC0),
      ),
    ];

    // ─── Statistiques stock (nouveau) ───────────
    // 5. Articles en stock — vue d'ensemble inventaire
    // 6. Stock faible — alerte réapprovisionnement
    // 7. Valeur du stock — capital immobilisé
    final stockStats = [
      ReportStatItem(
        title: "Articles en stock",
        value: totalStockCount.toString(),
        subtitle: "produits actifs",
        icon: Icons.inventory_2_outlined,
        color: const Color(0xFF43A047),
      ),
      ReportStatItem(
        title: "Stock faible",
        value: lowStockCount.toString(),
        subtitle: lowStockCount == 0 ? "tout est ok" : "à réapprovisionner",
        icon: Icons.warning_amber_rounded,
        color: lowStockCount == 0
            ? const Color(0xFF43A047)
            : const Color(0xFFE53935),
      ),
      ReportStatItem(
        title: "Valeur du stock",
        value: "${_formatCurrency(stockValue)} F",
        subtitle: "capital immobilisé",
        icon: Icons.account_balance_wallet_outlined,
        color: const Color(0xFF5C6BC0),
      ),
    ];

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text('Tableau de Bord'),
        centerTitle: true,
        backgroundColor: colors.surface,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refreshData),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final pagePadding = ResponsiveBreakpoints.pagePaddingForWidth(width);
          final maxContentWidth = ResponsiveBreakpoints.contentMaxWidth(width);
          final useSplitCharts = width >= 960;

          return RefreshIndicator(
            onRefresh: _refreshData,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: pagePadding,
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxContentWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ConnectionStatusBanner(),
                      const SizedBox(height: AppSpace.lg),
                      ReportStatsSummary(
                        items: salesStats,
                        animationController: _animationController,
                      ),
                      const SizedBox(height: AppSpace.xl),
                      Text(
                        "Rentabilité",
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: AppSpace.md),
                      ReportStatsSummary(
                        items: marginStats,
                        animationController: _animationController,
                      ),
                      const SizedBox(height: AppSpace.xl),
                      Text(
                        "Inventaire",
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: AppSpace.md),
                      ReportStatsSummary(
                        items: stockStats,
                        animationController: _animationController,
                      ),
                      const SizedBox(height: 32),
                      if (useSplitCharts)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ReportSalesChartCard(
                                weeklySales: weeklySales,
                                isLoading: _isLoading,
                              ),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              child: ReportRevenueChartCard(
                                isLoading: isLoadingMonthly,
                                monthlyRevenueData: monthlyRevenueData,
                              ),
                            ),
                          ],
                        )
                      else ...[
                        ReportSalesChartCard(
                          weeklySales: weeklySales,
                          isLoading: _isLoading,
                        ),
                        const SizedBox(height: 32),
                        ReportRevenueChartCard(
                          isLoading: isLoadingMonthly,
                          monthlyRevenueData: monthlyRevenueData,
                        ),
                      ],
                      const SizedBox(height: 32),
                      ReportProductAnalysisCard(
                        isLoading: isLoadingTop,
                        topProducts: topProducts,
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
