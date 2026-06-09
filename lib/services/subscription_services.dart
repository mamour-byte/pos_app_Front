import '../models/api_response.dart';
import 'http_service.dart';

/// Souscrit à un plan d'abonnement
Future<APIResponse> subscribeToPlan({
  required String planType,
  required String phoneNumber,
}) async {
  final apiResponse = APIResponse();

  try {
    final response = await HttpService().post(
      '/subscription/subscribe',
      data: {
        'plan': planType,
        'phone_number': phoneNumber,
      },
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = response.data;
      if (data is Map<String, dynamic> && data['url'] != null) {
        apiResponse.data = data['url'] as String;
      } else {
        apiResponse.error = "URL de redirection manquante dans la réponse.";
      }
    } else {
      apiResponse.error = HttpService.extractErrorMessage(
        response.data,
        fallback: 'Erreur lors de la souscription (${response.statusCode})',
      );
    }
  } on HttpServiceException catch (error) {
    apiResponse.error = error.message;
  } catch (e) {
    apiResponse.error = "Une erreur inattendue est survenue : $e";
  }

  return apiResponse;
}

/// Récupère le résumé des abonnements (optionnel, si besoin ailleurs)
Future<APIResponse> getSubscriptionDetails() async {
  final apiResponse = APIResponse();
  try {
    final response = await HttpService().get('/subscription/status');
    if (response.statusCode == 200) {
      apiResponse.data = response.data;
    } else {
      apiResponse.error = HttpService.extractErrorMessage(response.data);
    }
  } catch (e) {
    apiResponse.error = e.toString();
  }
  return apiResponse;
}
