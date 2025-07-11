import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../models/user.dart';
import '../../services/user_services.dart';
import '../../widgets/setting_page.dart';
import '../auth/login.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _showRevenue = true;
  User? currentUser;
  bool loading = true;

  final List<Map<String, String>> recentActivities = [
    {'title': 'Vente de clous', 'date': '08 Juil. 2025'},
    {'title': 'Retour client', 'date': '07 Juil. 2025'},
    {'title': 'Nouvel article ajouté', 'date': '06 Juil. 2025'},
    {'title': 'Vente de clous', 'date': '05 Juil. 2025'},
  ];

  @override
  void initState() {
    super.initState();
    loadUserData();
  }

  void loadUserData() async {
    final response = await getUserDetail();
    if (response.error == null) {
      setState(() {
        currentUser = response.data as User;
        loading = false;
      });
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    if (loading || currentUser == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final nameInitial = (currentUser!.name?.isNotEmpty ?? false) ? currentUser!.name![0].toUpperCase(): "M";
    final company = currentUser!.company;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 35),

          // 🔹 Header Entreprise
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: colors.primary,
                child: Text(nameInitial, style: text.titleLarge?.copyWith(color: colors.onPrimary, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(company?.name ?? "Entreprise inconnue", style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 18, color: colors.outline),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            company?.address ?? "Adresse inconnue",
                            style: text.bodyMedium?.copyWith(color: colors.outline),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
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
                    pageBuilder: (_, __, ___) => const SizedBox(),
                    transitionBuilder: (_, anim, __, ___) {
                      final slide = Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero).animate(anim);
                      return Align(
                        alignment: Alignment.centerRight,
                        child: FractionallySizedBox(
                          widthFactor: 0.75,
                          child: SlideTransition(
                            position: slide,
                            child: const SettingsDrawer(),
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

          // 💰 Revenu total
          _revenueCard(colors, text),

          const SizedBox(height: 16),

          // 📊 Statistiques
          LayoutBuilder(
            builder: (context, constraints) {
              final isTablet = constraints.maxWidth > 600;
              return isTablet
                  ? GridView.count(
                shrinkWrap: true,
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2,
                physics: const NeverScrollableScrollPhysics(),
                children: _buildStats(),
              )
                  : Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _buildStats(),
              );
            },
          ),

          const SizedBox(height: 24),

          // 📜 Historique
          Text("Historique".tr(), style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.separated(
              itemCount: recentActivities.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: colors.outline.withOpacity(0.1)),
              itemBuilder: (_, index) {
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
          ),
        ],
      ),
    );
  }

  Widget _revenueCard(ColorScheme colors, TextTheme text) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: colors.shadow.withOpacity(0.05), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Icon(Icons.currency_franc, size: 32, color: colors.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              _showRevenue ? "150 000 F" : "••••••••",
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _showRevenue = !_showRevenue),
            icon: Icon(_showRevenue ? Icons.visibility : Icons.visibility_off, color: colors.primary),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildStats() {
    return [
      _statCard("Ventes".tr(), "18", Icons.sell),
      _statCard("Produits".tr(), "45", Icons.inventory_2),
      _statCard("Clients".tr(), "32", Icons.people),
    ];
  }

  Widget _statCard(String title, String value, IconData icon) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      width: 100,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: colors.shadow.withOpacity(0.05), blurRadius: 6, offset: const Offset(0, 2))],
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
