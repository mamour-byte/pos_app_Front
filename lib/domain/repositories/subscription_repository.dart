import '../entities/subscription.dart';
import '../../core/error/failures.dart';

/// Repository pour la gestion des abonnements
/// Interface définissant les opérations sur les abonnements
abstract class SubscriptionRepository {
  /// Récupère le statut de l'abonnement de l'utilisateur actuel
  /// 
  /// Retourne [Subscription] si succès
  /// Retourne [ResourceFailure.notFound] si pas d'abonnement
  /// Retourne [AuthFailure] si non autorisé
  Future<Either<Failure, Subscription>> getSubscriptionStatus();
  
  /// Souscrit à un plan d'abonnement
  /// 
  /// [planType] - Type de plan (mensuel, annuel, etc.)
  /// [paymentMethod] - Méthode de paiement (wave, orangeMoney, etc.)
  /// [phoneNumber] - Numéro de téléphone pour le paiement
  /// 
  /// Retourne [String] URL de paiement si succès
  /// Retourne [ValidationFailure] si données invalides
  /// Retourne [PaymentException] si échec paiement
  Future<Either<Failure, String>> subscribe({
    required String planType,
    required String paymentMethod,
    required String phoneNumber,
  });
  
  /// Annule l'abonnement actuel
  /// 
  /// Retourne [Subscription] mis à jour si succès
  /// Retourne [SubscriptionFailure] si échec
  Future<Either<Failure, Subscription>> cancelSubscription();
  
  /// Renouvelle l'abonnement
  /// 
  /// [paymentMethod] - Méthode de paiement
  /// [phoneNumber] - Numéro de téléphone
  /// 
  /// Retourne [Subscription] renouvelé si succès
  Future<Either<Failure, Subscription>> renewSubscription({
    required String paymentMethod,
    required String phoneNumber,
  });
  
  /// Récupère l'historique des abonnements
  /// 
  /// Retourne [List<Subscription>] si succès
  Future<Either<Failure, List<Subscription>>> getSubscriptionHistory();
  
  /// Met à jour les informations de paiement
  /// 
  /// [paymentMethod] - Nouvelle méthode de paiement
  /// [phoneNumber] - Numéro de téléphone
  /// 
  /// Retourne [void] si succès
  Future<Either<Failure, void>> updatePaymentMethod({
    required String paymentMethod,
    required String phoneNumber,
  });
  
  /// Vérifie si l'abonnement est actif
  /// 
  /// Retourne [bool] true si actif
  /// Retourne [bool] false si inactif ou erreur
  Future<bool> isSubscriptionActive();
  
  /// Récupère les jours restants avant expiration
  /// 
  /// Retourne [int] nombre de jours restants
  /// Retourne [null] si pas d'abonnement
  Future<int?> getDaysRemaining();
}

typedef Either<L, R> = ({L left, R right});