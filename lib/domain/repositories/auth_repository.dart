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
}
