import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flashy_tab_bar2/flashy_tab_bar2.dart';
import 'package:pos_app/core/theme/theme.dart';
import 'package:pos_app/provider/CartProvider.dart';
import 'package:pos_app/services/subscription_services.dart';
import 'package:pos_app/views/auth/login.dart';
import 'package:pos_app/views/pages/CartPage.dart';
import 'package:pos_app/views/pages/ProductPage.dart';
import 'package:pos_app/views/pages/homePage.dart';
import 'package:pos_app/views/pages/reportPage.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/theme/custom_loader.dart';
import 'core/theme/theme_notifier.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('fr'), Locale('en')],
      path: 'assets/lang',
      fallbackLocale: const Locale('fr'),
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeModeNotifier()),
          ChangeNotifierProvider(create: (_) => CartProvider()),
          ChangeNotifierProvider(create: (_) => SubscriptionProvider())
        ],
        child: const MyApp(),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  Future<bool> isLoggedIn() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('token');
    final bool isTokenValid = token != null && token.isNotEmpty;

    // Garantit au moins 3 secondes de chargement
    await Future.wait([
      Future.delayed(const Duration(seconds: 3)),
      Future.value(),
    ]);

    return isTokenValid;
  }


  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeModeNotifier>(context);

    return MaterialApp(
      theme: AppTheme.fromMode(Brightness.light).themeData,
      darkTheme: AppTheme.fromMode(Brightness.dark).themeData,
      themeMode: themeNotifier.themeMode,
      debugShowCheckedModeBanner: false,
      locale: context.locale,
      supportedLocales: context.supportedLocales,
      localizationsDelegates: context.localizationDelegates,
        home: FutureBuilder<bool>(
          future: isLoggedIn(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: CustomLoader(),
              );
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


class MainApp extends StatefulWidget {
  final int initialIndex;
  const MainApp({super.key, this.initialIndex = 0});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  late int currentIndex = 0 ;

  final List<Widget> pages = const [
    HomePage(),
    ProductPage(),
    CartPage(),
    ReportPage()
  ];

  @override
  void initState() {
    super.initState();
    currentIndex = widget.initialIndex;
  }

  void setCurrentIndex(int index) {
    setState(() {
      currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {

    final isTablet = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      body: isTablet
          ? Row(
        children: [
          Expanded(child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: pages[currentIndex],
          )),
          if (currentIndex == 0)
            const VerticalDivider(width: 1),
        ],
      )
          : AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: pages[currentIndex],
      ),
      bottomNavigationBar: FlashyTabBar(
        selectedIndex: currentIndex,
        onItemSelected: (index) => setCurrentIndex(index),
        backgroundColor: Theme.of(context).colorScheme.primary,
        items: [
          FlashyTabBarItem(
            icon: const Icon(Icons.home, size: 28),
            title:  Text("Accueil".tr()),
          ),
          FlashyTabBarItem(
            icon: const Icon(Icons.storefront, size: 28),
            title:  Text("Produits".tr()),
          ),
          FlashyTabBarItem(
            icon: const Icon(Icons.shopping_cart, size: 28),
            title:  Text("Panier".tr()),
          ),
          FlashyTabBarItem(
            icon: const Icon(Icons.bar_chart, size: 28),
            title:  Text("Rapport".tr()),
          )
        ],
      ),
    );
  }
}
