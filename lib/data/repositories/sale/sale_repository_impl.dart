import 'package:uuid/uuid.dart';
import '../../../core/error/exceptions.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/connectivity_service.dart';
import '../../../core/utils/either.dart';
import '../../../domain/entities/sale.dart';
import '../../../domain/repositories/sale_repository.dart';
import '../../datasources/local/offline_sale_datasource.dart';
import '../../datasources/sale/sale_remote_datasource.dart';
import '../../models/sale_model.dart';

class SaleRepositoryImpl implements SaleRepository {
  final SaleRemoteDataSource _remote;
  final OfflineSaleLocalDataSource _local;

  SaleRepositoryImpl(this._remote, this._local);

  // ── createSale — offline-first ───────────────────────────────────────────────

  @override
  Future<Either<Failure, Sale>> createSale({
    required List<SaleItem> items,
    required String paymentMethod,
    String? branchId,
    String? offlineId,
  }) async {
    final isOnline = await ConnectivityService.isConnected();
    final localId = offlineId ?? const Uuid().v4();

    if (!isOnline) {
      // Créer une vente locale avec offlineId
      final offlineSale = Sale(
        id: localId,
        items: items,
        total: items.fold(0.0, (s, i) => s + i.subtotal),
        paymentMethod: SaleModel.parsePaymentMethod(paymentMethod),
        companyId: '',
        branchId: branchId,
        offlineId: localId,
        createdAt: DateTime.now(),
      );
      await _local.saveSale(offlineSale);
      return Either.right(offlineSale);
    }

    // Online — envoi direct
    try {
      final model = await _remote.createSale(
        items: items.map(SaleItemModel.fromEntity).toList(),
        paymentMethod: paymentMethod,
        branchId: branchId,
        offlineId: localId,
      );
      return Either.right(model.toEntity());
    } on ValidationException catch (e) {
      return Either.left(ValidationFailure(e.message, statusCode: e.statusCode));
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      if (e.statusCode == 402) return Either.left(SubscriptionFailure.inactive());
      // Fallback offline si réseau coupé pendant l'envoi
      final offlineSale = Sale(
        id: localId,
        items: items,
        total: items.fold(0.0, (s, i) => s + i.subtotal),
        paymentMethod: SaleModel.parsePaymentMethod(paymentMethod),
        companyId: '',
        branchId: branchId,
        offlineId: localId,
        createdAt: DateTime.now(),
      );
      await _local.saveSale(offlineSale);
      return Either.right(offlineSale);
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  // ── syncOfflineSales ─────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, List<Sale>>> syncOfflineSales(
      List<Sale> sales) async {
    try {
      final payload = sales
          .map((s) => {
                'products': s.items
                    .map((i) => SaleItemModel.fromEntity(i).toJson())
                    .toList(),
                'paymentMethod':
                    SaleModel.paymentMethodToString(s.paymentMethod),
                if (s.branchId != null) 'branchId': s.branchId,
                if (s.offlineId != null) 'offlineId': s.offlineId,
              })
          .toList();
      final models = await _remote.syncOfflineSales(payload);
      return Either.right(models.map((e) => e.toEntity()).toList());
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  // ── Lecture offline ──────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, List<Sale>>> getSales({
    int page = 1,
    int limit = 20,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final isOnline = await ConnectivityService.isConnected();

    if (!isOnline) {
      final local = await _local.getAllSales();
      return Either.right(local);
    }

    try {
      final models = await _remote.getSales(
        page: page,
        limit: limit,
        startDate: startDate,
        endDate: endDate,
      );
      return Either.right(models.map((e) => e.toEntity()).toList());
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      // Fallback local si réseau indisponible
      final local = await _local.getAllSales();
      if (local.isNotEmpty) return Either.right(local);
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, Sale>> getSaleById(String id) async {
    try {
      final model = await _remote.getSaleById(id);
      return Either.right(model.toEntity());
    } on ResourceException catch (e) {
      return Either.left(ResourceFailure(e.message, statusCode: e.statusCode));
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, DailySalesSummary>> getTodayTotal() async {
    try {
      final data = await _remote.getTodayTotal();
      return Either.right(DailySalesSummary(
        totalAmount: (data['total'] as num).toDouble(),
        totalCount: (data['count'] as num?)?.toInt() ?? 0,
        date: DateTime.now(),
      ));
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, double>> getMonthlyTotal() async {
    try {
      final total = await _remote.getMonthlyTotal();
      return Either.right(total);
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, List<DailySalesSummary>>> getWeeklySummary() async {
    try {
      final data = await _remote.getWeeklySummary();
      return Either.right(data
          .map((d) => DailySalesSummary(
                totalAmount: (d['total'] as num).toDouble(),
                totalCount: (d['count'] as num?)?.toInt() ?? 0,
                date: DateTime.parse(d['date'] as String),
              ))
          .toList());
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>>
      getMonthlyRevenueSummary() async {
    try {
      final data = await _remote.getMonthlyRevenueSummary();
      return Either.right(data);
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }
}
