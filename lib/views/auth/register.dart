import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart';
import '../../widgets/custom_input.dart';
import '../../services/user_services.dart';

class MultiStepSignup extends StatefulWidget {
  const MultiStepSignup({super.key});

  @override
  State<MultiStepSignup> createState() => _MultiStepSignupState();
}

class _MultiStepSignupState extends State<MultiStepSignup> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool loading = false;

  final _managerFormKey = GlobalKey<FormState>();
  final _companyFormKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final businessNameController = TextEditingController();
  final addressController = TextEditingController();
  final nineaController = TextEditingController();

  void _nextPage() {
    if (_currentPage == 1 && !_managerFormKey.currentState!.validate()) return;
    if (_currentPage == 2 && !_companyFormKey.currentState!.validate()) return;

    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  void _submit() async {
    if (_companyFormKey.currentState?.validate() ?? false) {
      final response = await registerUser(
        name: nameController.text,
        email: emailController.text,
        password: passwordController.text,
        companyName: businessNameController.text,
        companyEmail: emailController.text, // tu peux le séparer si besoin
        companyAddress: addressController.text,
        companyPhone: '770000000', // à remplacer par un champ réel
        acceptedTerms: true,
      );

      if (response.error == null) {
        if (response.data != null) {

          final Map<String, dynamic> dataMap = response.data as Map<String, dynamic>;
          final token = dataMap['access_token'];

          if (token != null) {
            SharedPreferences prefs = await SharedPreferences.getInstance();
            await prefs.setString('token', token);

            WidgetsBinding.instance.addPostFrameCallback((_) {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const MyApp()),
                    (route) => false,
              );
            });
          }
          else {
            _showError("Aucun token reçu ou format de données incorrect !");
          }
        } else {
          _showError("Aucune donnée reçue du serveur (data is null).");
        }
      } else {
        _showError(response.error!);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLast = _currentPage == 2;

    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      appBar: AppBar(
        title: Text("Inscription", style: theme.textTheme.titleLarge),
        centerTitle: true,
        backgroundColor: theme.colorScheme.surface,
        foregroundColor: theme.colorScheme.onSurface,
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildProgressBar(theme),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: (index) => setState(() => _currentPage = index),
              children: [
                _buildIntroPage(theme),
                _buildManagerForm(theme),
                _buildCompanyForm(theme),
              ],
            ),
          ),
          _buildFooterButtons(theme, isLast),
        ],
      ),
    );
  }

  Widget _buildProgressBar(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(3, (index) {
          final selected = index == _currentPage;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: selected ? 24 : 10,
            height: 10,
            decoration: BoxDecoration(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.primary.withOpacity(0.5),
              borderRadius: BorderRadius.circular(20),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildIntroPage(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.network(
            'https://images.unsplash.com/photo-1556745753-b2904692b3cd?q=80&w=1073&auto=format&fit=crop',
            width: double.infinity,
            height: 300,
          ),
          const SizedBox(height: 24),
          Text(
            "Bienvenue dans POS App",
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Text(
            "Gérez facilement vos ventes, votre stock et vos clients depuis votre smartphone.",
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildManagerForm(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _managerFormKey,
        child: ListView(
          children: [
            Text("Infos Gérant", style: theme.textTheme.titleLarge),
            const SizedBox(height: 22),
            CustomInput(
              controller: nameController,
              label: 'Nom',
              hintText: 'Entrez votre nom',
              icon: Icons.person,
              validator: (value) => value == null || value.isEmpty ? 'Nom requis' : null,
            ),
            const SizedBox(height: 22),
            CustomInput(
              controller: emailController,
              label: 'Email',
              hintText: 'Entrez votre email',
              icon: Icons.email,
              validator: (value) => value == null || value.isEmpty ? 'Email requis' : null,
            ),
            const SizedBox(height: 22),
            CustomInput(
              controller: passwordController,
              label: 'Mot de passe',
              hintText: 'Entrez votre mot de passe',
              icon: Icons.lock,
              obscureText: true,
              validator: (value) => value == null || value.length < 6 ? 'Min 6 caractères' : null,
            ),
            const SizedBox(height: 22),
            CustomInput(
              controller: confirmPasswordController,
              label: 'Confirmer mot de passe',
              hintText: 'Confirmez votre mot de passe',
              icon: Icons.lock_outline,
              obscureText: true,
              validator: (value) => value != passwordController.text ? 'Les mots de passe ne correspondent pas' : null,
            ),
            const SizedBox(height: 22),

          ],
        ),
      ),
    );
  }

  Widget _buildCompanyForm(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _companyFormKey,
        child: ListView(
          children: [
            Text("Infos Entreprise", style: theme.textTheme.titleLarge),
            const SizedBox(height: 20),
            CustomInput(
              controller: businessNameController,
              label: 'Nom de l\'entreprise',
              hintText: 'Entrez le nom de l\'entreprise',
              icon: Icons.business,
              validator: (value) => value == null || value.isEmpty ? 'Nom requis' : null,
            ),
            const SizedBox(height: 20),
            CustomInput(
              controller: addressController,
              label: 'Adresse',
              hintText: 'Entrez l\'adresse de l\'entreprise',
              icon: Icons.location_on,
              validator: (value) => value == null || value.isEmpty ? 'Adresse requise' : null,
            ),
            const SizedBox(height: 20),
            CustomInput(
              controller: nineaController,
              label: 'Numéro Ninea',
              hintText: 'Entrez le numéro de Ninea',
              icon: Icons.numbers,
              validator: (value) => value == null || value.isEmpty ? 'Ninea requis' : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooterButtons(ThemeData theme, bool isLast) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_currentPage > 0)
            ElevatedButton.icon(
              onPressed: _previousPage,
              icon: const Icon(Icons.arrow_back),
              label: const Text("Précédent"),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.secondaryContainer,
                foregroundColor: theme.colorScheme.onSecondaryContainer,
              ),
            ),
          ElevatedButton.icon(
            onPressed: isLast ? _submit : _nextPage,
            icon: Icon(isLast ? Icons.check : Icons.arrow_forward),
            label: Text(isLast ? "Terminer" : "Suivant"),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
