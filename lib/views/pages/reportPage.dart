import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../models/sale.dart';
import '../../models/saleData.dart';
import '../../models/user.dart';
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


  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animationController.forward();
    _loadData();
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

  // Version optimisée - Récupère tout en une seule fonction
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
      final dailyAverage = monthlyData.total / 30;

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
          this.dailyAverage = dailyAverage;

          _isLoading = false;
        });

      }
    } catch (e) {
      debugPrint("❌ Exception dans loadUserData: $e");
      if (mounted) setState(() => _isLoading = false);
    }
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
              // En-tête avec période sélectionnée
              _buildPeriodSelector(colors, text),
              const SizedBox(height: 20),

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
              _buildPerformanceMetrics(colors, text),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodSelector(ColorScheme colors, TextTheme text) {
    const periods = ['Semaine', 'Mois', 'Année'];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: periods.asMap().entries.map((entry) {
          final index = entry.key;
          final period = entry.value;
          final isSelected = selectedPeriod == index;

          return GestureDetector(
            onTap: () {
              setState(() {
                selectedPeriod = index;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? colors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                period,
                style: text.bodyMedium?.copyWith(
                  color: isSelected ? colors.onPrimary : colors.onSurfaceVariant,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
          );
        }).toList(),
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
        "icon": Icons.sell_outlined,
        "color": Colors.purple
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
        "color": Colors.green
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
            child: LineChart(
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
                      getTitlesWidget: (value, _) {
                        const days = ["Lun", "Mar", "Mer", "Jeu", "Ven", "Sam", "Dim"];
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            days[value.toInt()],
                            style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                          ),
                        );
                      },
                      interval: 1,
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
                    spots: const [
                      FlSpot(0, 3),
                      FlSpot(1, 5),
                      FlSpot(2, 4),
                      FlSpot(3, 7),
                      FlSpot(4, 6),
                      FlSpot(5, 8),
                      FlSpot(6, 5),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueChart(ColorScheme colors, TextTheme text) {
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
          Text('Comparaison avec l\'année précédente', style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                barGroups: List.generate(6, (index) {
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: (index + 1) * 2.0,
                        color: colors.primary,
                        width: 12,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(4),
                        ),
                      ),
                      BarChartRodData(
                        toY: (index + 1) * 1.5,
                        color: colors.primary.withOpacity(0.3),
                        width: 12,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(4),
                        ),
                      ),
                    ],
                  );
                }),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, _) {
                        const months = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin'];
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            months[value.toInt()],
                            style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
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
              _buildLegendItem('Cette année', colors.primary, text),
              const SizedBox(width: 20),
              _buildLegendItem('Année précédente', colors.primary.withOpacity(0.3), text),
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
    final products = [
      {"name": "Smartphone Pro", "count": 30.0, "color": Colors.blue, "revenue": "450K F"},
      {"name": "Laptop Gaming", "count": 24.0, "color": Colors.green, "revenue": "380K F"},
      {"name": "Écouteurs", "count": 20.0, "color": Colors.orange, "revenue": "120K F"},
      {"name": "Tablette", "count": 16.0, "color": Colors.purple, "revenue": "180K F"},
      {"name": "Montre", "count": 10.0, "color": Colors.teal, "revenue": "70K F"},
    ];

    final total = products.fold<double>(0, (sum, item) => sum + (item['count'] as double));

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
          Text('Analyse des Produits', style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
          Text('Top 5 des ventes', style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 200,
                  child: PieChart(
                    PieChartData(
                      sections: products.map((p) {
                        final percentage = ((p['count'] as double) / total) * 100;
                        return PieChartSectionData(
                          value: p['count'] as double,
                          title: "${percentage.toStringAsFixed(1)}%",
                          color: p['color'] as Color,
                          radius: 50,
                          titleStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        );
                      }).toList(),
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 3,
                child: Column(
                  children: products.map((p) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: p['color'] as Color,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p['name'] as String,
                                  style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                                ),
                                Text(
                                  "${p['count']} ventes • ${p['revenue']}",
                                  style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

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
  }
}