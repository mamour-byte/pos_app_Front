import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pos_app/services/user_services.dart';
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

      // Conversion + filtre des produits actifs
      final allProducts = jsonData.map((item) => Product.fromJson(item)).toList();
      final activeProducts = allProducts.where((product) => product.isActive == true).toList();

      apiResponse.data = activeProducts;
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


Future<bool> updateProduct(Product product) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      print("❌ Aucun token trouvé.");
      return false;
    }

    final url = Uri.parse('http://10.0.2.2:3000/products/${product.id}');

    final response = await http.patch(
      url,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': product.name,
        'price': product.price,
        'stock': product.stock,
      }),
    );

    print("🔁 PATCH Product: ${response.statusCode}");
    print("📦 Body: ${response.body}");

    return response.statusCode == 200;
  } catch (e) {
    print("❌ Erreur updateProduct: $e");
    return false;
  }
}


Future<bool> archiveProduct(String productId) async {
  final token = await getToken(); // récupère le token
  final url = Uri.parse('$baseURL/products/$productId/archive');

  final response = await http.patch(
    url,
    headers: {
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    },
  );

  print("🗃️ ARCHIVE Product: ${response.statusCode}");
  print("📦 Response body: ${response.body}");

  return response.statusCode == 200;
}


Future<APIResponse> getTopSellingProducts() async {
  APIResponse apiResponse = APIResponse();

  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseURL/products/top-products'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      apiResponse.data = jsonDecode(response.body);
    } else {
      apiResponse.error = "Erreur ${response.statusCode}";
    }
  } catch (e) {
    apiResponse.error = "Erreur de connexion: $e";
  }

  return apiResponse;
}

Future<int> getProductCount() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');

  final response = await http.get(
    Uri.parse('$baseURL/products/count'),
    headers: {
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    },
  );

  if (response.statusCode == 200) {
    final json = jsonDecode(response.body);
    return json['total'] ?? 0;
  } else {
    print("Erreur récupération du nombre de produits: ${response.body}");
    return 0;
  }
}

