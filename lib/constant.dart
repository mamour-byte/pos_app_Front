import 'core/config/api_config.dart';

// URLs — utiliser ApiConfig.baseUrl + ApiEndpoints.xxx à la place
const baseURL = 'http://192.168.1.39:3000';

// Erreurs — utiliser ApiConfig.errUnknown / errServer / errUnauthorized
const somethingWentWrong = ApiConfig.errUnknown;
const serverError = ApiConfig.errServer;
const unauthorized = ApiConfig.errUnauthorized;

