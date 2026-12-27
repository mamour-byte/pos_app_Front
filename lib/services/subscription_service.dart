import '../models/subscription.dart';
import 'http_service.dart';

class SubscriptionException implements Exception {
  final String message;
  final int? statusCode;

  SubscriptionException(this.message, {this.statusCode});

  @override
  String toString() => 'SubscriptionException: $message';
}

/// Vérifie le statut de l'abonnement
Future<Subscription> fetchSubscriptionStatus() async {
  try {
    final response = await HttpService().get('/subscription/status');

    switch (response.statusCode) {
      case 200:
        return Subscription.fromJson(response.data as Map<String, dynamic>);
      case 401:
        throw SubscriptionException(
          'Session expirée. Veuillez vous reconnecter.',
          statusCode: 401,
        );
      default:
        throw SubscriptionException(
          HttpService.extractErrorMessage(
            response.data,
            fallback: 'Erreur ${response.statusCode}',
          ),
          statusCode: response.statusCode,
        );
    }
  } on HttpServiceException catch (error) {
    throw SubscriptionException(error.message);
  }
}

/// Souscrit ou renouvelle un abonnement
Future<SubscriptionResponse> subscribe({
  required String planType,
  required String paymentMethod,
  required String phoneNumber,
}) async {
  try {
    final response = await HttpService().post(
      '/subscription/subscribe',
      data: {
        'planType': planType,
        'paymentMethod': paymentMethod,
        'phoneNumber': phoneNumber,
      },
    );

    switch (response.statusCode) {
      case 200:
      case 201:
        return SubscriptionResponse.fromJson(response.data as Map<String, dynamic>);
      case 400:
        final message = HttpService.extractErrorMessage(
          response.data,
          fallback: 'Erreur de validation',
        );
        throw SubscriptionException(message, statusCode: 400);
      case 401:
        throw SubscriptionException(
          'Session expirée. Veuillez vous reconnecter.',
          statusCode: 401,
        );
      case 403:
        throw SubscriptionException(
          'Accès refusé. Vous n\'avez pas les droits pour gérer l\'abonnement.',
          statusCode: 403,
        );
      default:
        throw SubscriptionException(
          HttpService.extractErrorMessage(
            response.data,
            fallback: 'Erreur ${response.statusCode}',
          ),
          statusCode: response.statusCode,
        );
    }
  } on HttpServiceException catch (error) {
    throw SubscriptionException(error.message);
  }
}

/// Vérifie le statut du dernier paiement
Future<SubscriptionPayment> fetchPaymentStatus() async {
  try {
    final response = await HttpService().get('/subscription/payment-status');

    switch (response.statusCode) {
      case 200:
        return SubscriptionPayment.fromJson(response.data as Map<String, dynamic>);
      case 401:
        throw SubscriptionException(
          'Session expirée. Veuillez vous reconnecter.',
          statusCode: 401,
        );
      default:
        throw SubscriptionException(
          HttpService.extractErrorMessage(
            response.data,
            fallback: 'Erreur ${response.statusCode}',
          ),
          statusCode: response.statusCode,
        );
    }
  } on HttpServiceException catch (error) {
    throw SubscriptionException(error.message);
  }
}

/// Récupère l'historique des abonnements
Future<Map<String, dynamic>> fetchSubscriptionHistory() async {
  try {
    final response = await HttpService().get('/subscription/history');

    switch (response.statusCode) {
      case 200:
        return response.data as Map<String, dynamic>;
      case 401:
        throw SubscriptionException(
          'Session expirée. Veuillez vous reconnecter.',
          statusCode: 401,
        );
      default:
        throw SubscriptionException(
          HttpService.extractErrorMessage(
            response.data,
            fallback: 'Erreur ${response.statusCode}',
          ),
          statusCode: response.statusCode,
        );
    }
  } on HttpServiceException catch (error) {
    throw SubscriptionException(error.message);
  }
}
