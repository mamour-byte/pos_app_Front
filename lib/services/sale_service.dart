import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/api_response.dart';
import '../models/sale.dart';
import '../models/product.dart';
import '../constant.dart';
import '../models/saleData.dart';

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



/// 🔹 Récupère les données de ventes d'aujourd'hui (total + nombre)
Future<SalesData> getTodayTotalRevenue() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');

  if (token == null) {
    // Si vous avez une exception personnalisée pour l'authentification
    // throw AuthenticationException("Token non trouvé. Veuillez vous connecter.");
    throw Exception("Token non trouvé. Veuillez vous connecter.");
  }

  final url = Uri.parse(salesTodayURL); // Assurez-vous que salesTodayURL est défini dans constant.dart
  print("🚀 Requête GET (Today) vers : $url");

  try {
    final response = await http.get(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json', // C'est une bonne pratique
      },
    ).timeout(const Duration(seconds: 15)); // Augmenter légèrement le timeout si nécessaire

    print("⬅️ Réponse (Today) : ${response.statusCode}");
    print("📦 Corps (Today) : ${response.body}");

    switch (response.statusCode) {
      case 200:
        if (response.body.isEmpty) {
          print("⚠️ La réponse pour les revenus d'aujourd'hui est vide (200 OK). Retour de valeurs par défaut.");
          return SalesData(total: 0.0, count: 0);
        }
        try {
          final data = jsonDecode(response.body);
          return SalesData.fromJson(data);
        } catch (e) {
          print("❌ Erreur de parsing JSON (Today) : $e");
          throw Exception("Erreur de format JSON (Today) : $e");
        }
      case 401:

        throw Exception("Non autorisé (Today). Token invalide ou expiré.");
      case 404:
        print("⚠️ Aucune vente trouvée pour aujourd'hui (404). Retour de valeurs par défaut.");
        return SalesData(total: 0.0, count: 0);
      default:
        String errorMessage = "Erreur serveur (Today) ${response.statusCode}";
        try {
          final Map<String, dynamic> json = jsonDecode(response.body);
          if (json.containsKey("message")) {
            errorMessage += " : ${json["message"]}";
          }
        } catch (_) {
          // Le corps n'est pas du JSON ou est vide
          errorMessage += " : ${response.body.isNotEmpty ? response.body : 'Aucun message du serveur'}";
        }
        // throw ApiException(errorMessage);
        throw Exception(errorMessage);
    }
      } on TimeoutException {
        print("⏰ Timeout lors de la récupération des revenus d'aujourd'hui.");

        throw Exception("Le serveur met trop de temps à répondre (Today).");
      } on SocketException {
        print("🔌 Erreur réseau (SocketException) lors de la récupération des revenus d'aujourd'hui.");
        // throw NetworkException("Aucune connexion internet détectée (Today).");
        throw Exception("Aucune connexion internet détectée (Today).");
      } catch (e) {
        // Pour toute autre exception non gérée spécifiquement
        print("❌ Erreur inattendue dans getTodayTotalRevenue : $e");
        throw Exception("Erreur inattendue (Today) : $e");
      }
    }

/// 🔹 Récupère les données de ventes du mois (total + nombre)
Future<SalesData> getMonthlyTotalRevenue() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');

  if (token == null) {
    // throw AuthenticationException("Token non trouvé. Veuillez vous connecter.");
    throw Exception("Token non trouvé. Veuillez vous connecter.");
  }

  // Assurez-vous que baseURL est défini dans constant.dart
  final url = Uri.parse('$baseURL/sales/monthly-total');
  print("🚀 Requête GET (Month) vers : $url");

  try {
    final response = await http.get(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json', // C'est une bonne pratique
      },
    ).timeout(const Duration(seconds: 15));

    print("⬅️ Réponse (Month) : ${response.statusCode}");
    print("📦 Corps (Month) : ${response.body}");

    switch (response.statusCode) {
      case 200:
        if (response.body.isEmpty) {
          print("⚠️ La réponse pour les revenus mensuels est vide (200 OK). Retour de valeurs par défaut.");
          return SalesData(total: 0.0, count: 0);
        }
        try {
          final data = jsonDecode(response.body);
          return SalesData.fromJson(data);
        } catch (e) {
          print("❌ Erreur de parsing JSON (Month) : $e");
          // throw ApiException("Erreur de format JSON (Month) : $e");
          throw Exception("Erreur de format JSON (Month) : $e");
        }
      case 401:
      // throw AuthenticationException("Non autorisé (Month). Token invalide ou expiré.");
        throw Exception("Non autorisé (Month). Token invalide ou expiré.");
      case 404:
        print("⚠️ Aucune vente trouvée pour le mois (404). Retour de valeurs par défaut.");
        return SalesData(total: 0.0, count: 0);
      default:
        String errorMessage = "Erreur serveur (Month) ${response.statusCode}";
        try {
          final Map<String, dynamic> json = jsonDecode(response.body);
          if (json.containsKey("message")) {
            errorMessage += " : ${json["message"]}";
          }
        } catch (_) {
          errorMessage += " : ${response.body.isNotEmpty ? response.body : 'Aucun message du serveur'}";
        }
        // throw ApiException(errorMessage);
        throw Exception(errorMessage);
    }
      } on TimeoutException {
        print("⏰ Timeout lors de la récupération des revenus mensuels.");
        // throw NetworkException("Le serveur met trop de temps à répondre (Month).");
        throw Exception("Le serveur met trop de temps à répondre (Month).");
      } on SocketException {
        print("🔌 Erreur réseau (SocketException) lors de la récupération des revenus mensuels.");
        // throw NetworkException("Aucune connexion internet détectée (Month).");
        throw Exception("Aucune connexion internet détectée (Month).");
      } catch (e) {
        print("❌ Erreur inattendue dans getMonthlyTotalRevenue : $e");
        throw Exception("Erreur inattendue (Month) : $e");
      }
}


  Future<APIResponse> getWeeklySalesSummary() async {
    APIResponse apiResponse = APIResponse();

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        apiResponse.error = "Token non trouvé. Veuillez vous reconnecter.";
        return apiResponse;
      }

      final response = await http.get(
        Uri.parse(salesWeeklyURL), // Exemple: "$baseURL/sales/weekly-summary"
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      print("📊 Weekly Sales: ${response.statusCode}");
      print("📦 Body: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        apiResponse.data = data; // `data['days']` contiendra les montants
      } else {
        final body = jsonDecode(response.body);
        apiResponse.error = body['message'] ?? 'Erreur serveur';
      }
    } catch (e) {
      print("❌ Erreur getWeeklySalesSummary: $e");
      apiResponse.error = "Erreur réseau ou interne.";
    }

    return apiResponse;
  }


Future<APIResponse> getMonthlyRevenueSummary() async {
  APIResponse apiResponse = APIResponse();

  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseURL/sales/monthly-revenue-summary'),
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
