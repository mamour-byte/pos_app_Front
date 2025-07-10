import 'package:flutter/material.dart';
import '../../widgets/custom_input.dart';

class MultiStepSignup extends StatefulWidget {
  const MultiStepSignup({super.key});

  @override
  State<MultiStepSignup> createState() => _MultiStepSignupState();
}

class _MultiStepSignupState extends State<MultiStepSignup> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final _managerFormKey = GlobalKey<FormState>();
  final _companyFormKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final phoneController = TextEditingController();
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

  void _submit() {
    if (_companyFormKey.currentState?.validate() ?? false) {
      // TODO: submit data to backend
      debugPrint("Nom: ${nameController.text}");
      debugPrint("Entreprise: ${businessNameController.text}");
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLast = _currentPage == 2;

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
      key: const ValueKey('intro'),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.network(
            'https://images.unsplash.com/photo-1556745753-b2904692b3cd?q=80&w=1073&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D',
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
      key: const ValueKey('manager'),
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
            ),
            const SizedBox(height: 22),
            CustomInput(
              controller: emailController,
              label: 'Email',
              hintText: 'Entrez votre email',
              icon: Icons.email,
            ),
            const SizedBox(height: 22),
            CustomInput(
              controller: passwordController,
              label: 'Mot de passe',
              hintText: 'Entrez votre mot de passe',
              icon: Icons.lock,
              obscureText: true,
            ),
            const SizedBox(height: 22),
            CustomInput(
              controller: confirmPasswordController,
              label: 'Confirmer mot de passe',
              hintText: 'Confirmez votre mot de passe',
              icon: Icons.lock_outline,
              obscureText: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompanyForm(ThemeData theme) {
    return Padding(
      key: const ValueKey('company'),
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
            ),
            const SizedBox(height: 20),
            CustomInput(
              controller: addressController,
              label: 'Adresse',
              hintText: 'Entrez l\'adresse de l\'entreprise',
              icon: Icons.location_on,
            ),
            const SizedBox(height: 20),
            CustomInput(
              controller: nineaController,
              label: 'Numéro Ninea',
              hintText: 'Entrez le numéro de Ninea de l\'entreprise',
              icon: Icons.numbers,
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
