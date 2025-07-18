import 'package:flutter/material.dart';
import '../constant.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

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

  Future<void> fetchStatus() async {
    isLoading = true;
    notifyListeners();

    try {
      final response = await http.post(
          Uri.parse('$baseURL/subscription/status'));


      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body) as Map<String, dynamic>;

        final data = responseData['active'] as Map<String, dynamic>?; // Assurez-vous du type

        if (data != null) {
          isActive = data['isActive'] as bool?;
          inGracePeriod = data['inGracePeriod'] as bool? ?? false;
          daysLeft = data['daysLeft'] as int?;
          startDate = data['startDate'] != null ? DateTime.parse(data['startDate'] as String) : null;
          endDate = data['endDate'] != null ? DateTime.parse(data['endDate'] as String) : null;
          plan = data['plan'] as String?;
          amount = data['amount'] as int?;
        } else {
          isActive = false;
        }
      } else {

        print('Error fetching status: ${response.statusCode}');
        print('Response body: ${response.body}');
        isActive = false;
      }
    } catch (e) {
      print('Exception fetching status: $e');
      isActive = false;
    }

    isLoading = false;
    notifyListeners();
  }
}
