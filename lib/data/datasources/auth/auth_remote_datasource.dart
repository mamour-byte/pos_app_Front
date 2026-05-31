import '../../../core/config/api_config.dart';
import '../../../core/error/exceptions.dart';
import '../../../services/http_service.dart';
import '../../models/auth_response_model.dart';

class AuthRemoteDataSource {
  final HttpService _http;

  AuthRemoteDataSource(this._http);

  Future<AuthResponseModel> login({
    required String email,
    required String password,
  }) async {
    print('[DEBUG] AuthRemoteDataSource.login: Posting to ${ApiEndpoints.login}');
    try {
      final response = await _http.post(
        ApiEndpoints.login,
        data: {'email': email, 'password': password},
      );
      print('[DEBUG] AuthRemoteDataSource.login: HTTP response code=${response.statusCode}');
      print('[DEBUG] AuthRemoteDataSource.login: Raw HTTP response data type=${response.data?.runtimeType}');
      
      _assertSuccess(response.statusCode, response.data);
      print('[DEBUG] AuthRemoteDataSource.login: HTTP success asserted');
      
      final parsed = AuthResponseModel.fromJson(response.data as Map<String, dynamic>);
      print('[DEBUG] AuthRemoteDataSource.login: Successfully parsed AuthResponseModel');
      return parsed;
    } catch (e) {
      print('[DEBUG] AuthRemoteDataSource.login: Failed with exception: $e');
      rethrow;
    }
  }

  Future<AuthResponseModel> register({
    required String name,
    required String email,
    required String password,
    required String companyName,
    required String companyEmail,
    required String companyAddress,
    required String companyPhone,
    required bool acceptedTerms,
  }) async {
    final response = await _http.post(
      ApiEndpoints.register,
      data: {
        'name': name,
        'email': email,
        'password': password,
        'companyName': companyName,
        'companyEmail': companyEmail,
        'companyAddress': companyAddress,
        'companyPhone': companyPhone,
        'acceptedTerms': acceptedTerms,
      },
    );
    _assertSuccess(response.statusCode, response.data);
    return AuthResponseModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<String> refreshToken(String refreshToken) async {
    final response = await _http.post(
      ApiEndpoints.refreshToken,
      data: {'refreshToken': refreshToken},
    );
    _assertSuccess(response.statusCode, response.data);
    return (response.data as Map<String, dynamic>)['accessToken'] as String;
  }

  Future<UserModel> getMe() async {
    final response = await _http.get(ApiEndpoints.authMe);
    _assertSuccess(response.statusCode, response.data);
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> logout({String? refreshToken}) async {
    await _http.post(
      ApiEndpoints.logout,
      data: refreshToken != null ? {'refreshToken': refreshToken} : null,
    );
  }

  Future<UserModel> updateProfile({
    String? name,
    String? email,
    String? password,
  }) async {
    final body = <String, dynamic>{
      if (name != null) 'name': name,
      if (email != null) 'email': email,
      if (password != null) 'password': password,
    };
    final response = await _http.patch(ApiEndpoints.authUpdate, data: body);
    _assertSuccess(response.statusCode, response.data);
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  void _assertSuccess(int? statusCode, dynamic data) {
    if (HttpService.isSuccessStatus(statusCode)) return;
    final message = HttpService.extractErrorMessage(data);
    switch (statusCode) {
      case 401:
        throw AuthException.unauthorized();
      case 403:
        throw AuthException.forbidden();
      case 400:
        throw ValidationException(message, statusCode: 400);
      default:
        throw NetworkException.serverError(statusCode: statusCode, message: message);
    }
  }
}
