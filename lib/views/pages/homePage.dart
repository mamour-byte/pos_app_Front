import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../models/sale.dart';
import '../../models/user.dart';
import '../../services/sale_service.dart';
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
  double? todayRevenue;


  List<Sale> recentSales = [];
  int visibleCount = 12;


  @override
  void initState() {
    super.initState();
    loadUserData();
    loadSales();
  }

  void loadSales() async {
    try {
      final sales = await fetchSales();
      setState(() {
        recentSales = sales;
      });
    } catch (e) {
      print("Erreur lors du chargement des ventes : $e");
    }
  }

  void loadUserData() async {
    if (mounted) setState(() => loading = true);

    try {
      final userResponse = await getUserDetail();

      if (userResponse.error != null) {
        print("❌ Erreur getUserDetail: ${userResponse.error}");
        if (mounted) {
          setState(() => loading = false);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const LoginPage()),
          );
        }
        return;
      }

      if (userResponse.data == null) {
        print("❌ Aucune donnée utilisateur reçue");
        if (mounted) setState(() => loading = false);
        return;
      }

      final dynamic rawUser = userResponse.data;
      print("📌 Type de userResponse.data : ${rawUser.runtimeType}");

      late User user;

      if (rawUser is User) {
        user = rawUser;
      } else if (rawUser is Map<String, dynamic>) {
        user = User.fromJsonWithoutToken(rawUser);
      } else {
        throw Exception("Type de donnée utilisateur non reconnu");
      }

      final revenue = await getTodayTotalRevenue();

      if (mounted) {
        setState(() {
          currentUser = user;
          todayRevenue = revenue;
          loading = false;
        });
        print("✅ Utilisateur chargé : ${user.name}");
      }
    } catch (e) {
      print("❌ Exception dans loadUserData: $e");
      if (mounted) setState(() => loading = false);
    }
  }




  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (currentUser == null) {
      return const Center(child: Text("Erreur : utilisateur non chargé."));
    }

    final nameInitial = (currentUser!.name?.isNotEmpty ?? false) ? currentUser!.name![0].toUpperCase(): "M";
    final company = currentUser!.company;
    int visibleCount = 12;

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
                        Icon(Icons.location_on, size: 18, color: colors.primary),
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
            child: recentSales.isEmpty
                ? const Center(child: Text("Aucune vente récente."))
                : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    itemCount: recentSales.length < visibleCount
                        ? recentSales.length
                        : visibleCount,
                    separatorBuilder: (_, __) => Divider(height: 1, color: colors.outline.withOpacity(0.1)),
                    itemBuilder: (_, index) {
                      final sale = recentSales[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        leading: const Icon(Icons.history),
                        title: Text("Vente", style: text.bodyLarge),
                        subtitle: Text(DateFormat("dd MMM yyyy, HH:mm").format(sale.date)),
                        trailing: Text("${sale.total.toStringAsFixed(0)} F", style: text.bodyMedium),
                      );
                    },
                  ),
                ),
                if (visibleCount < recentSales.length)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: TextButton.icon(
                      onPressed: () {
                        setState(() {
                          visibleCount += 12;
                        });
                      },
                      icon: const Icon(Icons.expand_more),
                      label: const Text("Voir plus"),
                    ),
                  ),
              ],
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
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.currency_franc, size: 32, color: colors.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              _showRevenue
                  ? (todayRevenue != null
                  ? "${todayRevenue!.toStringAsFixed(0)} F"
                  : "Chargement...")
                  : "••••••••",
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _showRevenue = !_showRevenue),
            icon: Icon(
              _showRevenue ? Icons.visibility : Icons.visibility_off,
              color: colors.primary,
            ),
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
