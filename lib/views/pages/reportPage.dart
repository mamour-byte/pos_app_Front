import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class ReportPage extends StatelessWidget {
  const ReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapports'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            Text("Statistiques globales", style: text.titleMedium),
            const SizedBox(height: 12),
            _buildStatsSummary(colors, text),

            const SizedBox(height: 24),
            Text("Ventes de la semaine", style: text.titleMedium),
            const SizedBox(height: 12),
            _buildLineChart(colors),

            const SizedBox(height: 24),
            Text("Revenus mensuels", style: text.titleMedium),
            const SizedBox(height: 12),
            _buildBarChart(colors),

            const SizedBox(height: 24),
            Text("Produits les plus vendus", style: text.titleMedium),
            const SizedBox(height: 12),
            _buildPieChart(colors),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsSummary(ColorScheme colors, TextTheme text) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _statCard("Ventes", "128", Icons.sell, colors, text),
        _statCard("Revenus", "1.2M F", Icons.attach_money, colors, text),
        _statCard("Clients", "64", Icons.people, colors, text),
      ],
    );
  }

  Widget _statCard(String title, String value, IconData icon, ColorScheme colors, TextTheme text) {
    return Container(
      width: 100,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: colors.shadow.withOpacity(0.05), blurRadius: 6)],
      ),
      child: Column(
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(height: 8),
          Text(value, style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          Text(title, style: text.bodySmall),
        ],
      ),
    );
  }

  Widget _buildLineChart(ColorScheme colors) {
    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(show: false),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, _) {
                  const days = ["Lun", "Mar", "Mer", "Jeu", "Ven", "Sam", "Dim"];
                  return Text(days[value.toInt()]);
                },
                interval: 1,
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              isCurved: true,
              color: colors.primary,
              barWidth: 3,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: colors.primary.withOpacity(0.1),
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
    );
  }

  Widget _buildBarChart(ColorScheme colors) {
    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          barGroups: List.generate(6, (index) {
            return BarChartGroupData(x: index, barRods: [
              BarChartRodData(
                toY: (index + 1) * 2.0,
                color: colors.primary,
                width: 16,
                borderRadius: BorderRadius.circular(4),
              ),
            ]);
          }),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, _) {
                  const months = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin'];
                  return Text(months[value.toInt()]);
                },
              ),
            ),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          gridData: FlGridData(show: false),
        ),
      ),
    );
  }


  Widget _buildPieChart(ColorScheme colors) {
    final products = [
      {"name": "Produit A", "count": 30.0, "color": Colors.blue},
      {"name": "Produit B", "count": 24.0, "color": Colors.green},
      {"name": "Produit C", "count": 20.0, "color": Colors.orange},
      {"name": "Produit D", "count": 16.0, "color": Colors.purple},
      {"name": "Produit E", "count": 10.0, "color": Colors.teal},
      {"name": "Produit F", "count": 8.0,  "color": Colors.red},
    ];

    final total = products.fold<double>(0, (sum, item) {
      final count = item['count'];
      if (count is num) { // Vérification de type plus sûre
        return sum + count;
      }
      return sum; // Ou gérer l'erreur si count n'est pas un num
    });

    return Column(
      children: [
        SizedBox(
          height: 250,
          child: PieChart(
            PieChartData(
              sections: products.map((p) {
                final percentage = ((p['count'] as double) / total) * 100;
                return PieChartSectionData(
                  value: p['count'] as double,
                  title: "${percentage.toStringAsFixed(1)}%",
                  color: p['color'] as Color,
                  radius: 60,
                  titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                );
              }).toList(),
              sectionsSpace: 2,
              centerSpaceRadius: 40,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          children: products.map((p) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 12, height: 12, color: p['color'] as Color),
                const SizedBox(width: 4),
                Text(p['name'] as String),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

}
