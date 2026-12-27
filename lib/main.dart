import 'package:easy_localization/easy_localization.dart';
import 'package:flow/presentation/providers/offline/offline_providers.dart';
import 'package:flow/presentation/providers/permissions/permissions_provider.dart';
import 'package:flow/presentation/providers/providers.dart';
import 'package:flow/services/http_service.dart';
import 'package:flow/views/auth/login.dart';
import 'package:flow/views/auth/splash_page.dart';
import 'package:flow/views/pages/CartPage.dart';
import 'package:flow/views/pages/ProductPage.dart';
import 'package:flow/views/pages/SubscriptionPlan.dart';
import 'package:flow/views/pages/homePage.dart';
import 'package:flow/views/pages/reportPage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flashy_tab_bar2/flashy_tab_bar2.dart';

import 'core/security/proactive_refresh_service.dart';
import 'core/theme/app_metrics.dart';
import 'core/theme/theme.dart';
import 'widgets/app_state_view.dart';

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

class MyApp extends ConsumerStatefulWidget {
  final HttpService httpService;
  const MyApp({super.key, required this.httpService});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeOfflineServices();
      _setupSessionCallback();
    });
  }

  void _setupSessionCallback() {
    widget.httpService.setSessionExpiredCallback(() {
      _navigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
    });
  }

  Future<void> _initializeOfflineServices() async {
    // Initialiser les services offline
    final connectivityService = ref.read(connectivityServiceProvider);
    final syncService = ref.read(syncServiceProvider);

    // Initialiser le service de refresh proactif des tokens
    ProactiveRefreshService.initialize(widget.httpService.dio);
    print('[DEBUG] ProactiveRefreshService initialized');

    // Charger les permissions de l'utilisateur au démarrage
    try {
      await ref.read(userPermissionsProvider.notifier).initialize();
      print('[DEBUG] Permissions provider initialized at startup.');
    } catch (e) {
      print('[DEBUG] Failed to load permissions at startup: $e');
      // Continuer même si les permissions échouent
    }

    // Démarrer l'écoute de la connectivité
    await connectivityService.startListening();

    // Au démarrage : sync + refresh si connecté
    if (await connectivityService.isOnline()) {
      try {
        await syncService.syncAll();
        await syncService.refreshAll();
      } catch (e) {
        print('Erreur lors de l\'initialisation offline: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider);

    return MaterialApp(
      navigatorKey: _navigatorKey,
      theme: AppTheme.fromMode(Brightness.light).themeData,
      darkTheme: AppTheme.fromMode(Brightness.dark).themeData,
      themeMode: themeMode,
      debugShowCheckedModeBanner: false,
      locale: context.locale,
      supportedLocales: context.supportedLocales,
      localizationsDelegates: context.localizationDelegates,
      home: const SplashPage(),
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
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // On sérialise les appels pour éviter les accès concurrents au storage natif
      await ref.read(authProvider.notifier).loadUserFromStorage();
      if (mounted) {
        checkSubscription();
      }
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
        print(
          '[DEBUG] MainApp.checkSubscription: Setting isCheckingSubscription to false',
        );
        setState(() => isCheckingSubscription = false);
      } else {
        print(
          '[DEBUG] MainApp.checkSubscription: MainApp is no longer mounted in finally block',
        );
      }
    }
  }

  void setCurrentIndex(int index) => setState(() => currentIndex = index);

  List<Widget> _getPages(bool canViewReports) {
    return [
      const HomePage(),
      const ProductPage(),
      const CartPage(),
      if (canViewReports) const ReportPage(),
    ];
  }

  Widget _buildPersistentTabView(bool canViewReports) {
    final activePages = _getPages(canViewReports);
    if (currentIndex >= activePages.length) {
      currentIndex = activePages.length - 1;
    }
    if (currentIndex < 0) {
      currentIndex = 0;
    }
    return PageStorage(
      bucket: _pageStorageBucket,
      child: IndexedStack(index: currentIndex, children: activePages),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subscriptionState = ref.watch(subscriptionProvider);
    final isTablet = MediaQuery.of(context).size.width > 600;

    // Chargement en cours
    if (isCheckingSubscription || subscriptionState.isLoading) {
      return const Scaffold(
        body: AppLoadingState(message: 'Vérification de votre abonnement...'),
      );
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
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpace.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 64,
                    color: Colors.redAccent,
                  ),
                  const SizedBox(height: AppSpace.xl),
                  Text(
                    "Votre abonnement a expiré ou est inactif.",
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  Text(
                    "Pour souscrire ou renouveler votre abonnement, veuillez vous rendre sur le site officiel de l'application.",
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.7),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xxl),
                  ElevatedButton.icon(
                    onPressed: () {
                      _hasCheckedSubscription = false;
                      setState(() => isCheckingSubscription = true);
                      checkSubscription();
                    },
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text("Vérifier le statut"),
                  ),
                  const SizedBox(height: AppSpace.md),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SubscriptionPage(),
                        ),
                      );
                    },
                    child: const Text("Détails de l'abonnement"),
                  ),
                ],
              ),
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
    final canViewReports = ref.watch(
      hasAnyPermissionProvider(const [
        'reports.view.own',
        'reports.view.branch',
        'reports.view.all',
      ]),
    );

    final activePages = _getPages(canViewReports);
    if (currentIndex >= activePages.length) {
      currentIndex = activePages.length - 1;
    }
    if (currentIndex < 0) {
      currentIndex = 0;
    }

    return Scaffold(
      body: Column(
        children: [
          if (banner != null) banner,
          Expanded(
            child: isTablet
                ? Row(
                    children: [
                      Expanded(child: _buildPersistentTabView(canViewReports)),
                      if (currentIndex == 0) const VerticalDivider(width: 1),
                    ],
                  )
                : _buildPersistentTabView(canViewReports),
          ),
        ],
      ),
      bottomNavigationBar: FlashyTabBar(
        selectedIndex: currentIndex,
        onItemSelected: setCurrentIndex,
        backgroundColor: Theme.of(context).colorScheme.primary,
        // showActiveBadge: false,
        // itemPosition: ItemPosition.fixed,
        // activeColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
        // inactiveColor: Theme.of(context).colorScheme.onPrimary.withOpacity(0.7),
        items: [
          FlashyTabBarItem(
            icon: const Icon(Icons.home_rounded, size: 26),
            title: Text("Accueil".tr()),
          ),
          FlashyTabBarItem(
            icon: const Icon(Icons.storefront_outlined, size: 26),
            title: Text("Produits".tr()),
          ),
          FlashyTabBarItem(
            icon: const Icon(Icons.shopping_cart_outlined, size: 26),
            title: Text("Panier".tr()),
          ),
          if (canViewReports)
            FlashyTabBarItem(
              icon: const Icon(Icons.bar_chart_rounded, size: 26),
              title: Text("Rapport".tr()),
            ),
        ],
      ),
    );
  }
}
