import '../entities/user.dart';
import '../../core/error/failures.dart';
import '../../core/utils/either.dart';

/// Repository pour l'authentification
/// Interface définissant les opérations d'authentification
abstract class AuthRepository {
  /// Connecte un utilisateur avec email et password
  ///
  /// Retourne [User] si succès
  /// Retourne [AuthFailure] si échec
  Future<Either<AuthFailure, User>> login({
    required String email,
    required String password,
  });

  /// Inscrit un nouvel utilisateur avec création d'entreprise
  ///
  /// Retourne [User] si succès
  /// Retourne [ValidationFailure] ou [AuthFailure] si échec
  Future<Either<Failure, User>> register({
    required String name,
    required String email,
    required String password,
    required String companyName,
    required String companyEmail,
    required String companyAddress,
    required String companyPhone,
    required bool acceptedTerms,
  });

  /// Déconnecte l'utilisateur actuel
  ///
  /// Retourne [void] si succès
  /// Retourne [AuthFailure] si échec
  Future<Either<AuthFailure, void>> logout();

  /// Récupère l'utilisateur actuellement connecté
  ///
  /// Retourne [User] si succès
  /// Retourne [AuthFailure] si non connecté
  Future<Either<AuthFailure, User>> getCurrentUser();

  /// Met à jour le profil utilisateur
  ///
  /// Retourne [User] mis à jour si succès
  /// Retourne [ValidationFailure] ou [AuthFailure] si échec
  Future<Either<Failure, User>> updateProfile({
    required String userId,
    String? name,
    String? email,
    String? password,
  });

  /// Rafraîchit le token d'authentification
  ///
  /// Retourne [String] nouveau token si succès
  /// Retourne [AuthFailure] si échec
  Future<Either<AuthFailure, String>> refreshToken();

  /// Vérifie si l'utilisateur est connecté
  Future<bool> isLoggedIn();

  // ── Phone Auth (OTP + PIN) ────────────────────────────────────────────────────

  /// Demande un code OTP pour un numéro de téléphone
  ///
  /// [phoneNumber] - Numéro de téléphone au format international
  /// [purpose] - 'register', 'login', ou 'reset_pin'
  ///
  /// Retourne message de succès si le code est envoyé
  Future<Either<Failure, Map<String, dynamic>>> requestOtp({
    required String phoneNumber,
    required String purpose,
  });

  /// Vérifie un code OTP
  ///
  /// [phoneNumber] - Numéro de téléphone
  /// [purpose] - 'register', 'login', ou 'reset_pin'
  /// [code] - Code OTP à 6 chiffres
  ///
  /// Retourne otpToken si succès
  Future<Either<Failure, String>> verifyOtp({
    required String phoneNumber,
    required String purpose,
    required String code,
  });

  /// Inscrit un nouvel utilisateur avec téléphone + PIN
  ///
  /// [phoneNumber] - Numéro de téléphone
  /// [otpToken] - Token obtenu après vérification OTP
  /// [pin] - PIN à 6 chiffres
  /// [name] - Nom de l'utilisateur
  /// [companyName] - Nom de l'entreprise
  /// [acceptedTerms] - Acceptation des CGU
  /// [biometricEnabled] - Activation biométrie (optionnel)
  ///
  /// Retourne [User] si succès
  Future<Either<Failure, User>> registerWithPhone({
    required String phoneNumber,
    required String otpToken,
    required String pin,
    required String name,
    required String companyName,
    required bool acceptedTerms,
    String? email,
    String? companyEmail,
    String? companyAddress,
    String? companyPhone,
    bool biometricEnabled = false,
  });

  /// Connexion quotidienne avec PIN (pas de SMS)
  ///
  /// [phoneNumber] - Numéro de téléphone
  /// [pin] - PIN à 6 chiffres
  ///
  /// Retourne [User] si succès
  Future<Either<Failure, User>> loginWithPin({
    required String phoneNumber,
    required String pin,
  });

  /// Connexion sur un nouvel appareil (avec OTP)
  ///
  /// [phoneNumber] - Numéro de téléphone
  /// [otpToken] - Token obtenu après vérification OTP
  /// [pin] - PIN à 6 chiffres
  ///
  /// Retourne [User] si succès
  Future<Either<Failure, User>> loginNewDevice({
    required String phoneNumber,
    required String otpToken,
    required String pin,
  });

  /// Reset du PIN oublié
  ///
  /// [phoneNumber] - Numéro de téléphone
  /// [otpToken] - Token obtenu après vérification OTP
  /// [pin] - Nouveau PIN à 6 chiffres
  ///
  /// Retourne message de succès
  Future<Either<Failure, String>> resetPin({
    required String phoneNumber,
    required String otpToken,
    required String pin,
  });

  /// Active ou désactive la biométrie
  ///
  /// [enabled] - true pour activer, false pour désactiver
  ///
  /// Retourne [User] mis à jour si succès
  Future<Either<Failure, User>> updateBiometric({required bool enabled});
}
