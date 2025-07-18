import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../models/sale.dart';
import '../../models/saleData.dart';
import '../../models/user.dart';
import '../../services/products_services.dart';
import '../../services/sale_service.dart';
import '../../services/user_services.dart';
import '../auth/login.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> with TickerProviderStateMixin {
  late AnimationController _animationController;
  int selectedPeriod = 0; // 0: Semaine, 1: Mois, 2: Année
  bool _showRevenue = true;
  User? _currentUser;
  bool _isLoading = true;
  List<Sale> _recentSales = [];
  double? _todayRevenue;
  double todayRevenue = 0.0;
  int todaySalesCount = 0;
  double monthlyRevenue = 0.0;
  int monthlySalesCount = 0;
  double dailyAverage = 0.0;
  List<double> weeklySales = [];
  List<double> monthlyRevenueData = [];
  bool isLoadingMonthly = true;
  final List<Color> _top7ProductColors = [
    const Color(0xFF42A5F5), // Bleu un peu plus clair
    const Color(0xFF66BB6A), // Vert
    const Color(0xFFFFCA28), // Ambre/Jaune
    const Color(0xFFEF5350), // Rouge
    const Color(0xFFAB47BC), // Violet
    const Color(0xFF26A69A), // Teal/Cyan
    const Color(0xFFFFA726), // Orange
  ];
  List<Map<String, dynamic>> topProducts = [];
  bool isLoadingTop = true;


  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animationController.forward();
    _loadData();
    loadWeeklySalesData();
    loadMonthlyRevenueData();
    loadTopProducts();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await Future.wait([
      loadUserData(),
      _loadSales(),
    ]);

    if (mounted) {
      _animationController.forward();
    }
  }

  Future<void> _loadSales() async {
    try {
      final sales = await fetchSales();
      if (mounted) {
        setState(() {
          _recentSales = sales;
        });
      }
    } catch (e) {
      debugPrint("Erreur lors du chargement des ventes : $e");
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

      // Vérification de la réponse utilisateur
      if (userResponse.error != null) {
        debugPrint("❌ Erreur getUserDetail: ${userResponse.error}");
        if (mounted) {
          _navigateToLogin();
        }
        return;
      }

      if (userResponse.data == null) {
        debugPrint("❌ Donnée utilisateur introuvable");
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final user = userResponse.data as User;
      final dailyAverage = monthlyData.total / monthlyData.count;

      if (mounted) {
        setState(() {
          // Données utilisateur
          _currentUser = user;


          // Données du jour
          _todayRevenue = todayData.total;
          todaySalesCount = todayData.count;

          // Données du mois
          monthlyRevenue = monthlyData.total;
          monthlySalesCount = monthlyData.count;

          // Moyenne quotidienne
          this.dailyAverage = dailyAverage as double;

          _isLoading = false;
        });

      }
    } catch (e) {
      debugPrint("❌ Exception dans loadUserData: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }
  Future<void> loadWeeklySalesData() async {
    final response = await getWeeklySalesSummary();

    if (response.error == null) {
      final data = response.data as Map<String, dynamic>?;

      final List<dynamic> days = data?['days'] ?? [];

      setState(() {
        weeklySales = days.map((e) => (e as num).toDouble()).toList();
        _isLoading = false;
      });
    } else {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur: ${response.error}")),
      );
    }
  }

  Future<void> loadMonthlyRevenueData() async {
    final response = await getMonthlyRevenueSummary();

    if (response.error == null) {
      final data = response.data as Map<String, dynamic>?;
      final List<dynamic> months = data?['revenues'] ?? [];

      setState(() {
        monthlyRevenueData = months.map((e) => (e as num).toDouble()).toList();
        isLoadingMonthly = false;
      });
    } else {
      setState(() {
        isLoadingMonthly = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur: ${response.error}")),
      );
    }
  }


  Future<void> loadTopProducts() async {
    debugPrint("➡️ loadTopProducts (7 couleurs): DÉBUT.");
    setState(() => isLoadingTop = true);

    final response = await getTopSellingProducts();

    if (!mounted) {
      debugPrint("⬅️ loadTopProducts: Widget non monté. Abandon.");
      return;
    }
    if (response.error == null && response.data != null) {
      if (response.data is Map<String, dynamic>) {
        final Map<String, dynamic> dataMap = response.data as Map<String, dynamic>;
        if (dataMap.containsKey("topProducts") && dataMap["topProducts"] is List) {
          final List<dynamic> productsApiList = dataMap["topProducts"] as List<dynamic>;

          if (productsApiList.isEmpty) {
            setState(() => { topProducts = [], isLoadingTop = false });
          } else {
            List<Map<String, dynamic>> processedProducts = [];
            for (int i = 0; i < productsApiList.length; i++) {
              var productDataFromApi = productsApiList[i];
              if (productDataFromApi is Map<String, dynamic>) {
                final String? name = productDataFromApi['name'] as String?;
                final int? quantity = (productDataFromApi['quantity'] as num?)?.toInt();

                if (name != null && quantity != null) {
                  final Color color = _top7ProductColors[i % _top7ProductColors.length];

                  processedProducts.add({
                    'name': name,
                    'quantity_sold': quantity,
                    'color': color,
                  });
                }
              }
            }
            setState(() {
              topProducts = processedProducts;
              isLoadingTop = false;
            });
          }
        } else {
          debugPrint("  ERREUR: Clé 'topProducts' introuvable ou n'est pas une liste.");
          setState(() => { topProducts = [], isLoadingTop = false });
        }
      } else {
        debugPrint("  ERREUR: response.data n'est pas une Map.");
        setState(() => { topProducts = [], isLoadingTop = false });
      }
    } else {
      debugPrint("  ERREUR API ou données null: ${response.error}");
      setState(() => { topProducts = [], isLoadingTop = false });
    }
    debugPrint("⬅️ loadTopProducts (7 couleurs): FIN. topProducts: ${topProducts.length} éléments.");
  }




  void _navigateToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }



  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text('Tableau de Bord'),
        centerTitle: true,
        backgroundColor: colors.surface,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _animationController.reset();
              _animationController.forward();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _animationController.reset();
          _animationController.forward();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Statistiques principales
              _buildEnhancedStatsSummary(colors, text),
              const SizedBox(height: 32),

              // Graphique des ventes avec tendance
              _buildSalesChart(colors, text),
              const SizedBox(height: 32),

              // Graphique des revenus avec comparaison
              _buildRevenueChart(colors, text),
              const SizedBox(height: 32),

              // Analyse des produits avec insights
              _buildProductAnalysis(colors, text),
              const SizedBox(height: 32),

              // Métriques de performance
              // _buildPerformanceMetrics(colors, text),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEnhancedStatsSummary(ColorScheme colors, TextTheme text) {
    final stats = [
      {
        "title": "Ventes/J",
        "value": todaySalesCount.toString(),
        "change": "-0.25%",
        "positive": false,
        "icon": Icons.sell_outlined,
        "color": Colors.purple
      },
      {
        "title": "Ventes/M",
        "value": monthlySalesCount.toString(),
        "change": "+2.4%",
        "positive": true,
        "icon": Icons.shopping_cart_rounded,
        "color": Colors.orange
      },
      {
        "title": "Revenus/M",
        "value": monthlyRevenue.toStringAsFixed(0),
        "change": "+1.1%",
        "positive": true,
        "icon": Icons.attach_money_outlined,
        "color": Colors.green
      },
      {
        "title": "Moyenne/J",
        "value": dailyAverage.toStringAsFixed(0),
        "change": "-1.7%",
        "positive": false,
        "icon": Icons.attach_money_outlined,
        "color": Colors.blue
      },
    ];


    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.5,
      ),
      itemCount: stats.length,
      itemBuilder: (context, index) {
        final stat = stats[index];
        return AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Transform.scale(
              scale: Tween<double>(begin: 0.8, end: 1.0)
                  .animate(CurvedAnimation(
                parent: _animationController,
                curve: Interval(index * 0.1, 1.0, curve: Curves.elasticOut),
              ))
                  .value,
              child: _buildEnhancedStatCard(stat, colors, text),
            );
          },
        );
      },
    );
  }

  Widget _buildEnhancedStatCard(Map<String, dynamic> stat, ColorScheme colors, TextTheme text) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: (stat['color'] as Color).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  stat['icon'] as IconData,
                  color: stat['color'] as Color,
                  size: 18,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: (stat['positive'] as bool ? Colors.green : Colors.red).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  stat['change'] as String,
                  style: text.bodySmall?.copyWith(
                    color: stat['positive'] as bool ? Colors.green : Colors.red,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            stat['value'] ,
            style: text.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            stat['title'] as String,
            style: text.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildSalesChart(ColorScheme colors, TextTheme text) {
    List<FlSpot> spots = [];

    if (weeklySales.isNotEmpty) {
      spots = weeklySales.asMap().entries.map((entry) {
        return FlSpot(entry.key.toDouble(), entry.value);
      }).toList();
    } else {
      spots = [];
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Évolution des Ventes', style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
                  Text('Tendance sur 7 jours', style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.trending_up, color: Colors.green),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: weeklySales.isEmpty && !_isLoading
                ? Center(
              child: _isLoading
                  ? const CircularProgressIndicator()
                  : Text(
                "Aucune donnée de vente disponible pour la semaine.",
                style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
              ),
            )
                : LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: colors.outline.withOpacity(0.1),
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        const days = ["Lun", "Mar", "Mer", "Jeu", "Ven", "Sam", "Dim"];
                        if (value.toInt() >= 0 && value.toInt() < days.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              days[value.toInt()],
                              style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          );
                        }
                        return const Text('');
                      },
                      interval: 1,
                      // reservedSize: 30, // Ajustement si nécessaire
                    ),
                  ),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    isCurved: true,
                    color: colors.primary,
                    barWidth: 3,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: colors.primary,
                          strokeWidth: 2,
                          strokeColor: colors.surface,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          colors.primary.withOpacity(0.3),
                          colors.primary.withOpacity(0.05),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    spots: spots,
                  ),
                ],
                minX: 0,
                maxX: weeklySales.isNotEmpty ? (weeklySales.length - 1).toDouble() : 6,
              ),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildRevenueChart(ColorScheme colors, TextTheme text) {
    if (isLoadingMonthly) {
      return Container(
        height: 280,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.outline.withOpacity(0.1)),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }


    if (monthlyRevenueData.isEmpty) {
      return Container(
        height: 280,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.outline.withOpacity(0.1)),
        ),
        child: Center(
          child: Text(
            "Aucune donnée de revenu mensuel disponible.",
            style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
      );
    }

    double maxY = 0;
    // Utilisation de monthlyRevenueData
    if (monthlyRevenueData.isNotEmpty) {
      maxY = monthlyRevenueData.reduce((a, b) => a > b ? a : b);
    }
    maxY = maxY * 1.1;
    if (maxY == 0) maxY = 10;

    final List<String> displayMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];


    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Revenus Mensuels', style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600)),

          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY,
                // Utilisation de monthlyRevenueData
                barGroups: monthlyRevenueData.asMap().entries.map((entry) {
                  int index = entry.key;
                  double revenueValue = entry.value;

                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: revenueValue,
                        color: colors.primary,
                        width: 16,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(4),
                        ),
                      ),
                    ],
                  );
                }).toList(),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final int index = value.toInt();
                        if (index >= 0 && index < displayMonths.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              displayMonths[index],
                              style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          );
                        }
                        return const Text('');
                      },
                      reservedSize: 30,
                      interval: 1,
                    ),
                  ),
                  leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          getTitlesWidget: (value, meta) {
                            if (value == 0 && meta.min != 0) return const Text(''); // Ne pas afficher 0 sauf si c'est le min
                            if (value == meta.max && monthlyRevenueData.isNotEmpty) return const Text('');

                            return Text('${value.toInt()}', style: text.bodySmall);
                          }
                      )
                  ),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: colors.outline.withOpacity(0.1),
                      strokeWidth: 1,
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendItem('Revenus actuels', colors.primary, text),
            ],
          ),
        ],
      ),
    );
  }




  Widget _buildLegendItem(String label, Color color, TextTheme text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: text.bodySmall),
      ],
    );
  }


  Widget _buildProductAnalysis(ColorScheme colors, TextTheme text) {
    Widget header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Analyse des Produits', style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
        Text('Top des ventes par quantité', style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
        const SizedBox(height: 16),
      ],
    );

    if (isLoadingTop) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          Container(
            height: 250,
            child: const Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }

    if (topProducts.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          Container(
            height: 100,
            child: Center(
              child: Text(
                "Aucune donnée sur les meilleurs produits disponible.",
                style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          ),
        ],
      );
    }

    double totalQuantity = topProducts.fold(0.0, (sum, item) => sum + (item['quantity_sold'] as int? ?? 0).toDouble());

    //  PieChart
    // ... dans _buildProductAnalysis ...

    List<PieChartSectionData> pieChartSections = topProducts.asMap().entries.map((entry) {
      Map<String, dynamic> product = entry.value;

      final double value = (product['quantity_sold'] as int? ?? 0).toDouble();
      final Color sectionColor = product['color'] as Color? ?? Colors.grey; // Utilise la couleur assignée

      // ... (calcul du pourcentage, etc.)

      return PieChartSectionData(
        color: sectionColor,
        value: value,
        // title: '${percentage.toStringAsFixed(0)}%',
        titleStyle: text.labelSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: Colors.white, // Assurez-vous que cela contraste bien avec vos 7 couleurs
        ),
      );
    }).toList();


    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          SizedBox(
            height: 180,
            child: PieChart(
              PieChartData(
                sections: pieChartSections,
                sectionsSpace: 2,
                centerSpaceRadius: 40,
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Légende des produits
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: topProducts.length,
            itemBuilder: (context, index) {
              final product = topProducts[index];
              final String productName = product['name'] as String? ?? 'Inconnu';
              final int quantitySold = product['quantity_sold'] as int? ?? 0;
              final Color productColor = product['color'] as Color? ?? Colors.grey;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: productColor,
                        // shape: BoxShape.rectangle, // ou .circle
                        borderRadius: BorderRadius.circular(4), // Si rectangle
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$productName ($quantitySold)',
                        style: text.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }


/*
  Widget _buildPerformanceMetrics(ColorScheme colors, TextTheme text) {
    final metrics = [
      {'title': 'Taux de conversion', 'value': '3.2%', 'target': '4.0%'},
      {'title': 'Panier moyen', 'value': '9.4K F', 'target': '10K F'},
      {'title': 'Satisfaction client', 'value': '4.6/5', 'target': '4.8/5'},
      {'title': 'Taux de retour', 'value': '2.1%', 'target': '< 2%'},
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Métriques de Performance', style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
          Text('Objectifs vs Réalisé', style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
          const SizedBox(height: 20),
          ...metrics.map((metric) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      metric['title']!,
                      style: text.bodyMedium,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      metric['value']!,
                      style: text.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.primary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Cible: ${metric['target']}',
                      style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }*/

}
