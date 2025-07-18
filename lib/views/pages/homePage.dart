import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../core/theme/custom_loader.dart';
import '../../models/sale.dart';
import '../../models/saleData.dart';
import '../../models/user.dart';
import '../../services/products_services.dart';
import '../../services/sale_service.dart';
import '../../services/user_services.dart';
import '../../widgets/setting_page.dart';
import '../auth/login.dart';
import 'ProfilPage.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  bool _showRevenue = true;
  User? _currentUser;
  bool _isLoading = true;
  double? _todayRevenue;
  double todayRevenue = 0.0;
  int todaySalesCount = 0;
  double monthlyRevenue = 0.0;
  int monthlySalesCount = 0;
  double dailyAverage = 0.0;
  List<Sale> _recentSales = [];
  int _visibleCount = 12;
  int totalProducts = 0;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadData();
    loadProductCount();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));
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



  void loadProductCount() async {
    final count = await getProductCount();
    setState(() {
      totalProducts = count;
    });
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

// Fonction utilitaire pour formater les montants (à ajouter dans votre classe)
  String formatCFA(double amount) {
    return "${amount.toStringAsFixed(0)} CFA";
  }

  void _navigateToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  Future<void> _refreshData() async {
    await _animationController.reverse();
    await _loadData();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CustomLoader()),
      );
    }

    if (_currentUser == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: colors.error),
              const SizedBox(height: 16),
              Text(
                "Erreur de chargement",
                style: text.headlineSmall?.copyWith(color: colors.error),
              ),
              const SizedBox(height: 8),
              Text(
                "Impossible de charger les données utilisateur",
                style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _refreshData,
                child: const Text("Réessayer"),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colors.surface,
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: CustomScrollView(
          slivers: [
            _buildHeader(colors, text),
            SliverPadding(
              padding: const EdgeInsets.all(20),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _buildRevenueCard(colors, text),
                  const SizedBox(height: 24),
                  _buildStatsSection(colors, text),
                  const SizedBox(height: 32),
                  _buildHistorySection(colors, text),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ColorScheme colors, TextTheme text) {
    final company = _currentUser!.company;
    final nameInitial = (_currentUser!.name?.isNotEmpty ?? false)
        ? _currentUser!.name![0].toUpperCase()
        : "U";

    return SliverAppBar(
      expandedHeight: 140,
      floating: false,
      pinned: true,
      backgroundColor: colors.surface,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        background: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildProfileAvatar(nameInitial, colors, text),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          company?.name ?? "Entreprise",
                          style: text.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colors.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                company?.address ?? "Adresse non définie",
                                style: text.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _buildSettingsButton(colors),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileAvatar(String nameInitial, ColorScheme colors, TextTheme text) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfilPage()),
      ),
      child: Hero(
        tag: 'profile_avatar',
        child: Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [colors.primary, colors.primary.withOpacity(0.8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: colors.primary.withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: (_currentUser?.image != null && _currentUser!.image!.isNotEmpty)
              ? ClipOval(
            child: Image.network(
              _currentUser!.image!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _buildAvatarText(nameInitial, colors, text),
            ),
          )
              : _buildAvatarText(nameInitial, colors, text),
        ),
      ),
    );
  }

  Widget _buildAvatarText(String nameInitial, ColorScheme colors, TextTheme text) {
    return Center(
      child: Text(
        nameInitial,
        style: text.titleLarge?.copyWith(
          color: colors.onPrimary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSettingsButton(ColorScheme colors) {
    return IconButton(
      icon: Icon(
        Icons.settings_outlined,
        color: colors.onSurfaceVariant,
      ),
      onPressed: () => _showSettingsDrawer(),
      tooltip: "Paramètres".tr(),
    );
  }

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
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeInOut,
        ));

        return Align(
          alignment: Alignment.centerRight,
          child: FractionallySizedBox(
            widthFactor: 0.7,
            child: SlideTransition(
              position: slide,
              child: const SettingsDrawer(),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRevenueCard(ColorScheme colors, TextTheme text) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [colors.primaryContainer, colors.primaryContainer.withOpacity(0.8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: colors.primary.withOpacity(0.1),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.primary.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.currency_franc,
                  size: 28,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Revenues d'aujourd'hui",
                      style: text.bodyMedium?.copyWith(
                        color: colors.onPrimaryContainer.withOpacity(0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        _showRevenue
                            ? (_todayRevenue != null
                            ? "${_todayRevenue!.toStringAsFixed(0)} F"
                            : "Chargement...")
                            : "••••••••",
                        key: ValueKey(_showRevenue),
                        style: text.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _showRevenue = !_showRevenue),
                icon: Icon(
                  _showRevenue ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: colors.primary,
                ),
                tooltip: _showRevenue ? "Masquer" : "Afficher",
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsSection(ColorScheme colors, TextTheme text) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Statistiques",
              style: text.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                return constraints.maxWidth > 600
                    ? GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 2.2,
                  children: buildStatCards(colors, text),
                )
                    : Row(
                  children: buildStatCards(colors, text)
                      .map((card) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: card,
                    ),
                  ))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> buildStatCards(ColorScheme colors, TextTheme text) {
    final stats = [
      {"title": "Ventes/J".tr(), "value": todaySalesCount.toString(), "icon": Icons.sell_outlined},
      {"title": "Produits".tr(), "value": totalProducts.toString(), "icon": Icons.inventory_2_outlined},
      {"title": "Ventes/M".tr(), "value": monthlySalesCount.toString(), "icon": Icons.shopping_cart},
    ];

    return stats.map((stat) => buildStatCard(
      stat["title"]! as String,
      stat["value"]! as String, // Changé en String
      stat["icon"]! as IconData,
      colors,
      text,
    )).toList();
  }

  Widget buildStatCard(
      String title,
      String value, // Changé en String
      IconData icon,
      ColorScheme colors,
      TextTheme text,
      ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outline.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: colors.primary, size: 24),
          const SizedBox(height: 8),
          Text(
            value, // Plus besoin de conversion
            style: text.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: text.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection(ColorScheme colors, TextTheme text) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Historique".tr(),
                  style: text.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
                if (_recentSales.isNotEmpty)
                  Text(
                    "${_recentSales.length} ventes",
                    style: text.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _buildHistoryList(colors, text),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryList(ColorScheme colors, TextTheme text) {
    if (_recentSales.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.outline.withOpacity(0.1)),
        ),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 48,
              color: colors.onSurfaceVariant.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              "Aucune vente récente",
              style: text.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Les ventes apparaîtront ici une fois effectuées",
              style: text.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant.withOpacity(0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final displayedSales = _recentSales.take(_visibleCount).toList();

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.outline.withOpacity(0.1)),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: displayedSales.length,
            separatorBuilder: (_, __) => Divider(
              height: 1,
              color: colors.outline.withOpacity(0.1),
            ),
            itemBuilder: (context, index) {
              final sale = displayedSales[index];
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  child: Icon(
                    Icons.receipt_outlined,
                    color: colors.primary,
                    size: 20,
                  ),
                ),
                title: Text(
                  "Vente",  //  "vente #${sale.id ?? index + 1}"
                  style: text.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  DateFormat("dd MMM yyyy • HH:mm").format(sale.date),
                  style: text.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                trailing: Text(
                  "${sale.total.toStringAsFixed(0)} F",
                  style: text.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.primary,
                  ),
                ),
              );
            },
          ),
        ),
        if (_visibleCount < _recentSales.length) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => setState(() => _visibleCount += 12),
            icon: const Icon(Icons.expand_more),
            label: Text("Voir plus (${_recentSales.length - _visibleCount} restantes)"),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 12,
              ),
            ),
          ),
        ],
      ],
    );
  }
}