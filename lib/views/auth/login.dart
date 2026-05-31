import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_app/views/auth/register.dart';

import '../../core/navigation/app_navigation.dart';
import '../../presentation/providers/providers.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_input.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onLoginPressed() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    print('[DEBUG] _onLoginPressed: Login button pressed');
    try {
      await ref.read(authProvider.notifier).login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
      print('[DEBUG] _onLoginPressed: ref.read(authProvider.notifier).login completed');
    } catch (e) {
      print('[DEBUG] _onLoginPressed: ref.read(authProvider.notifier).login threw error: $e');
    }

    if (!mounted) {
      print('[DEBUG] _onLoginPressed: Widget not mounted after login');
      return;
    }

    final state = ref.read(authProvider);
    print('[DEBUG] _onLoginPressed: Current AuthState: status=${state.status}, isAuthenticated=${state.isAuthenticated}, error=${state.error}, isLoading=${state.isLoading}');
    if (state.isAuthenticated) {
      print('[DEBUG] _onLoginPressed: Navigating to MainApp');
      navigateToMainApp(context);
    } else if (state.error != null) {
      print('[DEBUG] _onLoginPressed: Login state has error, showing SnackBar');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.error!)),
      );
    } else {
      print('[DEBUG] _onLoginPressed: Neither authenticated nor failed (state error is null)');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme;
    final text = theme.textTheme;
    final isLoading = ref.watch(authProvider).isLoading;

    return Scaffold(
      backgroundColor: color.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 32),
                  CustomInput(
                    controller: _emailController,
                    label: 'Email',
                    hintText: 'Entrez votre email',
                    icon: Icons.email,
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Ce champ est requis' : null,
                  ),
                  const SizedBox(height: 16),
                  CustomInput(
                    controller: _passwordController,
                    label: 'Mot de passe',
                    hintText: 'Entrez votre mot de passe',
                    obscureText: true,
                    icon: Icons.lock,
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Ce champ est requis' : null,
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {},
                      child: Text(
                        'Mot de passe oublié ?',
                        style: text.titleSmall?.copyWith(
                          color: color.primary,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  CustomButton(
                    text: isLoading ? 'Chargement...' : 'Se connecter',
                    onPressed: isLoading ? null : _onLoginPressed,
                  ),
                  const SizedBox(height: 24),
                  Text('ou', style: text.titleSmall?.copyWith(color: color.outline)),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Pas encore de compte ?", style: text.titleSmall),
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const MultiStepSignup(),
                          ),
                        ),
                        child: Text(
                          "S'inscrire",
                          style: text.titleSmall?.copyWith(
                            color: color.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
