import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../presentation/providers/providers.dart';
import '../../services/subscription_services.dart';
import 'PaymentWebViewPage.dart';

class SubscriptionPage extends ConsumerStatefulWidget {
  const SubscriptionPage({super.key});

  @override
  ConsumerState<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends ConsumerState<SubscriptionPage>
    with SingleTickerProviderStateMixin {
  int selectedDuration = 1;
  final int pricePerMonth = 2000;
  final TextEditingController phoneController = TextEditingController();
  bool _isLoadingStatus = true;
  bool _showSubscriptionPlans = false;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSubscriptionStatus();
    });
  }

  @override
  void dispose() {
    phoneController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadSubscriptionStatus() async {
    if (!mounted) return;
    await ref.read(subscriptionProvider.notifier).fetchStatus();
    if (!mounted) return;
    setState(() => _isLoadingStatus = false);
    _fadeController.forward();
  }

  int get totalPrice => selectedDuration * pricePerMonth;

  String get planType {
    switch (selectedDuration) {
      case 1:
        return 'monthly';
      case 3:
        return 'quarterly';
      case 12:
        return 'yearly';
      default:
        return 'monthly';
    }
  }

  Future<void> subscribe(String selectedPlanType, String phoneNumber) async {
    final response = await subscribeToPlan(
      planType: selectedPlanType,
      phoneNumber: phoneNumber,
    );
    if (!mounted) return;
    if (response.error != null) {
      _showSnack(response.error!);
      return;
    }
    final redirectUrl = response.data as String?;
    if (redirectUrl == null || redirectUrl.isEmpty) {
      _showSnack('Erreur : URL de redirection non reçue');
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PaymentWebViewPage(url: redirectUrl)),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 13)),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ─── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: _buildAppBar(theme),
      body: _isLoadingStatus
          ? Center(
        child: CircularProgressIndicator(
          color: theme.colorScheme.primary,
          strokeWidth: 1.5,
        ),
      )
          : FadeTransition(
        opacity: _fadeAnimation,
        child: _buildBody(theme),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(ThemeData theme) {
    return AppBar(
      backgroundColor: theme.scaffoldBackgroundColor,
      elevation: 0,
      centerTitle: true,
      title: Text(
        'Abonnement',
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface, size: 20),
        onPressed: () => Navigator.maybePop(context),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, thickness: 1, color: theme.dividerColor),
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    final state = ref.watch(subscriptionProvider);
    final isActive = state.isActive ?? false;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isActive) ...[
            _buildStatusSection(state, theme),
            const SizedBox(height: 36),
            Divider(height: 1, thickness: 1, color: theme.dividerColor),
            const SizedBox(height: 36),
            if (state.inGracePeriod) ...[
              _buildGraceWarning(theme),
              const SizedBox(height: 28),
            ],
            if (!_showSubscriptionPlans) _buildRenewButton(theme),
          ] else ...[
            _buildInactiveStatus(theme),
            const SizedBox(height: 32),
            if (!_showSubscriptionPlans) _buildShowPlansButton(theme),
          ],
          
          // Affichage des plans (commun aux deux états si activé)
          if (_showSubscriptionPlans) ...[
            const SizedBox(height: 36),
            if (!isActive) Divider(height: 1, thickness: 1, color: theme.dividerColor),
            const SizedBox(height: 36),
            _buildSubscriptionPlans(theme),
            const SizedBox(height: 20),
            Center(
              child: TextButton(
                onPressed: () => setState(() => _showSubscriptionPlans = false),
                child: Text(
                  "Annuler",
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─── Active subscription ───────────────────────────────────────────────────

  Widget _buildStatusSection(SubscriptionState state, ThemeData theme) {
    final days = state.daysLeft ?? 0;
    final progress = (days / 30).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Status pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Actif',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Grand chiffre — élément signature
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: '$days',
                style: theme.textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1,
                  letterSpacing: -2,
                ),
              ),
              TextSpan(
                text: '  jours',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.5),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'restants sur votre abonnement',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 24),

        // Barre de progression fine
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 3,
            backgroundColor: theme.dividerColor,
            valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
          ),
        ),
      ],
    );
  }

  Widget _buildGraceWarning(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.error.withOpacity(0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.colorScheme.error.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: theme.colorScheme.error, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Votre abonnement expire bientôt. Renouvelez pour éviter toute interruption.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRenewButton(ThemeData theme) {
    return _PrimaryButton(
      label: "Renouveler l'abonnement",
      theme: theme,
      onPressed: () => setState(() => _showSubscriptionPlans = true),
    );
  }

  // ─── Inactive subscription ─────────────────────────────────────────────────

  Widget _buildInactiveStatus(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: theme.colorScheme.error.withOpacity(0.07),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            'Inactif',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.error,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Aucun abonnement\nactif',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.15,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Activez un plan pour accéder à toutes les fonctionnalités.',
          style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
        ),
      ],
    );
  }

  Widget _buildShowPlansButton(ThemeData theme) {
    return _PrimaryButton(
      label: 'Voir les plans disponibles',
      theme: theme,
      onPressed: () => setState(() => _showSubscriptionPlans = true),
    );
  }

  // ─── Plans ─────────────────────────────────────────────────────────────────

  Widget _buildSubscriptionPlans(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Choisir un plan',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        Text(
          'Sélectionnez la durée qui vous convient.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 24),

        // Sélecteur de durée
        Row(
          children: [
            _DurationPill(
              label: '1 mois',
              price: '$pricePerMonth F',
              selected: selectedDuration == 1,
              theme: theme,
              onTap: () => setState(() => selectedDuration = 1),
            ),
            const SizedBox(width: 8),
            _DurationPill(
              label: '3 mois',
              price: '${pricePerMonth * 3} F',
              selected: selectedDuration == 3,
              theme: theme,
              onTap: () => setState(() => selectedDuration = 3),
            ),
            const SizedBox(width: 8),
            _DurationPill(
              label: '1 an',
              price: '${pricePerMonth * 12} F',
              selected: selectedDuration == 12,
              theme: theme,
              onTap: () => setState(() => selectedDuration = 12),
            ),
          ],
        ),
        const SizedBox(height: 28),

        // Champ téléphone
        Text(
          'Numéro de téléphone',
          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: phoneController,
          keyboardType: TextInputType.phone,
          style: theme.textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: '+221 7X XXX XX XX',
            hintStyle: theme.textTheme.bodyMedium?.copyWith(
              color: theme.hintColor,
            ),
            prefixIcon: Icon(
              Icons.phone_outlined,
              color: theme.hintColor,
              size: 18,
            ),
            filled: true,
            fillColor: theme.cardColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: theme.dividerColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: theme.dividerColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
          ),
        ),
        const SizedBox(height: 28),

        // Total + CTA
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total', style: theme.textTheme.bodySmall),
                  const SizedBox(height: 2),
                  Text(
                    '$totalPrice FCFA',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
              _PrimaryButton(
                label: 'Payer',
                theme: theme,
                compact: true,
                onPressed: () {
                  final phone = phoneController.text.trim();
                  if (phone.isEmpty) {
                    _showSnack('Veuillez entrer un numéro de téléphone');
                    return;
                  }
                  subscribe(planType, phone);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Reusable widgets ──────────────────────────────────────────────────────────

class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final ThemeData theme;
  final bool compact;

  const _PrimaryButton({
    required this.label,
    required this.onPressed,
    required this.theme,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: compact ? null : double.infinity,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 20 : 0,
            vertical: compact ? 12 : 15,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}

class _DurationPill extends StatelessWidget {
  final String label;
  final String price;
  final bool selected;
  final ThemeData theme;
  final VoidCallback onTap;

  const _DurationPill({
    required this.label,
    required this.price,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primary
                : theme.cardColor,
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.dividerColor,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                price,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: selected
                      ? theme.colorScheme.onPrimary.withOpacity(0.7)
                      : theme.colorScheme.onSurface.withOpacity(0.5),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}