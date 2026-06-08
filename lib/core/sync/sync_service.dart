import 'dart:async';
import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import 'package:dio/dio.dart';
import '../database/app_database.dart';

enum SyncState { idle, syncing, done, error }

class SyncService {
  final AppDatabase db;
  final Dio dio;
  bool _isSyncing = false;
  
  final _stateController = StreamController<SyncState>.broadcast();
  Stream<SyncState> get syncStateStream => _stateController.stream;

  SyncService({required this.db, required this.dio});

  // ── Rafraîchissement du cache ─────────────────────────────────────────────
  // Appelé au démarrage si connecté, et au retour en ligne.
  // Pas de TTL strict : le cache est valide jusqu'à la prochaine connexion.

  Future<void> refreshAll() async {
    await Future.wait([
      _refreshProducts(),
      _refreshCategories(),
      _refreshBranches(),
    ]);
  }

  Future<void> _refreshProducts() async {
    try {
      final response = await dio.get('/products');
      final List data = response.data;

      final productRows = data.map((p) => ProductsCompanion(
            id: Value(p['id']),
            name: Value(p['name']),
            price: Value((p['price'] as num).toDouble()),
            sku: Value(p['sku']),
            barcode: Value(p['barcode']),
            isActive: Value(p['isActive'] ?? true),
            trackStock: Value(p['trackStock'] ?? false),
            categoryId: Value(p['category']?['id']),
            categoryName: Value(p['category']?['name']),
            updatedAt: Value(DateTime.now()),
          )).toList();

      // Extraire les stocks par boutique depuis chaque produit
      final stockRows = <ProductStocksCompanion>[];
      for (final p in data) {
        final stocks = p['stocks'] as List? ?? [];
        for (final s in stocks) {
          stockRows.add(ProductStocksCompanion(
            productId: Value(p['id']),
            branchId: Value(s['branchId']),
            stock: Value(s['stock'] as int? ?? 0),
            updatedAt: Value(DateTime.now()),
          ));
        }
      }

      await db.cacheProducts(productRows);
      await db.cacheStocks(stockRows);
    } catch (e) {
      // Erreur de refresh - continuer avec le cache existant
      print('Erreur lors du refresh des produits: $e');
    }
  }

  Future<void> _refreshCategories() async {
    try {
      final response = await dio.get('/product-categories');
      final List data = response.data;
      final rows = data
          .map((c) => ProductCategoriesCompanion(
                id: Value(c['id']),
                name: Value(c['name']),
                updatedAt: Value(DateTime.now()),
              ))
          .toList();
      await db.cacheCategories(rows);
    } catch (e) {
      print('Erreur lors du refresh des catégories: $e');
    }
  }

  Future<void> _refreshBranches() async {
    try {
      final response = await dio.get('/branches');
      final List data = response.data['data'] ?? response.data;
      final rows = data
          .map((b) => BranchesCompanion(
                id: Value(b['id']),
                name: Value(b['name']),
                address: Value(b['address']),
                phone: Value(b['phone']),
                updatedAt: Value(DateTime.now()),
              ))
          .toList();
      await db.cacheBranches(rows);
    } catch (e) {
      print('Erreur lors du refresh des boutiques: $e');
    }
  }

  // Vente enregistrée localement déplacée dans SaleRepositoryImpl

  // ── Ouvrir une session de caisse localement ───────────────────────────────

  Future<String> openCashSession({
    required String cashierId,
    required String branchId,
    required double openingBalance,
  }) async {
    final localId = const Uuid().v4();

    await db.openSessionLocally(
      localId: localId,
      cashierId: cashierId,
      branchId: branchId,
      openingBalance: openingBalance,
    );

    await db.enqueue(
      id: localId,
      entityType: SyncEntityType.cashSession,
      operation: SyncOperation.create,
      payload: {
        'localId': localId,
        'branchId': branchId,
        'openingBalance': openingBalance,
        'openedAt': DateTime.now().toIso8601String(),
      },
    );

    return localId;
  }

  // ── Fermer une session de caisse localement ───────────────────────────────

  Future<void> closeCashSession({
    required String sessionId,
    required double closingBalance,
    required double expectedBalance,
  }) async {
    await db.closeSessionLocally(
      sessionId,
      closingBalance: closingBalance,
      expectedBalance: expectedBalance,
    );

    await db.enqueue(
      id: const Uuid().v4(),
      entityType: SyncEntityType.cashSession,
      operation: SyncOperation.close,
      payload: {
        'localSessionId': sessionId,
        'closingBalance': closingBalance,
        'expectedBalance': expectedBalance,
        'closedAt': DateTime.now().toIso8601String(),
      },
    );
  }

