import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/layout/responsive_breakpoints.dart';
import '../../core/navigation/app_navigation.dart';
import '../../presentation/providers/providers.dart';
import '../../widgets/custom_input.dart';

// ─── Step model ───────────────────────────────────────────────────────────────
//
//  Nouveau flow : identity → company → phone → otp → security
//
//  Logique biométrie :
//  • Accepter les CGU (étape security) active la biométrie implicitement.
//  • _biometricEnabled = alias de _acceptedTerms.
//  • Aucune mention "Face ID activé" n'est affichée à l'utilisateur.

enum _Step {
  identity,  // Nom + email personnel
  company,   // Nom entreprise + email + téléphone + adresse
  phone,     // Numéro → envoi OTP
  otp,       // Saisie code OTP
  security;  // PIN + confirm + CGU (=> biométrie implicite)

  String get label {
    switch (this) {
      case _Step.identity: return 'Identité';
      case _Step.company:  return 'Entreprise';
      case _Step.phone:    return 'Téléphone';
      case _Step.otp:      return 'Vérification';
      case _Step.security: return 'Connexion';
    }
  }

  IconData get icon {
    switch (this) {
      case _Step.identity: return Icons.person_outline_rounded;
      case _Step.company:  return Icons.business_outlined;
      case _Step.phone:    return Icons.phone_outlined;
      case _Step.otp:      return Icons.shield_outlined;
      case _Step.security: return Icons.lock_outline_rounded;
    }
  }
}

// ─── Page ─────────────────────────────────────────────────────────────────────

class MultiStepSignup extends ConsumerStatefulWidget {
  const MultiStepSignup({super.key});

  @override
  ConsumerState<MultiStepSignup> createState() => _MultiStepSignupState();
}

