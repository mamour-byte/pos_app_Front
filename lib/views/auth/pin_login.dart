import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../presentation/providers/providers.dart';
import '../../main.dart';

class PinLoginPage extends ConsumerStatefulWidget {
  final String userName;
  final String? userAvatar; // URL optionnelle
  final String phoneNumber; // Numéro de téléphone requis

  const PinLoginPage({
    super.key,
    required this.userName,
    this.userAvatar,
    required this.phoneNumber,
  });

  @override
  ConsumerState<PinLoginPage> createState() => _PinLoginPageState();
}

class _PinLoginPageState extends ConsumerState<PinLoginPage>
    with TickerProviderStateMixin {
  static const int _pinLength = 6;
  final LocalAuthentication _localAuth = LocalAuthentication();

  String _pin = '';
  bool _hasError = false;
  bool _biometricAvailable = false;
  BiometricType? _biometricType; // face / fingerprint / iris

  // Animations
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  late AnimationController _dotController;

  @override
  void initState() {
    super.initState();

    // Shake animation on wrong PIN
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -12), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -12, end: 12), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 12, end: -8), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -8, end: 8), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8, end: 0), weight: 1),
    ]).animate(CurvedAnimation(parent: _shakeController, curve: Curves.linear));

    // Dot fill animation
    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );

    _checkBiometrics();
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _dotController.dispose();
    super.dispose();
  }

  // ─── Biometrics ──────────────────────────────────────────────────────────────

  Future<void> _checkBiometrics() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();

      if (!canCheck || !isDeviceSupported) return;

      final availableBiometrics = await _localAuth.getAvailableBiometrics();

      if (!mounted) return;
      setState(() {
        _biometricAvailable = availableBiometrics.isNotEmpty;
        if (availableBiometrics.contains(BiometricType.face)) {
          _biometricType = BiometricType.face;
        } else if (availableBiometrics.contains(BiometricType.fingerprint)) {
          _biometricType = BiometricType.fingerprint;
        } else if (availableBiometrics.isNotEmpty) {
          _biometricType = availableBiometrics.first;
        }
      });

      // Auto-trigger biometric after short delay
      if (_biometricAvailable) {
        await Future.delayed(const Duration(milliseconds: 600));
        if (mounted) _authenticate();
      }
    } catch (_) {
      // Biometric non disponible sur cet appareil
    }
  }

  Future<void> _authenticate() async {
    if (!_biometricAvailable) return;
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Confirmer votre identité',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (authenticated && mounted) {
        _onSuccess();
      }
    } on PlatformException {
      // Ignoré — l'utilisateur peut utiliser le PIN
    }
  }

  // ─── PIN Logic ────────────────────────────────────────────────────────────────

  void _onKeyPressed(String key) {
    if (_pin.length >= _pinLength) return;
    HapticFeedback.lightImpact();
    setState(() {
      _hasError = false;
      _pin += key;
    });
    if (_pin.length == _pinLength) {
      Future.delayed(const Duration(milliseconds: 120), _verifyPin);
    }
  }

  void _onDelete() {
    if (_pin.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _hasError = false;
    });
  }

  Future<void> _verifyPin() async {
    await ref
        .read(authProvider.notifier)
        .loginWithPin(phoneNumber: widget.phoneNumber, pin: _pin);

    if (!mounted) return;

    final state = ref.read(authProvider);
    if (state.isAuthenticated) {
      _onSuccess();
    } else {
      HapticFeedback.heavyImpact();
      setState(() => _hasError = true);
      await _shakeController.forward(from: 0);
      await Future.delayed(const Duration(milliseconds: 200));
      if (mounted) {
        setState(() {
          _pin = '';
          _hasError = false;
        });
      }
    }
  }

  Future<void> _onSuccess() async {
    HapticFeedback.mediumImpact();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MainApp()),
    );
  }

  // ─── Widgets ──────────────────────────────────────────────────────────────────

  String get _initials {
    final parts = widget.userName.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return widget.userName
        .substring(0, widget.userName.length.clamp(0, 2))
        .toUpperCase();
  }

  Widget _buildAvatar(ThemeData theme) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: theme.colorScheme.primary.withOpacity(0.1),
            border: Border.all(
              color: theme.colorScheme.primary.withOpacity(0.2),
              width: 1.5,
            ),
          ),
          child: widget.userAvatar != null
              ? ClipOval(
                  child: Image.network(
                    widget.userAvatar!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _buildInitials(theme),
                  ),
                )
              : _buildInitials(theme),
        ),
        const SizedBox(height: 14),
        Text(
          widget.userName,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _biometricAvailable
              ? _biometricType == BiometricType.face
                    ? 'Face ID ou code PIN'
                    : 'Empreinte ou code PIN'
              : 'Entrez votre code PIN',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.45),
          ),
        ),
      ],
    );
  }

  Widget _buildInitials(ThemeData theme) {
    return Center(
      child: Text(
        _initials,
        style: theme.textTheme.titleLarge?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildPinDots(ThemeData theme) {
    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_shakeAnimation.value, 0),
          child: child,
        );
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(_pinLength, (i) {
          final filled = i < _pin.length;
          final isError = _hasError;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutBack,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            width: filled ? 14 : 12,
            height: filled ? 14 : 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isError
                  ? theme.colorScheme.error
                  : filled
                  ? theme.colorScheme.primary
                  : Colors.transparent,
              border: Border.all(
                color: isError
                    ? theme.colorScheme.error
                    : filled
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline.withOpacity(0.4),
                width: 1.5,
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildKeypad(ThemeData theme) {
    final keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
    ];

    return Column(
      children: [
        ...keys.map(
          (row) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: row.map((key) => _buildKey(key, theme)).toList(),
            ),
          ),
        ),
        // Dernière rangée : biométrie | 0 | effacer
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildBiometricKey(theme),
            _buildKey('0', theme),
            _buildDeleteKey(theme),
          ],
        ),
      ],
    );
  }

  Widget _buildKey(String value, ThemeData theme) {
    return GestureDetector(
      onTap: () => _onKeyPressed(value),
      child: Container(
        width: 76,
        height: 76,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: theme.colorScheme.surfaceVariant.withOpacity(0.35),
        ),
        child: Center(
          child: Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w400,
              color: theme.colorScheme.onSurface,
              letterSpacing: -0.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBiometricKey(ThemeData theme) {
    if (!_biometricAvailable) {
      return const SizedBox(width: 76, height: 76, child: SizedBox());
    }

    final icon = _biometricType == BiometricType.face
        ? Icons.face_outlined
        : Icons.fingerprint_outlined;

    return GestureDetector(
      onTap: _authenticate,
      child: Container(
        width: 76,
        height: 76,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        child: Center(
          child: Icon(
            icon,
            size: 28,
            color: theme.colorScheme.primary.withOpacity(0.8),
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteKey(ThemeData theme) {
    return GestureDetector(
      onTap: _onDelete,
      onLongPress: () {
        HapticFeedback.mediumImpact();
        setState(() => _pin = '');
      },
      child: Container(
        width: 76,
        height: 76,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        child: Center(
          child: Icon(
            Icons.backspace_outlined,
            size: 22,
            color: theme.colorScheme.onSurface.withOpacity(0.55),
          ),
        ),
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(flex: 2),
              _buildAvatar(theme),
              const Spacer(flex: 2),
              _buildPinDots(theme),
              const Spacer(flex: 3),
              _buildKeypad(theme),
              const Spacer(flex: 1),
              // Lien "Autre compte"
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Utiliser un autre compte',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
