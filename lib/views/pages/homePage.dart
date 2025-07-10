import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../widgets/setting_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final String companyName = "Ma Quincaillerie";
  final String companyAddress = "123 Rue de l'Industrie, Dakar";
  final String managerInitial = "M";
  bool _showRevenue = true;

  final List<Map<String, String>> recentActivities = [
    {'title': 'Vente de clous', 'date': '08 Juil. 2025'},
    {'title': 'Retour client', 'date': '07 Juil. 2025'},
    {'title': 'Nouvel article ajouté', 'date': '06 Juil. 2025'},
    {'title': 'Vente de clous', 'date': '05 Juil. 2025'},
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final size = MediaQuery.of(context).size;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth > 600;

        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 35),

              // 1️⃣ Haut : info entreprise
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: colors.primary,
                    child: Text(managerInitial, style: text.titleLarge?.copyWith(color: colors.onPrimary, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(companyName, style: text.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(companyAddress, style: text.bodyMedium?.copyWith(color: colors.outline)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings),
                    onPressed: () {
                      showGeneralDialog(
                        context: context,
                        barrierDismissible: true,
                        barrierLabel: "Paramètres".tr(),
                        transitionDuration: const Duration(milliseconds: 250),
                        pageBuilder: (context, animation, secondaryAnimation) => const SizedBox(),
                        transitionBuilder: (context, animation, secondaryAnimation, _) {
                          final slide = Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero).animate(animation);
                          return Align(
                            alignment: Alignment.centerRight,
                            child: FractionallySizedBox(
                              widthFactor: 0.75, // 75% de la largeur
                              child: SlideTransition(
                                position: slide,
                                child: const SettingsDrawer(), // ou SettingsPage si renommée
                              ),
                            ),
                          );
                        },
                      );
                    },


                  ),
                ],
              ),

              const SizedBox(height: 24),

              // 2️⃣ Carte Total généré
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(color: colors.shadow.withOpacity(0.05), blurRadius: 6, offset: const Offset(0, 2)),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(Icons.currency_franc, size: 32, color: colors.primary),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        _showRevenue ? "150 000 F CFA" : "••••••••",
                        style: text.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _showRevenue = !_showRevenue),
                      icon: Icon(_showRevenue ? Icons.visibility : Icons.visibility_off, color: colors.primary),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 3️⃣ Statistiques (en grille si tablette)
              isTablet
                  ? GridView.count(
                shrinkWrap: true,
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 2,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _statCard("Ventes".tr(), "18", Icons.sell),
                  _statCard("Produits".tr(), "45", Icons.inventory_2),
                  _statCard("Clients".tr(), "32", Icons.people),
                ],
              )
                  : Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _statCard("Ventes".tr(), "18", Icons.sell),
                  _statCard("Produits".tr(), "45", Icons.inventory_2),
                  _statCard("Clients".tr(), "32", Icons.people),
                ],
              ),

              const SizedBox(height: 24),

              // 4️⃣ Historique
              Text("Historique".tr(), style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.separated(
                  itemCount: recentActivities.length,
                  separatorBuilder: (_, __) => Divider(height: 1, color: colors.outline.withOpacity(0.1)),
                  itemBuilder: (context, index) {
                    final activity = recentActivities[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      leading: const Icon(Icons.history),
                      title: Text(activity['title']!, style: text.bodyLarge),
                      subtitle: Text(activity['date']!, style: text.bodySmall),
                      trailing: Icon(Icons.arrow_forward_ios, size: 16, color: colors.outline),
                    );
                  },
                ),
              )
            ],
          ),
        );
      },
    );
  }



  Widget _statCard(String title, String value, IconData icon) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;

    return Container(
      width: 100,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: colors.shadow.withOpacity(0.05), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(height: 8),
          Text(value, style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          Text(title, style: text.bodySmall),
        ],
      ),
    );
  }
}