class _MultiStepSignupState extends ConsumerState<MultiStepSignup>
    with SingleTickerProviderStateMixin {

  // ── Page controller ──────────────────────────────────────────────────────────
  final _pageController = PageController();
  _Step _step = _Step.identity;

  // ── Form keys ────────────────────────────────────────────────────────────────
  final _identityKey = GlobalKey<FormState>();
  final _companyKey  = GlobalKey<FormState>();
  final _phoneKey    = GlobalKey<FormState>();
  final _otpKey      = GlobalKey<FormState>();
  final _securityKey = GlobalKey<FormState>();

  // ── Controllers — identité ───────────────────────────────────────────────────
  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();

  // ── Controllers — entreprise ─────────────────────────────────────────────────
  final _companyCtrl        = TextEditingController();
  final _companyEmailCtrl   = TextEditingController();
  final _companyPhoneCtrl   = TextEditingController();
  final _companyAddressCtrl = TextEditingController();

  // ── Controllers — téléphone / OTP ────────────────────────────────────────────
  final _phoneCtrl      = TextEditingController();
  final _otpCtrl        = TextEditingController();
  final String _countryCode = '+221';
  String? _otpToken;

  // ── Controllers — sécurité ───────────────────────────────────────────────────
  final _pinCtrl        = TextEditingController();
  final _confirmPinCtrl = TextEditingController();
  bool _pinVisible        = false;
  bool _confirmPinVisible = false;
  bool _acceptedTerms     = false;

  // La biométrie = acceptation CGU — aucune UI séparée
  bool get _biometricEnabled => _acceptedTerms;

  @override
  void dispose() {
    _pageController.dispose();
    for (final c in [
      _nameCtrl, _emailCtrl,
      _companyCtrl, _companyEmailCtrl, _companyPhoneCtrl, _companyAddressCtrl,
      _phoneCtrl, _otpCtrl,
      _pinCtrl, _confirmPinCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ─── Navigation ──────────────────────────────────────────────────────────────

  void _goTo(_Step target) {
    setState(() => _step = target);
    _pageController.animateToPage(
      target.index,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeInOut,
    );
  }

  void _previous() {
    final idx = _step.index;
    if (idx > 0) _goTo(_Step.values[idx - 1]);
  }

  // ── Validation par étape ────────────────────────────────────────────────────

  GlobalKey<FormState> get _currentKey {
    switch (_step) {
      case _Step.identity: return _identityKey;
      case _Step.company:  return _companyKey;
      case _Step.phone:    return _phoneKey;
      case _Step.otp:      return _otpKey;
      case _Step.security: return _securityKey;
    }
  }

  bool _validateCurrent() => _currentKey.currentState?.validate() ?? false;

  // ─── Actions ─────────────────────────────────────────────────────────────────

  void _onContinue() {
    if (!_validateCurrent()) return;
    final next = _Step.values[_step.index + 1];
    _goTo(next);
  }

  Future<void> _requestOtp() async {
    if (!_validateCurrent()) return;
    final phone = '$_countryCode${_phoneCtrl.text.trim()}';
    await ref.read(authProvider.notifier).requestOtp(
      phoneNumber: phone,
      purpose: 'register',
    );
    if (!mounted) return;
    final state = ref.read(authProvider);
    if (state.isOtpSent) {
      _goTo(_Step.otp);
    } else if (state.error != null) {
      _showSnackBar(state.error!, isError: true);
    }
  }

  Future<void> _verifyOtp() async {
    if (!_validateCurrent()) return;
    final phone = '$_countryCode${_phoneCtrl.text.trim()}';
    await ref.read(authProvider.notifier).verifyOtp(
      phoneNumber: phone,
      purpose: 'register',
      code: _otpCtrl.text.trim(),
    );
    if (!mounted) return;
    final state = ref.read(authProvider);
    if (state.isOtpVerified) {
      _otpToken = state.otpToken;
      _goTo(_Step.security);
    } else {
      _showSnackBar(state.error ?? 'Code incorrect', isError: true);
    }
  }

  Future<void> _submitRegistration() async {
    if (!_validateCurrent()) return;
    if (!_acceptedTerms) {
      _showSnackBar(
        'Veuillez accepter les conditions pour continuer',
        isError: true,
      );
      return;
    }
    if (_pinCtrl.text != _confirmPinCtrl.text) {
      _showSnackBar('Les codes PIN ne correspondent pas', isError: true);
      return;
    }

    final phone = '$_countryCode${_phoneCtrl.text.trim()}';
    await ref.read(authProvider.notifier).registerWithPhone(
      phoneNumber: phone,
      otpToken: _otpToken!,
      pin: _pinCtrl.text.trim(),
      name: _nameCtrl.text.trim(),
      companyName: _companyCtrl.text.trim(),
      acceptedTerms: _acceptedTerms,
      email: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
      companyEmail: _companyEmailCtrl.text.trim().isEmpty
          ? null : _companyEmailCtrl.text.trim(),
      companyAddress: _companyAddressCtrl.text.trim().isEmpty
          ? null : _companyAddressCtrl.text.trim(),
      companyPhone: _companyPhoneCtrl.text.trim().isEmpty
          ? null : _companyPhoneCtrl.text.trim(),
      biometricEnabled: _biometricEnabled,
    );
    if (!mounted) return;
    final state = ref.read(authProvider);
    if (state.isAuthenticated) {
      navigateToMainApp(context);
    } else if (state.error != null) {
      _showSnackBar(state.error!, isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ─── Progress header ─────────────────────────────────────────────────────────

  Widget _buildProgressHeader(ThemeData theme) {
    final steps   = _Step.values;
    final current = _step.index;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Étiquettes + numéros
        Row(
          children: steps.map((s) {
            final done   = s.index < current;
            final active = s.index == current;
            return Expanded(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 300),
                style: theme.textTheme.labelSmall!.copyWith(
                  color: active
                      ? theme.colorScheme.primary
                      : done
                      ? theme.colorScheme.primary.withOpacity(0.45)
                      : theme.colorScheme.onSurface.withOpacity(0.25),
                  fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                ),
                child: Text(
                  s.label,
                  textAlign: s.index == 0
                      ? TextAlign.left
                      : s.index == steps.length - 1
                      ? TextAlign.right
                      : TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        // Barre segmentée animée
        Row(
          children: steps.map((s) {
            final filled = s.index <= current;
            return Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeInOut,
                margin: EdgeInsets.only(
                  right: s.index < steps.length - 1 ? 4 : 0,
                ),
                height: 3,
                decoration: BoxDecoration(
                  color: filled
                      ? theme.colorScheme.primary
                      : theme.colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ─── Step pages ──────────────────────────────────────────────────────────────

  // ── 1. Identité ─────────────────────────────────────────────────────────────

  Widget _buildIdentityPage(ThemeData theme, bool twoCol) {
    return _StepPage(
      title: 'Qui êtes-vous ?',
      subtitle: 'Ces informations personnalisent votre espace.',
      child: Form(
        key: _identityKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CustomInput(
              controller: _nameCtrl,
              label: 'Nom complet *',
              hintText: 'Mamadou Diallo',
              icon: Icons.person_outline_rounded,
              validator: (v) =>
              v == null || v.trim().isEmpty ? 'Champ requis' : null,
            ),
            const SizedBox(height: 14),
            CustomInput(
              controller: _emailCtrl,
              label: 'Email personnel (optionnel)',
              hintText: 'vous@example.com',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 28),
            _PrimaryButton(
              label: 'Continuer',
              onPressed: _onContinue,
            ),
          ],
        ),
      ),
    );
  }

  // ── 2. Entreprise ────────────────────────────────────────────────────────────

  Widget _buildCompanyPage(ThemeData theme, bool twoCol) {
    return _StepPage(
      title: 'Votre entreprise',
      subtitle: 'Informations de votre point de vente.',
      child: Form(
        key: _companyKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CustomInput(
              controller: _companyCtrl,
              label: 'Nom de l\'entreprise *',
              hintText: 'Acme SARL',
              icon: Icons.business_outlined,
              validator: (v) =>
              v == null || v.trim().isEmpty ? 'Champ requis' : null,
            ),
            const SizedBox(height: 14),
            if (twoCol) ...[
              _TwoColumnRow(
                left: CustomInput(
                  controller: _companyEmailCtrl,
                  label: 'Email (optionnel)',
                  hintText: 'contact@acme.sn',
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                ),
                right: CustomInput(
                  controller: _companyPhoneCtrl,
                  label: 'Téléphone (optionnel)',
                  hintText: '33 800 00 00',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
            ] else ...[
              CustomInput(
                controller: _companyEmailCtrl,
                label: 'Email entreprise (optionnel)',
                hintText: 'contact@acme.sn',
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 14),
              CustomInput(
                controller: _companyPhoneCtrl,
                label: 'Téléphone entreprise (optionnel)',
                hintText: '33 800 00 00',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
            ],
            const SizedBox(height: 14),
            CustomInput(
              controller: _companyAddressCtrl,
              label: 'Adresse (optionnel)',
              hintText: 'Dakar, Sénégal',
              icon: Icons.location_on_outlined,
            ),
            const SizedBox(height: 28),
            _PrimaryButton(
              label: 'Continuer',
              onPressed: _onContinue,
            ),
          ],
        ),
      ),
    );
  }

  // ── 3. Téléphone ─────────────────────────────────────────────────────────────

  Widget _buildPhonePage(ThemeData theme) {
    final isLoading = ref.watch(authProvider).isLoading;
    return _StepPage(
      title: 'Votre numéro',
      subtitle: 'Un code de vérification vous sera envoyé par SMS.',
      child: Form(
        key: _phoneKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CountryCodeBadge(flag: '🇸🇳', code: _countryCode),
                const SizedBox(width: 10),
                Expanded(
                  child: CustomInput(
                    controller: _phoneCtrl,
                    label: 'Numéro *',
                    hintText: '77 123 45 67',
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(9),
                    ],
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Champ requis';
                      if (v.length != 9) return '9 chiffres requis';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            _PrimaryButton(
              label: isLoading ? 'Envoi en cours...' : 'Recevoir le code',
              onPressed: isLoading ? null : _requestOtp,
            ),
          ],
        ),
      ),
    );
  }

  // ── 4. OTP ───────────────────────────────────────────────────────────────────

  Widget _buildOtpPage(ThemeData theme) {
    final isLoading = ref.watch(authProvider).isLoading;
    final phoneDisplay = _phoneCtrl.text.isEmpty
        ? 'votre numéro'
        : '$_countryCode ${_phoneCtrl.text}';

    return _StepPage(
      title: 'Code reçu ?',
      subtitle: 'Entrez le code à 6 chiffres envoyé au $phoneDisplay.',
      child: Form(
        key: _otpKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CustomInput(
              controller: _otpCtrl,
              label: 'Code de vérification *',
              hintText: '• • • • • •',
              icon: Icons.shield_outlined,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              validator: (v) {
                if (v == null || v.isEmpty) return 'Champ requis';
                if (v.length != 6) return '6 chiffres requis';
                return null;
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Pas reçu le code ? ',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.45),
                  ),
                ),
                GestureDetector(
                  onTap: isLoading ? null : _requestOtp,
                  child: Text(
                    'Renvoyer',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            _PrimaryButton(
              label: isLoading ? 'Vérification...' : 'Confirmer',
              onPressed: isLoading ? null : _verifyOtp,
            ),
          ],
        ),
      ),
    );
  }

  // ── 5. Sécurité ──────────────────────────────────────────────────────────────
  //
  //  Étape finale : l'utilisateur choisit son PIN et accepte les CGU.
  //  L'acceptation des CGU active silencieusement la biométrie — aucune
  //  mention n'est faite à l'utilisateur (_biometricEnabled = _acceptedTerms).

  Widget _buildSecurityPage(ThemeData theme, bool twoCol) {
    final isLoading = ref.watch(authProvider).isLoading;
    return _StepPage(
      title: 'Créez votre code PIN',
      subtitle: 'Ce code vous permettra de vous connecter rapidement.',
      child: Form(
        key: _securityKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (twoCol)
              _TwoColumnRow(
                left: _buildPinField(),
                right: _buildConfirmPinField(),
              )
            else ...[
              _buildPinField(),
              const SizedBox(height: 14),
              _buildConfirmPinField(),
            ],
            const SizedBox(height: 28),
            // CGU — accepter active silencieusement la biométrie
            _TermsRow(
              accepted: _acceptedTerms,
              onChanged: (v) => setState(() => _acceptedTerms = v),
              theme: theme,
            ),
            const SizedBox(height: 28),
            _PrimaryButton(
              label: isLoading ? 'Création du compte...' : 'Créer mon compte',
              onPressed: isLoading ? null : _submitRegistration,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPinField() => CustomInput(
    controller: _pinCtrl,
    label: 'Code PIN *',
    hintText: '• • • • • •',
    icon: Icons.lock_outline_rounded,
    obscureText: !_pinVisible,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(6),
    ],
    suffixIcon: _VisibilityToggle(
      visible: _pinVisible,
      onTap: () => setState(() => _pinVisible = !_pinVisible),
    ),
    validator: (v) {
      if (v == null || v.isEmpty) return 'Champ requis';
      if (v.length != 6) return '6 chiffres requis';
      return null;
    },
  );

  Widget _buildConfirmPinField() => CustomInput(
    controller: _confirmPinCtrl,
    label: 'Confirmer le PIN *',
    hintText: '• • • • • •',
    icon: Icons.lock_reset_outlined,
    obscureText: !_confirmPinVisible,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(6),
    ],
    suffixIcon: _VisibilityToggle(
      visible: _confirmPinVisible,
      onTap: () =>
          setState(() => _confirmPinVisible = !_confirmPinVisible),
    ),
    validator: (v) {
      if (v == null || v.isEmpty) return 'Champ requis';
      if (v.length != 6) return '6 chiffres requis';
      if (v != _pinCtrl.text) return 'Les PINs ne correspondent pas';
      return null;
    },
  );

  // ─── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: _step != _Step.identity
            ? IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _previous,
          tooltip: 'Retour',
        )
            : null,
        title: Text(
          'Créer un compte',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
          ),
        ),
        centerTitle: true,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width  = constraints.maxWidth;
          final layout = ResponsiveBreakpoints.ofWidth(width);
          final hPad   = ResponsiveBreakpoints.pagePaddingForWidth(width).left;
          final maxWidth = switch (layout) {
            ResponsiveLayoutSize.desktop => 1000.0,
            ResponsiveLayoutSize.tablet  => 720.0,
            _ => width,
          };
          final twoCol = layout != ResponsiveLayoutSize.mobile;

          return SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: hPad),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      _buildProgressHeader(theme),
                      const SizedBox(height: 4),
                      Expanded(
                        child: PageView(
                          controller: _pageController,
                          physics: const NeverScrollableScrollPhysics(),
                          onPageChanged: (i) =>
                              setState(() => _step = _Step.values[i]),
                          children: [
                            _buildIdentityPage(theme, twoCol),
                            _buildCompanyPage(theme, twoCol),
                            _buildPhonePage(theme),
                            _buildOtpPage(theme),
                            _buildSecurityPage(theme, twoCol),
                          ],
                        ),
                      ),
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
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _StepPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _StepPage({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.only(top: 28, bottom: 32),
      children: [
        Text(
          title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.5),
          ),
        ),
        const SizedBox(height: 32),
        child,
      ],
    );
  }
}

class _TwoColumnRow extends StatelessWidget {
  final Widget left;
  final Widget right;
  const _TwoColumnRow({required this.left, required this.right});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: left),
      const SizedBox(width: 16),
      Expanded(child: right),
    ],
  );
}

class _CountryCodeBadge extends StatelessWidget {
  final String flag;
  final String code;
  const _CountryCodeBadge({required this.flag, required this.code});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.4),
        ),
        borderRadius: BorderRadius.circular(12),
        color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(flag, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 6),
          Text(
            code,
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const _PrimaryButton({required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          disabledBackgroundColor:
          theme.colorScheme.primary.withOpacity(0.4),
          disabledForegroundColor:
          theme.colorScheme.onPrimary.withOpacity(0.65),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}

class _VisibilityToggle extends StatelessWidget {
  final bool visible;
  final VoidCallback onTap;
  const _VisibilityToggle({required this.visible, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return IconButton(
      icon: Icon(
        visible
            ? Icons.visibility_off_outlined
            : Icons.visibility_outlined,
        size: 20,
        color: theme.colorScheme.onSurface.withOpacity(0.4),
      ),
      onPressed: onTap,
    );
  }
}

/// CGU uniquement — la biométrie s'active silencieusement à l'acceptation.
/// Aucune mention de Face ID / empreinte dans l'interface.
class _TermsRow extends StatelessWidget {
  final bool accepted;
  final ValueChanged<bool> onChanged;
  final ThemeData theme;

  const _TermsRow({
    required this.accepted,
    required this.onChanged,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!accepted),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: Checkbox(
              value: accepted,
              onChanged: (v) => onChanged(v ?? false),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.65),
                  height: 1.5,
                ),
                children: [
                  const TextSpan(text: 'J\'accepte les '),
                  TextSpan(
                    text: 'conditions générales d\'utilisation',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}