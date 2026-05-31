import '../entities/sale.dart';
import '../../core/error/failures.dart';
import '../../core/utils/either.dart';

abstract class SaleRepository {
  Future<Either<Failure, List<Sale>>> getSales({
    int page = 1,
    int limit = 20,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<Either<Failure, Sale>> getSaleById(String id);

  /// [items] — liste de {productId, quantity, price}
  /// [paymentMethod] — CASH | WAVE | ORANGE_MONEY | CARD
  /// [offlineId] — UUID local pour déduplication offline (optionnel)
  Future<Either<Failure, Sale>> createSale({
    required List<SaleItem> items,
    required String paymentMethod,
    String? branchId,
    String? offlineId,
  });

  /// Synchronise une liste de ventes créées hors-ligne
  Future<Either<Failure, List<Sale>>> syncOfflineSales(List<Sale> sales);

  Future<Either<Failure, DailySalesSummary>> getTodayTotal();

  Future<Either<Failure, double>> getMonthlyTotal();

  Future<Either<Failure, List<DailySalesSummary>>> getWeeklySummary();

  Future<Either<Failure, List<Map<String, dynamic>>>> getMonthlyRevenueSummary();
}

class DailySalesSummary {
  final double totalAmount;
  final int totalCount;
  final DateTime date;

  const DailySalesSummary({
    required this.totalAmount,
    required this.totalCount,
    required this.date,
  });
}
