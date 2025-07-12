import 'package:flutter/material.dart';
import 'package:flutter_signin_button/button_list.dart';
import 'package:flutter_signin_button/button_view.dart';
import 'package:pos_app/views/auth/register.dart';

import '../../main.dart';
import '../../models/api_response.dart';
import '../../services/user_services.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_input.dart';
import '../pages/homePage.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _loginWithGoogle() {
    // TODO: Google login
  }

  void _loginWithApple() {
    // TODO: Facebook login
  }

  void _onLoginPressed() async {
    print("Tentative de connexion...");

    if (_formKey.currentState?.validate() ?? false) {
      setState(() => loading = true);

      APIResponse response = await login(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );

      setState(() => loading = false);
      print("Réponse login: ${response.data} / erreur: ${response.error}");

      if (response.error == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const MyApp()),
                (route) => false,
          );
        });
      }else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response.error!)),
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme;
    final text = theme.textTheme;

    return Scaffold(
      backgroundColor: color.background ,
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
                    validator: (value) => value == null || value.isEmpty ? 'Ce champ est requis' : null,
                  ),
                  const SizedBox(height: 16),
                  CustomInput(
                    controller: _passwordController,
                    label: 'Mot de passe',
                    hintText: 'Entrez votre mot de passe',
                    obscureText: true,
                    icon: Icons.lock,
                    validator: (value) => value == null || value.isEmpty ? 'Ce champ est requis' : null,
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        // TODO: Forgot password flow
                      },
                      child: Text(
                        'Mot de passe oublié ?',
                        style: text.titleSmall?.copyWith(
                          color: color.primary,
                            fontWeight: FontWeight.normal
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  CustomButton(
                    text: loading ? 'Chargement...' : 'Se connecter',
                    onPressed: loading ? null : _onLoginPressed,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'ou',
                    style: text.titleSmall?.copyWith(color: color.outline),
                  ),
                  const SizedBox(height: 16),
                  SignInButton(
                    Buttons.Google,
                    onPressed: _loginWithGoogle,
                    //text: "Google",
                  ),
                  const SizedBox(height: 10),
                  SignInButton(
                    Buttons.Apple,
                    onPressed: _loginWithApple,
                    // text: "Apple",

                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Pas encore de compte ?",
                        style: text.titleSmall,
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const MultiStepSignup()),
                          );
                        },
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
