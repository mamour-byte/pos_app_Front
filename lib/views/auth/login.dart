import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_app/views/auth/register.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/security/user_preferences.dart';
import '../../core/security/auth_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_input.dart';
import '../../services/http_service.dart';

class LoginPage extends ConsumerStatefulWidget {
  final bool isResetPin;
  final String? phoneNumber;

  const LoginPage({
    super.key,
    this.isResetPin = false,
    this.phoneNumber,
  });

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
  final _confirmPinController = TextEditingController();
  bool _pinVisible = false;
  bool _confirmPinVisible = false;

  int _phoneStep = 1;
  final String _countryCode = '+221';
  String? _otpToken;
  bool _isLoading = false;

  // Countdown timer for Rate Limiting (429)
  int _retrySeconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    if (widget.phoneNumber != null && widget.phoneNumber!.isNotEmpty) {
      // Nettoyer le numéro (enlever l'indicatif s'il est présent)
      String phone = widget.phoneNumber!;
      if (phone.startsWith(_countryCode)) {
        phone = phone.substring(_countryCode.length);
      }
      _phoneController.text = phone;
      
      // Si on vient pour reset le PIN, on peut passer directement à l'étape OTP
      if (widget.isResetPin) {
        _phoneStep = 1; // On reste à 1 mais on lance la requête
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _onPhoneLoginPressed();
        });
      }
    }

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
    _timer?.cancel();
    _fadeController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    _pinController.dispose();
    _confirmPinController.dispose();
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

  void _startCountdown(int seconds) {
    setState(() => _retrySeconds = seconds);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_retrySeconds > 0) {
        setState(() => _retrySeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _onPhoneLoginPressed() async {
    if (_isLoading || _retrySeconds > 0) return;
    if (!(_phoneFormKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoading = true);
    final phoneNumber = '$_countryCode${_phoneController.text.trim()}';

    try {
      if (_phoneStep == 1) {
        await _requestOtp(phoneNumber);
      } else if (_phoneStep == 2) {
        await _verifyOtp(phoneNumber);
      } else if (_phoneStep == 3) {
        if (widget.isResetPin) {
          await _handleResetPin(phoneNumber);
        } else {
          await _loginWithPin(phoneNumber);
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleResetPin(String phoneNumber) async {
    if (_otpToken == null) {
      _showSnackBar('Erreur: Token OTP manquant', isError: true);
      return;
    }

    if (_pinController.text != _confirmPinController.text) {
      _showSnackBar('Les codes PIN ne correspondent pas', isError: true);
      return;
    }

    try {
      final authService = AuthService(dio: HttpService().dio);
      final result = await authService.resetPin(
        phoneNumber: phoneNumber,
        newPin: _pinController.text.trim(),
        otpToken: _otpToken!,
      );

      if (!mounted) return;

      if (result.success) {
        _showSnackBar('Votre code PIN a été réinitialisé avec succès.', isError: false);
        // Après reset, le service connecte l'utilisateur automatiquement (voir AuthService.resetPin)
        navigateToMainApp(context);
      } else {
        _showSnackBar(result.error ?? 'Erreur lors de la réinitialisation.', isError: true);
      }
    } catch (e) {
      if (mounted) _showSnackBar('Une erreur est survenue.', isError: true);
    }
  }

  Future<void> _requestOtp(String phoneNumber) async {
    try {
      final response = await HttpService().post(
        '/auth/phone/otp/request',
        data: {
          'phoneNumber': phoneNumber,
          'purpose': widget.isResetPin ? 'reset_pin' : 'login',
        },
      );

      if (!mounted) return;

      if (response.statusCode == 429) {
        final retryAfter = response.data['retryAfter'] ?? 60;
        _startCountdown(retryAfter is int ? retryAfter : int.tryParse(retryAfter.toString()) ?? 60);
        _showSnackBar(_extractResponseError(response.data, 429), isError: true);
        return;
      }

      if (!HttpService.isSuccessStatus(response.statusCode)) {
        _showSnackBar(_extractResponseError(response.data, response.statusCode), isError: true);
        return;
      }

      _nextPhoneStep();
    } on HttpServiceException catch (e) {
      if (mounted) _showSnackBar(e.message, isError: true);
    } catch (e) {
      if (mounted) _showSnackBar('Erreur réseau. Vérifiez votre connexion.', isError: true);
    }
  }

  Future<void> _verifyOtp(String phoneNumber) async {
    try {
      final response = await HttpService().post(
        '/auth/phone/otp/verify',
        data: {
          'phoneNumber': phoneNumber,
          'purpose': widget.isResetPin ? 'reset_pin' : 'login',
          'code': _otpController.text.trim(),
        },
      );

      if (!mounted) return;

      if (response.statusCode == 429) {
        final retryAfter = response.data['retryAfter'] ?? 60;
        _startCountdown(retryAfter is int ? retryAfter : int.tryParse(retryAfter.toString()) ?? 60);
        _showSnackBar(_extractResponseError(response.data, 429), isError: true);
        return;
      }

      if (!HttpService.isSuccessStatus(response.statusCode)) {
        _showSnackBar(_extractResponseError(response.data, response.statusCode), isError: true);
        return;
      }

      final data = response.data as Map<String, dynamic>;
      _otpToken = (data['otpToken'] ?? data['otp_token'])?.toString();
      _nextPhoneStep();
    } on HttpServiceException catch (e) {
      if (mounted) _showSnackBar(e.message, isError: true);
    } catch (e) {
      if (mounted) _showSnackBar('Code OTP invalide ou expiré.', isError: true);
    }
  }

  Future<void> _loginWithPin(String phoneNumber) async {
    if (_otpToken == null) {
      _showSnackBar('Erreur: Token OTP manquant', isError: true);
      return;
    }

    try {
      final authService = AuthService(dio: HttpService().dio);
      final result = await authService.loginWithOtp(
        phoneNumber: phoneNumber,
        pin: _pinController.text.trim(),
        otpToken: _otpToken!,
      );

      if (!mounted) return;

      if (result.success && result.user != null) {
        await UserPreferences.saveUserInfo(
          phoneNumber: phoneNumber,
          userName: result.user!['name'],
          avatar: result.user!['avatar'],
        );
        navigateToMainApp(context);
      } else {
        if (result.statusCode == 429) {
          final retryAfter = result.errorData?['retryAfter'] ?? 60;
          _startCountdown(retryAfter is int ? retryAfter : int.tryParse(retryAfter.toString()) ?? 60);
          _showSnackBar(_extractResponseError(result.errorData, 429), isError: true);
        } else {
          _showSnackBar(result.error ?? 'Identifiants incorrects. Vérifiez votre PIN.', isError: true);
        }
      }
    } on HttpServiceException catch (e) {
      if (mounted) _showSnackBar(e.message, isError: true);
    } catch (e) {
      if (mounted) _showSnackBar('Erreur lors de la connexion.', isError: true);
    }
  }

  /// Extrait un message d'erreur lisible depuis la réponse, avec cas spécial 429
  String _extractResponseError(dynamic data, int? statusCode) {
    if (statusCode == 429) {
      final retryAfter = data is Map ? data['retryAfter'] : null;
      if (retryAfter != null) {
        final minutes = (retryAfter as int) ~/ 60;
        final seconds = retryAfter % 60;
        if (minutes > 0) {
          return 'Trop de tentatives. Réessayez dans $minutes min ${seconds}s.';
        }
        return 'Trop de tentatives. Réessayez dans ${seconds}s.';
      }
      return 'Trop de tentatives. Veuillez patienter avant de réessayer.';
    }
    if (statusCode == 404) {
      return 'Numéro de téléphone non reconnu. Vérifiez ou créez un compte.';
    }
    return HttpService.extractErrorMessage(
      data,
      fallback: 'Une erreur est survenue. Veuillez réessayer.',
    );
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
          widget.isResetPin ? 'Réinitialisez votre code PIN' : 'Connectez-vous pour continuer',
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
                    text: _retrySeconds > 0
                        ? 'Attendre ${_retrySeconds}s'
                        : (_phoneStep == 3 ? 'Terminer' : 'Continuer'),
                    onPressed: (_isLoading || _retrySeconds > 0)
                        ? null
                        : _onPhoneLoginPressed,
                    isLoading: _isLoading,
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
              onPressed: _isLoading
                  ? null
                  : () => _requestOtp(
                        '$_countryCode${_phoneController.text.trim()}',
                      ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Renvoyer',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: _isLoading
                      ? theme.colorScheme.outline
                      : theme.colorScheme.primary,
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
          widget.isResetPin ? 'Définissez votre nouveau PIN' : 'Entrez votre code PIN',
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.65),
          ),
        ),
        const SizedBox(height: 12),
        CustomInput(
          controller: _pinController,
          label: widget.isResetPin ? 'Nouveau PIN (6 chiffres)' : 'Code PIN (6 chiffres)',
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
        if (widget.isResetPin) ...[
          const SizedBox(height: 16),
          CustomInput(
            controller: _confirmPinController,
            label: 'Confirmez le nouveau PIN',
            hintText: '• • • • • •',
            icon: Icons.lock_reset_outlined,
            obscureText: !_confirmPinVisible,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            suffixIcon: IconButton(
              icon: Icon(
                _confirmPinVisible
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: theme.colorScheme.onSurface.withOpacity(0.4),
              ),
              onPressed: () => setState(() => _confirmPinVisible = !_confirmPinVisible),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Champ requis';
              if (v.length != 6) return '6 chiffres requis';
              if (v != _pinController.text) return 'Les PIN ne correspondent pas';
              return null;
            },
          ),
        ],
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
