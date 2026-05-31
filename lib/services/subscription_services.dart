import 'package:flutter/material.dart';

import '../models/api_response.dart';
import 'auth_storage.dart';
import 'http_service.dart';

class SubscriptionProvider extends ChangeNotifier {
  bool isLoading = false;
  bool? isActive;
  bool inGracePeriod = false;
  DateTime? startDate;
  DateTime? endDate;
  int? daysLeft;
  int? amount;
  String? plan;

  int? durationInMonths;
  double? totalPrice;

  void setStatus(bool status) {
    isActive = status;
    notifyListeners();
  }

  Future<void> fetchStatus() async {
    isLoading = true;
    notifyListeners();

    final token = await AuthStorage.getToken();

    try {
      if (token == null || token.isEmpty) {
        isActive = false;
        isLoading = false;
        notifyListeners();
        return;
      }

      final response = await HttpService().getWithCache(
        '/subscription/status',
        cacheDuration: const Duration(minutes: 10),
      );

      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;

        isActive = data['isActive'] as bool?;
        inGracePeriod = data['inGracePeriod'] as bool? ?? false;
        daysLeft = data['daysLeft'] as int?;
        startDate = data['startDate'] != null
            ? DateTime.parse(data['startDate'] as String)
            : null;
        endDate = data['endDate'] != null
            ? DateTime.parse(data['endDate'] as String)
            : null;
        plan = data['plan'] as String?;

        final amountValue = data['amount'];
        if (amountValue is int) {
          amount = amountValue;
        } else if (amountValue is String) {
          amount = int.tryParse(amountValue);
        } else {
          amount = null;
        }
      } else {
        isActive = false;
      }
    } catch (_) {
      isActive = false;
    }

    isLoading = false;
    notifyListeners();
  }
}

Future<APIResponse> subscribeToPlan({
  required String planType,
  required String phoneNumber,
  String paymentMethod = 'wave',
}) async {
  final apiResponse = APIResponse();

  try {
    final response = await HttpService().post(
      '/subscription/subscribe',
      data: {
        'planType': planType,
        'paymentMethod': paymentMethod,
        'phoneNumber': phoneNumber,
      },
    );

    if (response.statusCode == 200) {
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final redirectUrl = data['paymentResult']?['wave_launch_url'];
        if (redirectUrl is String && redirectUrl.isNotEmpty) {
          apiResponse.data = redirectUrl;
        } else {
          apiResponse.error = 'Erreur: URL de redirection non reçue';
        }
      } else {
        apiResponse.error = 'Réponse inattendue du serveur';
      }
    } else {
      apiResponse.error = HttpService.extractErrorMessage(
        response.data,
        fallback: 'Erreur de souscription',
      );
    }
  } on HttpServiceException catch (error) {
    apiResponse.error = error.message;
  }

  return apiResponse;
}
