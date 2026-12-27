import '../entities/product.dart';
import '../../core/error/failures.dart';
import '../../core/utils/either.dart';

/// Repository pour la gestion des produits
/// Interface définissant les opérations sur les produits
abstract class ProductRepository {
  /// Récupère la liste des produits
  ///
  /// [page] - Numéro de page (défaut: 1)
  /// [limit] - Nombre d'éléments par page (défaut: 20)
  /// [search] - Terme de recherche (optionnel)
  /// [isActive] - Filtre produits actifs uniquement (optionnel)
  ///
  /// Retourne [List<Product>] si succès
  /// Retourne [NetworkFailure] ou [ResourceFailure] si échec
  Future<Either<Failure, List<Product>>> getProducts({
    int page = 1,
    int limit = 20,
    String? search,
    bool? isActive,
  });

  /// Récupère un produit par son ID
  ///
  /// Retourne [Product] si succès
  /// Retourne [ResourceFailure.notFound] si non trouvé
  Future<Either<Failure, Product>> getProductById(String id);

  /// Crée un nouveau produit
  ///
  /// Retourne [Product] créé si succès
  /// Retourne [ValidationFailure] si données invalides
  /// Retourne [AuthFailure] si non autorisé
  Future<Either<Failure, Product>> createProduct({
    required String name,
    required double price,
    double? costPrice,
    int? stock,
    String? sku,
    String? barcode,
    String? branchId,
    String? categoryId,
    bool? trackStock,
  });

  /// Met à jour un produit existant
  ///
  /// Retourne [Product] mis à jour si succès
  /// Retourne [ResourceFailure.notFound] si non trouvé
  /// Retourne [ValidationFailure] si données invalides
  Future<Either<Failure, Product>> updateProduct(Product product);

  /// Archive/désactive un produit
  ///
  /// Retourne [void] si succès
  /// Retourne [ResourceFailure.notFound] si non trouvé
  Future<Either<Failure, void>> archiveProduct(String productId);

  /// Récupère les produits les plus vendus
  ///
  /// [limit] - Nombre de produits à retourner (défaut: 10)
  ///
  /// Retourne [List<Product>] si succès
  Future<Either<Failure, List<Product>>> getTopSellingProducts({
    int limit = 10,
  });

  /// Récupère le nombre total de produits
  ///
  /// Retourne [int] nombre total si succès
  Future<Either<Failure, int>> getProductCount();

  /// Met à jour le stock d'un produit
  ///
  /// Retourne [Product] mis à jour si succès
  /// Retourne [ResourceFailure.notFound] si non trouvé
  Future<Either<Failure, void>> adjustStock({
    required String productId,
    required String branchId,
    required int quantity,
    required String type, // RESTOCK | ADJUSTMENT | LOSS | TRANSFER
    String? description,
  });

  Future<Either<Failure, List<Map<String, dynamic>>>> getStockMovements(
    String productId, {
    String? branchId,
  });
}
