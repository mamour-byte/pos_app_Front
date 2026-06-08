import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../core/security/auth_service.dart';
import '../../core/security/device_service.dart';
import '../../core/security/pin_service.dart';
import '../../core/security/auth_storage.dart';
import '../../core/security/pin_attempts_service.dart';
import '../../services/http_service.dart';

class PinForgotScreen extends ConsumerStatefulWidget {
  const PinForgotScreen({super.key});

  @override
  ConsumerState<PinForgotScreen> createState() => _PinForgotScreenState();
}

class _PinForgotScreenState extends ConsumerState<PinForgotScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _newPinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  final String _countryCode = '+221';

  int _step = 1; // 1: Phone, 2: OTP, 3: New PIN
  String? _otpToken;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _requestOtp() async {
    if (_phoneController.text.isEmpty) {
      setState(() => _errorMessage = 'Numéro de téléphone requis');
      return;
    }

    setState(() => _isLoading = true);
    _errorMessage = null;

    try {
      final response = await HttpService().post(
        '/auth/phone/otp/request',
        data: {
          'phoneNumber': '$_countryCode${_phoneController.text.trim()}',
          'purpose': 'reset_pin',
        },
      );

      if (HttpService.isSuccessStatus(response.statusCode)) {
        setState(() {
          _step = 2;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = HttpService.extractErrorMessage(response.data);
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur lors de la demande OTP';
        _isLoading = false;
      });
    }
  }

  Future<void> _verifyOtp() async {
    if (_otpController.text.isEmpty) {
      setState(() => _errorMessage = 'Code OTP requis');
      return;
    }

    setState(() => _isLoading = true);
    _errorMessage = null;

    try {
      final response = await HttpService().post(
        '/auth/phone/otp/verify',
        data: {
          'phoneNumber': '$_countryCode${_phoneController.text.trim()}',
          'purpose': 'reset_pin',
          'code': _otpController.text.trim(),
        },
      );

      if (HttpService.isSuccessStatus(response.statusCode)) {
        setState(() {
          final data = response.data as Map<String, dynamic>;
          _otpToken = (data['otpToken'] ?? data['otp_token'])?.toString();
          _step = 3;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = HttpService.extractErrorMessage(response.data);
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Code OTP invalide';
        _isLoading = false;
      });
    }
  }

  Future<void> _resetPin() async {
    if (_newPinController.text.isEmpty || _newPinController.text.length < 4) {
      setState(
        () => _errorMessage = 'Le PIN doit contenir au moins 4 chiffres',
      );
      return;
    }

    if (_newPinController.text != _confirmPinController.text) {
      setState(() => _errorMessage = 'Les PIN ne correspondent pas');
      return;
    }

    setState(() => _isLoading = true);
    _errorMessage = null;

    try {
      final authService = AuthService(dio: HttpService().dio);
      final result = await authService.resetPin(
        phoneNumber: '$_countryCode${_phoneController.text.trim()}',
        newPin: _newPinController.text.trim(),
        otpToken: _otpToken!,
      );

      if (result.success) {
        // Clear failed attempts
        await PinAttemptsService.clearAttempts();

        if (!mounted) return;
        Navigator.pop(context);
      } else {
        setState(() {
          _errorMessage = result.error ?? 'Erreur lors de la réinitialisation';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur lors de la réinitialisation';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text('Réinitialiser le PIN'),
        backgroundColor: colors.surface,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_reset, size: 80, color: colors.primary),
                const SizedBox(height: 32),
                Text(
                  _step == 1
                      ? 'Entrez votre numéro'
                      : _step == 2
                      ? 'Entrez le code OTP'
                      : 'Choisissez un nouveau PIN',
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),
                _buildStepContent(colors),
                const SizedBox(height: 24),
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(color: colors.error, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ),
                _buildActionButton(colors),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepContent(ColorScheme colors) {
    switch (_step) {
      case 1:
        return TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: 'Numéro de téléphone',
            prefixText: '+221 ',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: colors.surfaceVariant.withOpacity(0.3),
          ),
        );
      case 2:
        return TextField(
          controller: _otpController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: InputDecoration(
            labelText: 'Code OTP',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: colors.surfaceVariant.withOpacity(0.3),
          ),
        );
      case 3:
        return Column(
          children: [
            TextField(
              controller: _newPinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              decoration: InputDecoration(
                labelText: 'Nouveau PIN',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: colors.surfaceVariant.withOpacity(0.3),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _confirmPinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              decoration: InputDecoration(
                labelText: 'Confirmer le PIN',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: colors.surfaceVariant.withOpacity(0.3),
              ),
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildActionButton(ColorScheme colors) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _getAction(),
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                _step == 1
                    ? 'Envoyer OTP'
                    : _step == 2
                    ? 'Vérifier'
                    : 'Réinitialiser',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }

  VoidCallback? _getAction() {
    switch (_step) {
      case 1:
        return _requestOtp;
      case 2:
        return _verifyOtp;
      case 3:
        return _resetPin;
      default:
        return null;
    }
  }
}
