import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flashy_tab_bar2/flashy_tab_bar2.dart';
import 'package:pos_app/core/theme/theme.dart';
import 'package:pos_app/provider/app_providers.dart';
import 'package:pos_app/services/http_service.dart';
import 'package:pos_app/core/security/token_manager.dart';
import 'package:pos_app/views/auth/login.dart';
import 'package:pos_app/views/pages/CartPage.dart';
import 'package:pos_app/views/pages/ProductPage.dart';
import 'package:pos_app/views/pages/SubscriptionPlan.dart';
import 'package:pos_app/views/pages/homePage.dart';
import 'package:pos_app/views/pages/reportPage.dart';
import 'core/theme/custom_loader.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  final httpService = HttpService();
  httpService.init();

  runApp(
    ProviderScope(
      child: EasyLocalization(
        supportedLocales: const [Locale('fr'), Locale('en')],
        path: 'assets/lang',
        fallbackLocale: const Locale('fr'),
        child: MyApp(httpService: httpService),
      ),
    ),
  );
}

class MyApp extends ConsumerWidget {
  final HttpService httpService;
  const MyApp({super.key, required this.httpService});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);

    // Brancher le callback session expirée → redirection login
    httpService.setSessionExpiredCallback(() {
      final nav = Navigator.of(context, rootNavigator: true);
      nav.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
    });

    return MaterialApp(
      theme: AppTheme.fromMode(Brightness.light).themeData,
      darkTheme: AppTheme.fromMode(Brightness.dark).themeData,
      themeMode: themeMode,
      debugShowCheckedModeBanner: false,
      locale: context.locale,
      supportedLocales: context.supportedLocales,
      localizationsDelegates: context.localizationDelegates,
      home: FutureBuilder<bool>(
        future: TokenManager.hasSession(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: CustomLoader());
          } else if (snapshot.hasData && snapshot.data == true) {
            return const MainApp();
          } else {
            return const LoginPage();
          }
        },
      ),
    );
  }
}

class MainApp extends ConsumerStatefulWidget {
  final int initialIndex;
  const MainApp({super.key, this.initialIndex = 0});

  @override
  ConsumerState<MainApp> createState() => _MainAppState();
}

class _MainAppState extends ConsumerState<MainApp> {
  late int currentIndex;
  bool isCheckingSubscription = true;
  bool _hasCheckedSubscription = false;
  final PageStorageBucket _pageStorageBucket = PageStorageBucket();

  @override
  void initState() {
    super.initState();
    currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      checkSubscription();
    });
  }

  Future<void> checkSubscription() async {
    print('[DEBUG] MainApp.checkSubscription: Called');
    if (_hasCheckedSubscription) {
      print('[DEBUG] MainApp.checkSubscription: Already checked, skipping');
      return;
    }
    _hasCheckedSubscription = true;

    try {
      print('[DEBUG] MainApp.checkSubscription: Calling fetchStatus()');
      await ref.read(subscriptionProvider.notifier).fetchStatus();
      print('[DEBUG] MainApp.checkSubscription: fetchStatus() finished');
    } catch (e) {
      print('[DEBUG] MainApp.checkSubscription: fetchStatus() threw error: $e');
    } finally {
      if (mounted) {
        print('[DEBUG] MainApp.checkSubscription: Setting isCheckingSubscription to false');
        setState(() => isCheckingSubscription = false);
      } else {
        print('[DEBUG] MainApp.checkSubscription: MainApp is no longer mounted in finally block');
      }
    }
  }

  void setCurrentIndex(int index) => setState(() => currentIndex = index);

  final List<Widget> pages = const [
    HomePage(),
    ProductPage(),
    CartPage(),
    ReportPage(),
  ];

  Widget _buildPersistentTabView() {
    return PageStorage(
      bucket: _pageStorageBucket,
      child: IndexedStack(index: currentIndex, children: pages),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subscriptionState = ref.watch(subscriptionProvider);
    final isTablet = MediaQuery.of(context).size.width > 600;

    // Chargement en cours
    if (isCheckingSubscription || subscriptionState.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Erreur réseau / backend inaccessible → accès autorisé + bannière d'avertissement
    // L'écran "abonnement expiré" NE doit PAS s'afficher dans ce cas
    if (subscriptionState.hasNetworkError) {
      return _buildMainScaffold(
        context,
        isTablet: isTablet,
        banner: _buildNetworkErrorBanner(context),
      );
    }

    // isActive == null → statut inconnu (nouvel utilisateur, pas encore vérifié)
    // On laisse accéder au tableau de bord
    if (subscriptionState.isActive == null) {
      return _buildMainScaffold(context, isTablet: isTablet);
    }

    // isActive == false confirmé explicitement par le serveur → abonnement expiré
    if (subscriptionState.isActive == false) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock, size: 60, color: Colors.red),
                const SizedBox(height: 20),
                Text(
                  "Votre abonnement a expiré ou est inactif.",
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const SubscriptionPage()),
                  ),
                  child: const Text("Renouveler l'abonnement"),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // isActive == true → abonnement actif, accès normal
    return _buildMainScaffold(context, isTablet: isTablet);
  }

  /// Bannière orange non bloquante affichée quand le backend est inaccessible
  Widget _buildNetworkErrorBanner(BuildContext context) {
    return MaterialBanner(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      content: const Text(
        'Connexion au serveur impossible. Certaines fonctionnalités peuvent être limitées.',
        style: TextStyle(color: Colors.white),
      ),
      backgroundColor: Colors.orange.shade700,
      actions: [
        TextButton(
          onPressed: () {
            _hasCheckedSubscription = false;
            setState(() => isCheckingSubscription = true);
            checkSubscription();
          },
          child: const Text('Réessayer', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }

  /// Scaffold principal réutilisable avec navigation par onglets
  Widget _buildMainScaffold(
    BuildContext context, {
    required bool isTablet,
    Widget? banner,
  }) {
    return Scaffold(
      body: Column(
        children: [
          if (banner != null) banner,
          Expanded(
            child: isTablet
                ? Row(
                    children: [
                      Expanded(child: _buildPersistentTabView()),
                      if (currentIndex == 0) const VerticalDivider(width: 1),
                    ],
                  )
                : _buildPersistentTabView(),
          ),
        ],
      ),
      bottomNavigationBar: FlashyTabBar(
        selectedIndex: currentIndex,
        onItemSelected: setCurrentIndex,
        backgroundColor: Theme.of(context).colorScheme.primary,
        items: [
          FlashyTabBarItem(
            icon: const Icon(Icons.home, size: 28),
            title: Text("Accueil".tr()),
          ),
          FlashyTabBarItem(
            icon: const Icon(Icons.storefront, size: 28),
            title: Text("Produits".tr()),
          ),
          FlashyTabBarItem(
            icon: const Icon(Icons.shopping_cart, size: 28),
            title: Text("Panier".tr()),
          ),
          FlashyTabBarItem(
            icon: const Icon(Icons.bar_chart, size: 28),
            title: Text("Rapport".tr()),
          ),
        ],
      ),
    );
  }
}
