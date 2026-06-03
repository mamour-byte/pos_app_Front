import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_app/views/auth/register.dart';

import '../../core/navigation/app_navigation.dart';
import '../../core/security/user_preferences.dart';
import '../../presentation/providers/providers.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_input.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Phone login
  final _phoneFormKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _pinController = TextEditingController();
  bool _pinVisible = false;

  int _phoneStep = 1;
  final String _countryCode = '+221';
  String? _otpToken;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  // ─── Phone Login (New Device Flow) ────────────────────────────────────────────

  void _nextPhoneStep() {
    if (_phoneStep < 3) {
      setState(() => _phoneStep++);
      _fadeController.reset();
      _fadeController.forward();
    }
  }

  void _previousPhoneStep() {
    if (_phoneStep > 1) {
      setState(() => _phoneStep--);
      _fadeController.reset();
      _fadeController.forward();
    }
  }

  Future<void> _onPhoneLoginPressed() async {
    if (!(_phoneFormKey.currentState?.validate() ?? false)) return;

    final phoneNumber = '$_countryCode${_phoneController.text.trim()}';

    if (_phoneStep == 1) {
      // Demander OTP pour login
      await ref
          .read(authProvider.notifier)
          .requestOtp(phoneNumber: phoneNumber, purpose: 'login');
      if (!mounted) return;
      final state = ref.read(authProvider);
      if (state.isOtpSent) {
        _nextPhoneStep();
      } else if (state.error != null) {
        _showSnackBar(state.error!, isError: true);
      }
    } else if (_phoneStep == 2) {
      // Vérifier OTP
      await ref
          .read(authProvider.notifier)
          .verifyOtp(
            phoneNumber: phoneNumber,
            purpose: 'login',
            code: _otpController.text.trim(),
          );
      if (!mounted) return;
      final state = ref.read(authProvider);
      if (state.isOtpVerified) {
        _otpToken = state.otpToken;
        _nextPhoneStep();
      } else if (state.error != null) {
        _showSnackBar(state.error!, isError: true);
      }
    } else if (_phoneStep == 3) {
      // Connexion avec PIN sur nouvel appareil
      if (_otpToken == null) {
        _showSnackBar('Erreur: Token OTP manquant', isError: true);
        return;
      }
      await ref
          .read(authProvider.notifier)
          .loginNewDevice(
            phoneNumber: phoneNumber,
            otpToken: _otpToken!,
            pin: _pinController.text.trim(),
          );
      if (!mounted) return;
      final state = ref.read(authProvider);
      if (state.isAuthenticated && state.user != null) {
        // Stocker les infos utilisateur pour la prochaine connexion biométrique/PIN
        await UserPreferences.saveUserInfo(
          phoneNumber: phoneNumber,
          userName: state.user!.name,
          avatar: state.user!.avatar,
        );
        navigateToMainApp(context);
      } else if (state.error != null) {
        _showSnackBar(state.error!, isError: true);
      }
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ─── Widgets ─────────────────────────────────────────────────────────────────

  Widget _buildHeader(ThemeData theme) {
    return Column(
      children: [
        // Logo / icône app
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(
            Icons.point_of_sale_rounded,
            color: theme.colorScheme.onPrimary,
            size: 32,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'SEN POS',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Connectez-vous pour continuer',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.55),
          ),
        ),
      ],
    );
  }

  // ── Phone Login Tab ─────────────────────────────────────────────────────────────

  Widget _buildPhoneLoginTab() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Form(
        key: _phoneFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            _buildStepProgressBar(),
            const SizedBox(height: 28),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.08, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey(_phoneStep),
                child: _phoneStep == 1
                    ? _buildPhoneStep1()
                    : _phoneStep == 2
                    ? _buildPhoneStep2()
                    : _buildPhoneStep3(),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (_phoneStep > 1) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _previousPhoneStep,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Retour'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: CustomButton(
                    text: _phoneStep == 3 ? 'Terminer' : 'Continuer',
                    onPressed: _onPhoneLoginPressed,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepProgressBar() {
    final theme = Theme.of(context);
    final labels = ['Numéro', 'Code OTP', 'PIN'];
    return Row(
      children: List.generate(3, (i) {
        final step = i + 1;
        final isActive = _phoneStep >= step;
        final isCurrent = _phoneStep == step;
        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 4,
                      decoration: BoxDecoration(
                        color: isActive
                            ? theme.colorScheme.primary
                            : theme.colorScheme.surfaceVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      labels[i],
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isCurrent
                            ? theme.colorScheme.primary
                            : isActive
                            ? theme.colorScheme.primary.withOpacity(0.6)
                            : theme.colorScheme.onSurface.withOpacity(0.35),
                        fontWeight: isCurrent
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              if (step < 3) const SizedBox(width: 6),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildPhoneStep1() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Votre numéro de téléphone',
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.65),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Country code selector
            Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                border: Border.all(
                  color: theme.colorScheme.outline.withOpacity(0.5),
                ),
                borderRadius: BorderRadius.circular(12),
                color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🇸🇳', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 6),
                  Text(
                    _countryCode,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: CustomInput(
                controller: _phoneController,
                label: 'Numéro',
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
      ],
    );
  }

  Widget _buildPhoneStep2() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Code envoyé au $_countryCode${_phoneController.text.isNotEmpty ? _phoneController.text : 'XXXXXXXXX'}',
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.65),
          ),
        ),
        const SizedBox(height: 12),
        CustomInput(
          controller: _otpController,
          label: 'Code OTP',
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
        const SizedBox(height: 10),
        Row(
          children: [
            Text(
              'Pas reçu le code ?',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
            TextButton(
              onPressed: () => _showSnackBar('Code renvoyé'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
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
      ],
    );
  }

  Widget _buildPhoneStep3() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Entrez votre code PIN',
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.65),
          ),
        ),
        const SizedBox(height: 12),
        CustomInput(
          controller: _pinController,
          label: 'Code PIN (6 chiffres)',
          hintText: '• • • • • •',
          icon: Icons.lock_outline_rounded,
          obscureText: !_pinVisible,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          suffixIcon: IconButton(
            icon: Icon(
              _pinVisible
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
              color: theme.colorScheme.onSurface.withOpacity(0.4),
            ),
            onPressed: () => setState(() => _pinVisible = !_pinVisible),
          ),
          validator: (v) {
            if (v == null || v.isEmpty) return 'Champ requis';
            if (v.length != 6) return '6 chiffres requis';
            return null;
          },
        ),
      ],
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 48),
                _buildHeader(theme),
                const SizedBox(height: 40),
                // Phone login form
                _buildPhoneLoginTab(),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: Divider(
                        color: theme.colorScheme.outline.withOpacity(0.3),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'ou',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.4),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Divider(
                        color: theme.colorScheme.outline.withOpacity(0.3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Pas encore de compte ?",
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MultiStepSignup(),
                        ),
                      ),
                      child: Text(
                        "S'inscrire",
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
