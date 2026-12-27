import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flow/models/subscription.dart';
import 'package:flow/services/subscription_service.dart';

// Provider pour le statut de l'abonnement
final subscriptionProvider = FutureProvider<Subscription>((ref) async {
  return fetchSubscriptionStatus();
});

// Provider pour vérifier si l'abonnement est actif
final isSubscriptionActiveProvider = Provider<bool>((ref) {
  final subscriptionAsync = ref.watch(subscriptionProvider);
  return subscriptionAsync.when(
    data: (subscription) => subscription.isActive,
    loading: () => false,
    error: (_, __) => false,
  );
});

// Provider pour vérifier si l'abonnement est en période de grâce
final isInGracePeriodProvider = Provider<bool>((ref) {
  final subscriptionAsync = ref.watch(subscriptionProvider);
  return subscriptionAsync.when(
    data: (subscription) => subscription.inGracePeriod,
    loading: () => false,
    error: (_, __) => false,
  );
});

// Provider pour vérifier si l'abonnement a les rapports avancés
final hasAdvancedReportsProvider = Provider<bool>((ref) {
  final subscriptionAsync = ref.watch(subscriptionProvider);
  return subscriptionAsync.when(
    data: (subscription) => subscription.hasAdvancedReports,
    loading: () => false,
    error: (_, __) => false,
  );
});

// Provider pour le plan d'abonnement
final subscriptionPlanProvider = Provider<String?>((ref) {
  final subscriptionAsync = ref.watch(subscriptionProvider);
  return subscriptionAsync.when(
    data: (subscription) => subscription.plan,
    loading: () => null,
    error: (_, __) => null,
  );
});

// Provider pour les jours restants
final daysLeftProvider = Provider<int?>((ref) {
  final subscriptionAsync = ref.watch(subscriptionProvider);
  return subscriptionAsync.when(
    data: (subscription) => subscription.daysLeft,
    loading: () => null,
    error: (_, __) => null,
  );
});
