import 'dart:convert';
import '../constant.dart';
import '../models/api_response.dart';
import 'package:http/http.dart' as http ;
import '../models/user.dart';
import 'package:shared_preferences/shared_preferences.dart';


// login
Future<APIResponse> login(String email, String password) async {
  APIResponse apiResponse = APIResponse();
  try {
    final response = await http.post(
      Uri.parse(loginURL),
      headers: {'Accept': 'application/json'},
      body: {'email': email, 'password': password},
    );


    print('STATUS CODE: ${response.statusCode}');
    print('BODY: ${response.body}');

    switch (response.statusCode) {
      case 200:
      case 201:
        final user = User.fromJson(jsonDecode(response.body));
        apiResponse.data = user;

        // === ENREGISTREMENT DU TOKEN ===
        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', user.token!);
        await prefs.setString('UserId', user.id!);


        break;

      case 422:
        final errors = jsonDecode(response.body)['error'];
        apiResponse.error = errors[errors.keys.elementAt(0)][0];
        break;

      case 403 :
        apiResponse.error = jsonDecode(response.body)['message'];
        break;

      default:
        apiResponse.error = somethingWentWrong;
        break ;
    }
  } catch (e) {
    print("Erreur attrapée: $e");
    apiResponse.error = somethingWentWrong;
  }
  return apiResponse;
}


// register
Future<APIResponse> registerUser({
  required String name,
  required String email,
  required String password,
  required String companyName,
  required String companyEmail,
  required String companyAddress,
  required String companyPhone,
  required bool acceptedTerms,
}) async {
  APIResponse apiResponse = APIResponse();

  try {
    final response = await http.post(
      Uri.parse('$baseURL/auth/register'), // Assure-toi que ce chemin est correct
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        "name": name,
        "email": email,
        "password": password,
        "companyName": companyName,
        "companyEmail": companyEmail,
        "companyAddress": companyAddress,
        "companyPhone": companyPhone,
        "acceptedTerms": acceptedTerms,
      }),
    );

    print('REGISTER Statut CODE: ${response.statusCode}');
    print('REGISTER BODY: ${response.body}');

    if (response.statusCode == 201) {
      // ✅ Inscription réussie
      apiResponse.data = jsonDecode(response.body);
    } else {
      // ❌ Erreur du backend
      final body = jsonDecode(response.body);
      apiResponse.error = body['message'] ?? "Erreur d'inscription";
    }
  } catch (e) {
    // ❌ Erreur réseau
    apiResponse.error = "Erreur de connexion";
  }

  return apiResponse;
}




// get User Details
Future<APIResponse> getUserDetail() async {
  APIResponse apiResponse = APIResponse();
  try {
    String token = await getToken();
    final response = await http.get(
      Uri.parse(userURL),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
    print("🌐 STATUS CODE GET USER: ${response.statusCode}");
    print("📦 BODY: ${response.body}");

    if (response.statusCode == 200) {
      final dynamic jsonBody = jsonDecode(response.body);
      if (jsonBody is Map<String, dynamic>) {
        apiResponse.data = User.fromJsonWithoutToken(jsonBody);
      } else {
        throw const FormatException("Réponse JSON inattendue");
      }
    } else if (response.statusCode == 422) {
      final errors = jsonDecode(response.body)['error'];
      apiResponse.error = errors[errors.keys.elementAt(0)][0];
    } else if (response.statusCode == 403) {
      apiResponse.error = jsonDecode(response.body)['message'];
    } else {
      apiResponse.error = somethingWentWrong;
    }
  } catch (e) {
    print("Erreur lors du getUserDetail: $e");
    apiResponse.error = somethingWentWrong;
  }
  return apiResponse;
}




// get token
Future<String> getToken() async {
  SharedPreferences pref = await SharedPreferences.getInstance();
  String? token = pref.getString('token');
  print('Token récupéré: $token');
  return token ?? '';
}


// get user id
Future<String> getId() async {
  SharedPreferences pref = await SharedPreferences.getInstance();
  return pref.getString('UserId') ?? '';
}


// logout
Future<bool> logout() async {
  SharedPreferences pref = await SharedPreferences.getInstance();
  return await pref.remove('token');
}


Future<bool> updateUserProfile({required String name, required String email, required String companyName, required String companyAddress}) async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');

  if (token == null) return false;

  final response = await http.patch(
    Uri.parse(updateProfileURL),
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    },
    body: jsonEncode(
        {
          "name": name,
          "email": email,
          "companyName": companyName,
          "companyAddress": companyAddress,

        }
    ),
  );

  return response.statusCode == 200;
}


