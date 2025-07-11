import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';
import '../models/api_response.dart';
import '../constant.dart';

Future<APIResponse> getProducts() async {

  APIResponse apiResponse = APIResponse();
  try {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseURL/products'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final List<dynamic> jsonData = jsonDecode(response.body);
      apiResponse.data = jsonData.map((item) => Product.fromJson(item)).toList();
    } else {
      print("Erreur serveur: ${response.body}");
      apiResponse.error = 'Erreur serveur';
    }
  } catch (e) {
    print("Erreur lors du getProducts: $e");
    apiResponse.error = 'Erreur de connexion';
  }
  return apiResponse;
}


Future<APIResponse> createProduct(String name, double price, int stock) async {
  APIResponse apiResponse = APIResponse();
  try {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await http.post(
      Uri.parse('$baseURL/products'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': name,
        'price': price,
        'stock': stock,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      apiResponse.data = jsonDecode(response.body);
    } else if (response.statusCode == 422) {
      final errors = jsonDecode(response.body)['error'];
      apiResponse.error = errors[errors.keys.elementAt(0)][0];
    } else {
      apiResponse.error = 'Erreur serveur';
    }
  } catch (e) {
    print("❌ Erreur createProduct: $e");
    apiResponse.error = 'Erreur de connexion';
  }

  return apiResponse;
}


