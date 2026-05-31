/// Entité Subscription pure
/// Représente un abonnement dans le domaine métier
class Subscription {
  final String id;
  final String userId;
  final String planType;
  final bool isActive;
  final bool inGracePeriod;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime? cancelledAt;
  final int? amount;
  final String currency;
  final String? paymentMethod;
  final DateTime createdAt;
  final DateTime? updatedAt;
  
  const Subscription({
    required this.id,
    required this.userId,
    required this.planType,
    required this.isActive,
    required this.inGracePeriod,
    required this.startDate,
    required this.endDate,
    this.cancelledAt,
    this.amount,
    this.currency = 'XOF',
    this.paymentMethod,
    required this.createdAt,
    this.updatedAt,
  });
  
  /// Crée une copie de Subscription avec certains champs modifiés
  Subscription copyWith({
    String? id,
    String? userId,
    String? planType,
    bool? isActive,
    bool? inGracePeriod,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? cancelledAt,
    int? amount,
    String? currency,
    String? paymentMethod,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Subscription(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      planType: planType ?? this.planType,
      isActive: isActive ?? this.isActive,
      inGracePeriod: inGracePeriod ?? this.inGracePeriod,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
  
  /// Nombre de jours restants avant expiration
  int get daysRemaining {
    if (!isActive) return 0;
    final now = DateTime.now();
    if (now.isAfter(endDate)) return 0;
    return endDate.difference(now).inDays;
  }
  
  /// Vérifie si l'abonnement est expiré
  bool get isExpired => DateTime.now().isAfter(endDate);
  
  /// Vérifie si l'abonnement expire bientôt (dans 7 jours)
  bool get expiresSoon => isActive && daysRemaining <= 7 && daysRemaining > 0;
  
  /// Vérifie si l'abonnement est en période de grâce
  bool get isInGracePeriod => inGracePeriod && !isActive;
  
  /// Formate le montant
  String get formattedAmount => amount != null ? '$amount $currency' : 'N/A';
  
  /// Nom du plan en français
  String get planName {
    switch (planType.toLowerCase()) {
      case 'monthly':
        return 'Mensuel';
      case 'yearly':
        return 'Annuel';
      case 'weekly':
        return 'Hebdomadaire';
      default:
        return planType;
    }
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    
    return other is Subscription &&
      other.id == id &&
      other.userId == userId;
  }
  
  @override
  int get hashCode => id.hashCode ^ userId.hashCode;
  
  @override
  String toString() => 'Subscription(id: $id, plan: $planType, active: $isActive, daysLeft: $daysRemaining)';
}