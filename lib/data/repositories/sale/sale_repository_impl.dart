import 'dart:convert';
import 'package:uuid/uuid.dart';
import '../../../core/database/app_database.dart';
import '../../../core/error/exceptions.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/connectivity_service.dart';
import '../../../core/utils/either.dart';
import '../../../domain/entities/sale.dart';
import '../../../domain/repositories/sale_repository.dart';
import '../../datasources/sale/sale_remote_datasource.dart';
import '../../models/sale_model.dart';

class SaleRepositoryImpl implements SaleRepository {
  final SaleRemoteDataSource _remote;
  final AppDatabase _db;
  final ConnectivityService _connectivity;

  SaleRepositoryImpl(this._remote, this._db, this._connectivity);

  // ── createSale — offline-first ───────────────────────────────────────────────

  @override
  Future<Either<Failure, Sale>> createSale({
    required List<SaleItem> items,
    required String paymentMethod,
    String? branchId,
    String? offlineId,
  }) async {
    final isOnline = await _connectivity.isOnline();
    final localId = offlineId ?? const Uuid().v4();
    
    print('[DEBUG] SaleRepositoryImpl.createSale: isOnline=$isOnline, branchId=$branchId');

    if (!isOnline) {
      print('[DEBUG] SaleRepositoryImpl.createSale: Network offline, going to _createOfflineSale');
      return _createOfflineSale(
        items: items,
        paymentMethod: paymentMethod,
        localId: localId,
        branchId: branchId,
      );
    }

    // Online — envoi direct
    try {
      print('[DEBUG] SaleRepositoryImpl.createSale: Sending to remote data source');
      final model = await _remote.createSale(
        items: items.map(SaleItemModel.fromEntity).toList(),
        paymentMethod: paymentMethod,
        branchId: branchId,
        offlineId: localId,
      );
      print('[DEBUG] SaleRepositoryImpl.createSale: Remote success, id=${model.id}');
      return Either.right(model.toEntity());
    } on ValidationException catch (e) {
      print('[DEBUG] SaleRepositoryImpl.createSale: ValidationException: ${e.message}');
      return Either.left(ValidationFailure(e.message, statusCode: e.statusCode));
    } on AuthException catch (e) {
      print('[DEBUG] SaleRepositoryImpl.createSale: AuthException: ${e.message}');
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      print('[DEBUG] SaleRepositoryImpl.createSale: NetworkException: ${e.message}, statusCode=${e.statusCode}');
      if (e.statusCode == 402) return Either.left(SubscriptionFailure.inactive());
      // Fallback offline si réseau coupé pendant l'envoi
      print('[DEBUG] SaleRepositoryImpl.createSale: Falling back to offline due to NetworkException');
      return _createOfflineSale(
        items: items,
        paymentMethod: paymentMethod,
        localId: localId,
        branchId: branchId,
      );
    } catch (e) {
      print('[DEBUG] SaleRepositoryImpl.createSale: Unknown error: $e');
      return Either.left(UnknownFailure('$e'));
    }
  }

  Future<Either<Failure, Sale>> _createOfflineSale({
    required List<SaleItem> items,
    required String paymentMethod,
    required String localId,
    String? branchId,
  }) async {
    print('[DEBUG] SaleRepositoryImpl._createOfflineSale: localId=$localId, branchId=$branchId');
    try {
      if (branchId == null) {
        print('[DEBUG] SaleRepositoryImpl._createOfflineSale: branchId is null, failing');
        return Either.left(ValidationFailure('Erreur: boutique non configurée pour la vente hors-ligne', statusCode: 400));
      }

      // 1. Vérifier et décrémenter le stock local pour chaque item
      for (final item in items) {
        final product = await (_db.select(_db.products)
              ..where((p) => p.id.equals(item.productId)))
            .getSingleOrNull();

        print('[DEBUG] SaleRepositoryImpl._createOfflineSale: checking product=${item.productId}, name=${product?.name}, trackStock=${product?.trackStock}');

        if (product != null && product.trackStock) {
          final canSell = await _db.canSell(item.productId, branchId, item.quantity);
          print('[DEBUG] SaleRepositoryImpl._createOfflineSale: canSell result=$canSell');
          if (!canSell) {
            print('[DEBUG] SaleRepositoryImpl._createOfflineSale: Insufficient stock for ${product.name}');
            return Either.left(ValidationFailure('${product.name} est épuisé (stock local insuffisant)', statusCode: 400));
          }
          await _db.decrementStock(item.productId, branchId, item.quantity);
        }
      }

      // 2. Enregistrer dans la SyncQueue Drift
      print('[DEBUG] SaleRepositoryImpl._createOfflineSale: Enqueueing sale');
      await _db.enqueue(
        id: localId,
        entityType: SyncEntityType.sale,
        operation: SyncOperation.create,
        payload: {
          'offlineId': localId,
          'branchId': branchId,
          'sessionId': null,
          'paymentMethod': paymentMethod,
          'products': items.map((i) => {
            'productId': i.productId,
            'quantity': i.quantity,
            'price': i.price,
          }).toList(),
          'total': items.fold<double>(0.0, (s, i) => s + i.subtotal),
          'createdAt': DateTime.now().toIso8601String(),
        },
      );
      print('[DEBUG] SaleRepositoryImpl._createOfflineSale: Successfully enqueued');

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

      return Either.right(offlineSale);
    } catch (e) {
      return Either.left(UnknownFailure('Erreur lors de l\'enregistrement hors-ligne: $e'));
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
    final isOnline = await _connectivity.isOnline();

    if (!isOnline) {
      return _getOfflineSalesLocal();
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
      final localResult = await _getOfflineSalesLocal();
      return localResult.fold(
        (_) => Either.left(NetworkFailure(e.message, statusCode: e.statusCode)),
        (localSales) {
          if (localSales.isNotEmpty) return Either.right(localSales);
          return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
        },
      );
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  Future<Either<Failure, List<Sale>>> _getOfflineSalesLocal() async {
    try {
      final queueItems = await _db.getOfflineSales();
      final localSales = queueItems.map((item) {
        final payload = jsonDecode(item.payload) as Map<String, dynamic>;
        
        final items = (payload['products'] as List<dynamic>)
            .map((e) => SaleItem(
                  productId: e['productId'] as String,
                  quantity: e['quantity'] as int,
                  price: (e['price'] as num?)?.toDouble() ?? 0.0,
                ))
            .toList();

        return Sale(
          id: item.id,
          items: items,
          total: (payload['total'] as num?)?.toDouble() ?? items.fold(0.0, (s, i) => s + i.subtotal),
          paymentMethod: SaleModel.parsePaymentMethod(payload['paymentMethod'] as String? ?? 'CASH'),
          companyId: '',
          branchId: payload['branchId'] as String?,
          offlineId: item.id,
          createdAt: DateTime.tryParse(payload['createdAt'] as String? ?? '') ?? item.createdAt,
        );
      }).toList();

      return Either.right(localSales);
    } catch (e) {
      return Either.left(UnknownFailure('Erreur lors du chargement des ventes locales: $e'));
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
