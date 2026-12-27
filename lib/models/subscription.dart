class Subscription {
  final bool isActive;
  final bool inGracePeriod;
  final String status;
  final String? plan;
  final int? daysLeft;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? gracePeriodEndDate;
  final double? amount;
  final String? reason;

  Subscription({
    required this.isActive,
    required this.inGracePeriod,
    required this.status,
    this.plan,
    this.daysLeft,
    this.startDate,
    this.endDate,
    this.gracePeriodEndDate,
    this.amount,
    this.reason,
  });

  factory Subscription.fromJson(Map<String, dynamic> json) {
    return Subscription(
      isActive: json['isActive'] as bool? ?? false,
      inGracePeriod: json['inGracePeriod'] as bool? ?? false,
      status: json['status'] as String? ?? 'unknown',
      plan: json['plan'] as String?,
      daysLeft: json['daysLeft'] as int?,
      startDate: json['startDate'] != null 
          ? DateTime.parse(json['startDate'] as String) 
          : null,
      endDate: json['endDate'] != null 
          ? DateTime.parse(json['endDate'] as String) 
          : null,
      gracePeriodEndDate: json['gracePeriodEndDate'] != null 
          ? DateTime.parse(json['gracePeriodEndDate'] as String) 
          : null,
      amount: json['amount'] != null 
          ? (json['amount'] as num).toDouble() 
          : null,
      reason: json['reason'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isActive': isActive,
      'inGracePeriod': inGracePeriod,
      'status': status,
      if (plan != null) 'plan': plan,
      if (daysLeft != null) 'daysLeft': daysLeft,
      if (startDate != null) 'startDate': startDate!.toIso8601String(),
      if (endDate != null) 'endDate': endDate!.toIso8601String(),
      if (gracePeriodEndDate != null) 'gracePeriodEndDate': gracePeriodEndDate!.toIso8601String(),
      if (amount != null) 'amount': amount,
      if (reason != null) 'reason': reason,
    };
  }

  bool get isExpired => !isActive && status == 'expired';
  bool get isSuspended => !isActive && status == 'suspended';
  bool get hasNoSubscription => !isActive && status == 'no_subscription';
  bool get isPaymentPending => !isActive && status == 'payment_pending';
  
  bool get isTrial => plan == 'trial';
  bool get isMonthly => plan == 'monthly';
  bool get isQuarterly => plan == 'quarterly';
  bool get isYearly => plan == 'yearly';
  
  bool get hasAdvancedReports => !isTrial;
}

class SubscriptionPayment {
  final String id;
  final String status;
  final int? minutesElapsed;
  final bool? canRetry;

  SubscriptionPayment({
    required this.id,
    required this.status,
    this.minutesElapsed,
    this.canRetry,
  });

  factory SubscriptionPayment.fromJson(Map<String, dynamic> json) {
    return SubscriptionPayment(
      id: json['paymentId'] as String? ?? json['id'] as String? ?? '',
      status: json['status'] as String? ?? 'unknown',
      minutesElapsed: json['minutesElapsed'] as int?,
      canRetry: json['canRetry'] as bool?,
    );
  }

  bool get isPending => status == 'pending';
  bool get isCompleted => status == 'completed';
  bool get isFailed => status == 'failed';
  bool get isCancelled => status == 'cancelled';
}

class SubscriptionResponse {
  final Subscription subscription;
  final SubscriptionPayment payment;
  final Map<String, dynamic>? paymentResult;
  final String message;
  final String status;

  SubscriptionResponse({
    required this.subscription,
    required this.payment,
    this.paymentResult,
    required this.message,
    required this.status,
  });

  factory SubscriptionResponse.fromJson(Map<String, dynamic> json) {
    return SubscriptionResponse(
      subscription: Subscription.fromJson(
        json['subscription'] as Map<String, dynamic>? ?? {},
      ),
      payment: SubscriptionPayment.fromJson(
        json['payment'] as Map<String, dynamic>? ?? {},
      ),
      paymentResult: json['paymentResult'] as Map<String, dynamic>?,
      message: json['message'] as String? ?? '',
      status: json['status'] as String? ?? 'unknown',
    );
  }
}