  // ── Synchroniser la SyncQueue ─────────────────────────────────────────────

  Future<SyncResult> syncAll() async {
    if (_isSyncing) return SyncResult(synced: 0, errors: []);
    _isSyncing = true;
    _stateController.add(SyncState.syncing);

    int synced = 0;
    final errors = <SyncError>[];

    try {
      final pending = await db.getPending();
      if (pending.isEmpty) {
        _stateController.add(SyncState.done);
        return SyncResult(synced: 0, errors: []);
      }

      // Traitement dans l'ordre chronologique (important pour sessions + ventes)
      for (final item in pending) {
        try {
          await _processQueueItem(item);
          await db.markSynced(item.id);
          synced++;
        } catch (e) {
          await db.markError(item.id, e.toString());
          errors.add(SyncError(id: item.id, entityType: item.entityType, message: e.toString()));
        }
      }

      await db.cleanSynced();
      
      if (errors.isNotEmpty) {
        _stateController.add(SyncState.error);
      } else {
        _stateController.add(SyncState.done);
      }
    } catch (e) {
      _stateController.add(SyncState.error);
    } finally {
      _isSyncing = false;
    }

    return SyncResult(synced: synced, errors: errors);
  }

  Future<void> _processQueueItem(SyncQueueData item) async {
    final payload = jsonDecode(item.payload) as Map<String, dynamic>;

    switch ('${item.entityType}/${item.operation}') {

      case 'SALE/CREATE':
        await dio.post('/sales/sync', data: {'sales': [payload]});
        break;

      case 'CASH_SESSION/CREATE':
        final response = await dio.post('/cash-sessions/open', data: {
          'branchId': payload['branchId'],
          'openingBalance': payload['openingBalance'],
        });
        // Mettre à jour l'ID local avec l'ID backend retourné
        final remoteId = response.data['id'] as String;
        await db.markSessionSynced(payload['localId'], remoteId);

        // Mettre à jour les références dans les entrées de queue suivantes
        await _updateSessionReferences(payload['localId'], remoteId);
        break;

      case 'CASH_SESSION/CLOSE':
        final sessionId = await _resolveSessionId(payload['localSessionId']);
        await dio.post('/cash-sessions/close', data: {
          'sessionId': sessionId,
          'closingBalance': payload['closingBalance'],
        });
        break;

      case 'CASH_SESSION/UPDATE':
        await dio.post('/cash-sessions/transactions', data: payload);
        break;

      default:
        throw UnimplementedError('Type non supporté: ${item.entityType}/${item.operation}');
    }
  }

  // Résoudre l'ID réel de session (local → remote si déjà synchro)
  Future<String> _resolveSessionId(String localId) async {
    final session = await (db.select(db.cashSessions)
          ..where((s) => s.id.equals(localId)))
        .getSingleOrNull();
    return session?.id ?? localId;
  }

  // Mettre à jour le localSessionId dans les entrées CASH_SESSION/CLOSE en queue
  Future<void> _updateSessionReferences(String localId, String remoteId) async {
    final pending = await db.getPending();
    for (final item in pending) {
      if (item.entityType == 'CASH_SESSION' && item.operation == 'CLOSE') {
        final p = jsonDecode(item.payload) as Map<String, dynamic>;
        if (p['localSessionId'] == localId) {
          p['localSessionId'] = remoteId;
          await (db.update(db.syncQueue)..where((q) => q.id.equals(item.id)))
              .write(SyncQueueCompanion(payload: Value(jsonEncode(p))));
        }
      }
    }
  }
}

// ── Exceptions ────────────────────────────────────────────────────────────────

class InsufficientStockException implements Exception {
  final String productId;
  final String productName;
  const InsufficientStockException({
    required this.productId,
    required this.productName,
  });

  @override
  String toString() => '$productName est épuisé (stock local insuffisant)';
}

// ── Modèles de résultat ───────────────────────────────────────────────────────

class SyncResult {
  final int synced;
  final List<SyncError> errors;
  bool get hasErrors => errors.isNotEmpty;
  const SyncResult({required this.synced, required this.errors});
}

class SyncError {
  final String id;
  final String entityType;
  final String message;
  const SyncError({
    required this.id,
    required this.entityType,
    required this.message,
  });
}
