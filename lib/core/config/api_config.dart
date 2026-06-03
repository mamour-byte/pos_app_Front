// Configuration centralisée de l'API
// Gère les URLs et paramètres de connexion pour différents environnements

enum Environment { dev, staging, production }

class ApiConfig {
  /// Environnement actuel
  static Environment _currentEnvironment = Environment.dev;

  /// Définir l'environnement
  static void setEnvironment(Environment env) {
    _currentEnvironment = env;
  }

  /// Obtenir l'environnement actuel
  static Environment get currentEnvironment => _currentEnvironment;

  /// Base URL selon l'environnement
  static String get baseUrl {
    switch (_currentEnvironment) {
      case Environment.dev:
        return 'http://192.168.1.63:3000';
      case Environment.staging:
        return 'https://staging-api.yourdomain.com';
      case Environment.production:
        return 'https://api.yourdomain.com';
    }
  }

  /// Timeout configurations
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
  static const Duration sendTimeout = Duration(seconds: 10);

  /// Retry configuration
  static const int maxRetryAttempts = 3;
  static const Duration retryDelay = Duration(seconds: 1);

  /// Cache configurations
  static const Duration defaultCacheDuration = Duration(minutes: 30);
  static const Duration authCacheDuration = Duration(minutes: 5);
  static const Duration subscriptionCacheDuration = Duration(minutes: 10);
  static const Duration productCacheDuration = Duration(minutes: 30);

  /// Pagination defaults
  static const int defaultPage = 1;
  static const int defaultLimit = 20;
  static const int maxLimit = 100;

  /// API Version
  static const String apiVersion = 'v1';

  /// Headers par défaut
  static Map<String, String> get defaultHeaders => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'X-API-Version': apiVersion,
  };

  /// Rate limiting
  static const int rateLimitPerMinute = 100;
  static const int rateLimitPerHour = 1000;

  /// Feature flags
  static const bool enableRetry = true;
  static const bool enableCache = true;
  static const bool enableLogging = true;
  static const bool enableAnalytics = false; // À activer en production

  /// Messages d'erreur globaux
  static const String errServer = 'Erreur serveur';
  static const String errUnauthorized = 'Non autorisé';
  static const String errUnknown =
      'Une erreur est survenue, veuillez réessayer';
}

/// Endpoints API — tous les modules backend
class ApiEndpoints {
  // ── Base paths ──────────────────────────────────────────────────────────────
  static const String _auth = '/auth';
  static const String _users = '/users';
  static const String _company = '/company';
  static const String _branches = '/branches';
  static const String _products = '/products';
  static const String _productCategories = '/product-categories';
  static const String _sales = '/sales';
  static const String _cashSessions = '/cash-sessions';
  static const String _subscription = '/subscription';
  static const String _payments = '/payments';

  // ── Auth ────────────────────────────────────────────────────────────────────
  static const String login = '$_auth/login';
  static const String register = '$_auth/register';
  static const String logout = '$_auth/logout';
  static const String authMe = '$_auth/me';
  static const String authUpdate = '$_auth/update';
  static const String refreshToken = '$_auth/refresh';

  // ── Auth Phone (OTP + PIN) ─────────────────────────────────────────────────
  static const String phoneOtpRequest = '$_auth/phone/otp/request';
  static const String phoneOtpVerify = '$_auth/phone/otp/verify';
  static const String phoneRegister = '$_auth/phone/register';
  static const String phoneLoginPin = '$_auth/phone/login/pin';
  static const String phoneLoginNewDevice = '$_auth/phone/login/new-device';
  static const String phonePinReset = '$_auth/phone/pin/reset';
  static const String phoneBiometric = '$_auth/phone/biometric';

  // ── Users ───────────────────────────────────────────────────────────────────
  static const String usersMe = '$_users/me';
  static const String employees = '$_users/employees';

  // ── Company ─────────────────────────────────────────────────────────────────
  static const String companyMe = '$_company/me';

  // ── Branches ────────────────────────────────────────────────────────────────
  static const String branches = _branches;
  static String branch(String id) => '$_branches/$id';

  // ── Products ─────────────────────────────────────────────────────────────────
  static const String products = _products;
  static const String productCount = '$_products/count';
  static const String topProducts = '$_products/top-products';
  static String product(String id) => '$_products/$id';
  static String archiveProduct(String id) => '$_products/$id/archive';
  static String adjustStock(String id) => '$_products/$id/adjust-stock';
  static String stockMovements(String id) => '$_products/$id/stock-movements';

  // ── Product Categories ───────────────────────────────────────────────────────
  static const String productCategories = _productCategories;
  static String productCategory(String id) => '$_productCategories/$id';

  // ── Sales ────────────────────────────────────────────────────────────────────
  static const String sales = _sales;
  static const String salesSync = '$_sales/sync';
  static const String salesTodayTotal = '$_sales/today-total';
  static const String salesMonthlyTotal = '$_sales/monthly-total';
  static const String salesWeeklySummary = '$_sales/weekly-summary';
  static const String salesMonthlyRevenue = '$_sales/monthly-revenue-summary';
  static String sale(String id) => '$_sales/$id';

  // ── Cash Sessions ────────────────────────────────────────────────────────────
  static const String cashSessionOpen = '$_cashSessions/open';
  static const String cashSessionClose = '$_cashSessions/close';
  static const String cashSessionTransactions = '$_cashSessions/transactions';
  static const String cashSessionCurrent = '$_cashSessions/current';
  static const String cashSessions = _cashSessions;

  // ── Subscription ─────────────────────────────────────────────────────────────
  static const String subscriptionStatus = '$_subscription/status';
  static const String subscriptionSubscribe = '$_subscription/subscribe';
  static const String subscriptionPaymentStatus =
      '$_subscription/payment-status';
  static const String subscriptionHistory = '$_subscription/history';

  // ── Payments ─────────────────────────────────────────────────────────────────
  static const String payments = _payments;
  static const String paymentsUserAll = '$_payments/user/all';
  static String paymentsBySubscription(String id) =>
      '$_payments/subscription/$id';
  static String payment(String id) => '$_payments/$id';
  static String completePayment(String id) => '$_payments/$id/complete';
  static String failPayment(String id) => '$_payments/$id/fail';
}
