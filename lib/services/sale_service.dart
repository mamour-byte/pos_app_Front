import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/sale.dart';
import '../models/product.dart';
import '../constant.dart';

/// Exceptions personnalisées
class AuthenticationException implements Exception {
  final String message;
  AuthenticationException(this.message);
  @override
  String toString() => 'AuthenticationException: $message';
}

class NetworkException implements Exception {
  final String message;
  NetworkException(this.message);
  @override
  String toString() => 'NetworkException: $message';
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => 'ApiException: $message';
}

/// 🔹 Récupère l'historique des ventes
Future<List<Sale>> fetchSales() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');

  if (token == null) {
    throw AuthenticationException("Token non trouvé. Veuillez vous connecter.");
  }

  final url = Uri.parse(salesURL);
  print("🚀 Requête GET vers : $url");

  try {
    final response = await http
        .get(url, headers: {
      'Authorization': 'Bearer $token',
    })
        .timeout(const Duration(seconds: 10));

    print("⬅️ Réponse : ${response.statusCode}");
    print("⬅️ Corps : ${response.body}");

    switch (response.statusCode) {
      case 200:
        try {
          final List<dynamic> jsonList = jsonDecode(response.body);
          List<Sale> sales = jsonList.map((json) => Sale.fromJson(json)).toList();

          // 🕒 Trier par date décroissante
          sales.sort((a, b) => b.date.compareTo(a.date));
          return sales;
        } catch (e) {
          throw ApiException("Erreur de format JSON : $e");
        }


      case 401:
        throw AuthenticationException("Session expirée. Veuillez vous reconnecter.");

      default:
        String errorMessage = "Erreur ${response.statusCode}";
        try {
          final Map<String, dynamic> json = jsonDecode(response.body);
          if (json.containsKey("message")) {
            errorMessage += " : ${json["message"]}";
          }
        } catch (_) {
          errorMessage += " : ${response.body}";
        }
        throw ApiException(errorMessage);
    }
  } on TimeoutException {
    throw NetworkException("Le serveur met trop de temps à répondre.");
  } on SocketException {
    throw NetworkException("Aucune connexion internet détectée.");
  } catch (e) {
    throw Exception("Erreur inattendue : $e");
  }
}

/// 🔹 Envoie une vente au backend
Future<bool> submitSale(List<Product> cartItems) async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');

  if (token == null) {
    throw AuthenticationException("Token non trouvé pour soumettre la vente.");
  }

  final url = Uri.parse(salesURL);
  final products = cartItems.map((item) => {
    "productId": item.id,
    "quantity": item.quantity,
    "price": item.price,
  }).toList();

  final body = jsonEncode({"products": products});
  print("➡️ Envoi au backend : $body");

  try {
    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: body,
    ).timeout(const Duration(seconds: 10));

    print("⬅️ Code réponse : ${response.statusCode}");
    print("⬅️ Corps réponse : ${response.body}");

    if (response.statusCode == 201 || response.statusCode == 200) {
      return true;
    } else if (response.statusCode == 401) {
      throw AuthenticationException("Non autorisé à enregistrer la vente.");
    } else {
      throw ApiException("Erreur lors de la soumission : ${response.body}");
    }
  } on TimeoutException {
    throw NetworkException("Le serveur met trop de temps à répondre.");
  } on SocketException {
    throw NetworkException("Connexion réseau échouée.");
  } catch (e) {
    throw Exception("Erreur inattendue lors de la soumission : $e");
  }
}



/// 🔹 Récupère le total des ventes de la journée
Future<double> getTodayTotalRevenue() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');

  if (token == null) {
    throw Exception("Token non trouvé. Veuillez vous reconnecter.");
  }

  final response = await http.get(
    Uri.parse(salesTodayURL),
    headers: {
      'Authorization': 'Bearer $token',
    },
  );

  print("🌐 STATUS CODE: ${response.statusCode}");
  print("📦 BODY: ${response.body}");

  if (response.statusCode == 200) {
    if (response.body.isEmpty) {
      throw Exception("La réponse est vide alors qu'un total était attendu.");
    }

    try {
      final data = jsonDecode(response.body);
      return (data['total'] ?? 0).toDouble();
    } catch (e) {
      throw Exception("Erreur lors du parsing JSON: $e");
    }
  } else if (response.statusCode == 401) {
    throw Exception("Non autorisé. Token invalide ou expiré.");
  } else {
    throw Exception("Erreur serveur: ${response.statusCode}");
  }
}
