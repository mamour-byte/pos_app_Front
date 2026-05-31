import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/layout/responsive_breakpoints.dart';
import '../../core/navigation/app_navigation.dart';
import '../../presentation/providers/providers.dart';
import '../../widgets/custom_input.dart';

class MultiStepSignup extends ConsumerStatefulWidget {
  const MultiStepSignup({super.key});

  @override
  ConsumerState<MultiStepSignup> createState() => _MultiStepSignupState();
}

class _MultiStepSignupState extends ConsumerState<MultiStepSignup> {
  final PageController _pageController = PageController();

  int _currentPage = 0;

  final _managerFormKey = GlobalKey<FormState>();
  final _companyFormKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final businessNameController = TextEditingController();
  final addressController = TextEditingController();
  final nineaController = TextEditingController();

  @override
  void dispose() {
    _pageController.dispose();
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    businessNameController.dispose();
    addressController.dispose();
    nineaController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage == 1 && !_managerFormKey.currentState!.validate()) {
      return;
    }
    if (_currentPage == 2 && !_companyFormKey.currentState!.validate()) {
      return;
    }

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

  Future<void> _submit() async {
    if (!(_companyFormKey.currentState?.validate() ?? false)) return;

    await ref.read(authProvider.notifier).register(
          name: nameController.text.trim(),
          email: emailController.text.trim(),
          password: passwordController.text,
          companyName: businessNameController.text.trim(),
          companyEmail: emailController.text.trim(),
          companyAddress: addressController.text.trim(),
          companyPhone: '770000000',
          acceptedTerms: true,
        );

    if (!mounted) return;

    final state = ref.read(authProvider);
    if (state.isAuthenticated) {
      navigateToMainApp(context);
    } else if (state.error != null) {
      _showError(state.error!);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLast = _currentPage == 2;

    final isLoading = ref.watch(authProvider).isLoading;
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: Text('Inscription', style: theme.textTheme.titleLarge),
        centerTitle: true,
        backgroundColor: theme.colorScheme.surface,
        foregroundColor: theme.colorScheme.onSurface,
        elevation: 0,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final layout = ResponsiveBreakpoints.ofWidth(width);
          final pagePadding = ResponsiveBreakpoints.pagePaddingForWidth(width);
          final maxContentWidth = layout == ResponsiveLayoutSize.desktop
              ? 1120.0
              : layout == ResponsiveLayoutSize.tablet
              ? 780.0
              : width;

          return SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxContentWidth),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: pagePadding.left),
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      _buildProgressBar(theme, layout),
                      const SizedBox(height: 8),
                      Expanded(
                        child: PageView(
                          controller: _pageController,
                          physics: const NeverScrollableScrollPhysics(),
                          onPageChanged: (index) {
                            setState(() => _currentPage = index);
                          },
                          children: [
                            _buildIntroPage(theme, layout),
                            _buildManagerForm(theme, layout),
                            _buildCompanyForm(theme, layout),
                          ],
                        ),
                      ),
                      _buildFooterButtons(theme, isLast, layout),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProgressBar(ThemeData theme, ResponsiveLayoutSize layout) {
    final selectedWidth = layout == ResponsiveLayoutSize.mobile ? 24.0 : 36.0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(3, (index) {
          final selected = index == _currentPage;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: selected ? selectedWidth : 10,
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

  Widget _buildIntroPage(ThemeData theme, ResponsiveLayoutSize layout) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useSplitLayout =
            layout != ResponsiveLayoutSize.mobile &&
            constraints.maxWidth >= 760;

        final image = ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Image.network(
            'https://images.unsplash.com/photo-1556745753-b2904692b3cd?q=80&w=1073&auto=format&fit=crop',
            height: useSplitLayout ? double.infinity : 260,
            fit: BoxFit.cover,
          ),
        );

        final content = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: useSplitLayout
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            Text(
              'Bienvenue dans POS App',
              textAlign: useSplitLayout ? TextAlign.left : TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Gerez facilement vos ventes, votre stock et vos clients depuis votre smartphone.',
              textAlign: useSplitLayout ? TextAlign.left : TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ],
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
            child: useSplitLayout
                ? Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: SizedBox(height: 420, child: image),
                      ),
                      const SizedBox(width: 32),
                      Expanded(flex: 4, child: content),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(width: double.infinity, child: image),
                      const SizedBox(height: 24),
                      content,
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _buildManagerForm(ThemeData theme, ResponsiveLayoutSize layout) {
    return _buildResponsiveFormPage(
      theme: theme,
      layout: layout,
      formKey: _managerFormKey,
      title: 'Infos Gerant',
      fields: [
        CustomInput(
          controller: nameController,
          label: 'Nom',
          hintText: 'Entrez votre nom',
          icon: Icons.person,
          validator: (value) =>
              value == null || value.isEmpty ? 'Nom requis' : null,
        ),
        CustomInput(
          controller: emailController,
          label: 'Email',
          hintText: 'Entrez votre email',
          icon: Icons.email,
          validator: (value) =>
              value == null || value.isEmpty ? 'Email requis' : null,
        ),
        CustomInput(
          controller: passwordController,
          label: 'Mot de passe',
          hintText: 'Entrez votre mot de passe',
          icon: Icons.lock,
          obscureText: true,
          validator: (value) =>
              value == null || value.length < 6 ? 'Min 6 caracteres' : null,
        ),
        CustomInput(
          controller: confirmPasswordController,
          label: 'Confirmer mot de passe',
          hintText: 'Confirmez votre mot de passe',
          icon: Icons.lock_outline,
          obscureText: true,
          validator: (value) => value != passwordController.text
              ? 'Les mots de passe ne correspondent pas'
              : null,
        ),
      ],
    );
  }

  Widget _buildCompanyForm(ThemeData theme, ResponsiveLayoutSize layout) {
    return _buildResponsiveFormPage(
      theme: theme,
      layout: layout,
      formKey: _companyFormKey,
      title: 'Infos Entreprise',
      fields: [
        CustomInput(
          controller: businessNameController,
          label: 'Nom de l\'entreprise',
          hintText: 'Entrez le nom de l\'entreprise',
          icon: Icons.business,
          validator: (value) =>
              value == null || value.isEmpty ? 'Nom requis' : null,
        ),
        CustomInput(
          controller: addressController,
          label: 'Adresse',
          hintText: 'Entrez l\'adresse de l\'entreprise',
          icon: Icons.location_on,
          validator: (value) =>
              value == null || value.isEmpty ? 'Adresse requise' : null,
        ),
        CustomInput(
          controller: nineaController,
          label: 'Numero Ninea',
          hintText: 'Entrez le numero de Ninea',
          icon: Icons.numbers,
          validator: (value) =>
              value == null || value.isEmpty ? 'Ninea requis' : null,
        ),
      ],
    );
  }

  Widget _buildResponsiveFormPage({
    required ThemeData theme,
    required ResponsiveLayoutSize layout,
    required GlobalKey<FormState> formKey,
    required String title,
    required List<Widget> fields,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useTwoColumns =
            layout != ResponsiveLayoutSize.mobile &&
            constraints.maxWidth >= 700;
        final spacing = 20.0;
        final fieldWidth = useTwoColumns
            ? (constraints.maxWidth - 32 - spacing) / 2
            : constraints.maxWidth - 32;

        return Form(
          key: formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 24),
              Wrap(
                spacing: spacing,
                runSpacing: 20,
                children: fields
                    .map((field) => SizedBox(width: fieldWidth, child: field))
                    .toList(growable: false),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFooterButtons(
    ThemeData theme,
    bool isLast,
    ResponsiveLayoutSize layout,
  ) {
    final previousButton = ElevatedButton.icon(
      onPressed: _previousPage,
      icon: const Icon(Icons.arrow_back),
      label: const Text('Precedent'),
      style: ElevatedButton.styleFrom(
        backgroundColor: theme.colorScheme.secondaryContainer,
        foregroundColor: theme.colorScheme.onSecondaryContainer,
        minimumSize: const Size.fromHeight(48),
      ),
    );

    final nextButton = ElevatedButton.icon(
      onPressed: isLast ? _submit : _nextPage,
      icon: Icon(isLast ? Icons.check : Icons.arrow_forward),
      label: Text(isLast ? 'Terminer' : 'Suivant'),
      style: ElevatedButton.styleFrom(
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        minimumSize: const Size.fromHeight(48),
      ),
    );

    if (layout == ResponsiveLayoutSize.mobile) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
        child: Column(
          children: [
            if (_currentPage > 0) ...[
              SizedBox(width: double.infinity, child: previousButton),
              const SizedBox(height: 12),
            ],
            SizedBox(width: double.infinity, child: nextButton),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 20),
      child: Row(
        children: [
          if (_currentPage > 0) previousButton,
          const Spacer(),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 180),
            child: nextButton,
          ),
        ],
      ),
    );
  }
}
