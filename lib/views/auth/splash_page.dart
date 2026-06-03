import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/security/token_manager.dart';
import '../../core/security/user_preferences.dart';
import 'login.dart';
import 'pin_login.dart';

/// Page de splash qui vérifie l'état de l'authentification au démarrage
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    // Vérifier si une session existe
    final hasSession = await TokenManager.hasSession();

    if (!mounted) return;

    if (hasSession) {
      // Une session existe, récupérer les infos utilisateur stockées localement
      final phoneNumber = await UserPreferences.getPhoneNumber();
      final userName = await UserPreferences.getUserName();
      final userAvatar = await UserPreferences.getUserAvatar();

      if (phoneNumber != null && userName != null) {
        // Rediriger vers PinLoginPage pour authentification biométrique/PIN
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => PinLoginPage(
              userName: userName,
              userAvatar: userAvatar,
              phoneNumber: phoneNumber,
            ),
          ),
        );
      } else {
        // Erreur ou infos manquantes, rediriger vers login
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      }
    } else {
      // Pas de session, rediriger vers login
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo ou icône
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.storefront_outlined,
                size: 40,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'POS App',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 48),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
