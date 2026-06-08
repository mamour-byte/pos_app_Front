import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/sync/sync_service.dart';
import '../../../domain/entities/sale.dart';
import '../../../domain/repositories/sale_repository.dart';
import 'sale_state.dart';


class SaleNotifier extends StateNotifier<SaleState> {
  final SaleRepository _repository;
  final SyncService _syncService;

  StreamSubscription<SyncState>? _syncSub;
  StreamSubscription<int>? _pendingCountSub;

  SaleNotifier(this._repository, this._syncService)
      : super(const SaleState.initial()) {
    _listenToSync();
    _listenToPendingCount();
  }

  void _listenToSync() {
    _syncSub = _syncService.syncStateStream.listen((syncState) {
      state = state.copyWith(syncState: syncState);
    });
  }

  void _listenToPendingCount() {
    _pendingCountSub = _syncService.db.watchPendingSalesCount().listen((count) {
      state = state.copyWith(pendingOfflineCount: count);
    });
  }

  @override
  void dispose() {
    _syncSub?.cancel();
    _pendingCountSub?.cancel();
    super.dispose();
  }

  // ── Dashboard ────────────────────────────────────────────────────────────────

  Future<void> loadDashboard() async {
    state = const SaleState.loading();
    final results = await Future.wait([
      _repository.getTodayTotal(),
      _repository.getMonthlyTotal(),
      _repository.getWeeklySummary(),
    ]);

    state = SaleState.loaded(
      todayTotal:
          results[0].fold((_) => null, (v) => v as DailySalesSummary),
      monthlyTotal: results[1].fold((_) => null, (v) => v as double),
      weeklySummary: results[2]
          .fold((_) => const [], (v) => v as List<DailySalesSummary>),
    );
  }

  // ── Ventes ───────────────────────────────────────────────────────────────────

  Future<void> loadSales({int page = 1, int limit = 20}) async {
    state = state.copyWith(status: SaleStatus.loading);
    final result = await _repository.getSales(page: page, limit: limit);
    result.fold(
      (failure) => state = SaleState.error(failure.message),
      (sales) => state = state.copyWith(
        status: SaleStatus.loaded,
        sales: sales,
      ),
    );
  }

  /// Retourne la [Sale] créée (online ou offline) ou null en cas d'échec
  Future<Sale?> createSale({
    required List<SaleItem> items,
    required String paymentMethod,
    String? branchId,
    String? offlineId,
  }) async {
    final result = await _repository.createSale(
      items: items,
      paymentMethod: paymentMethod,
      branchId: branchId,
      offlineId: offlineId,
    );
    return result.fold(
      (failure) {
        state = state.copyWith(error: failure.message);
        return null;
      },
      (sale) {
        state = state.copyWith(
          sales: [sale, ...state.sales],
          error: null,
        );
        return sale;
      },
    );
  }

  /// Déclenche une synchronisation manuelle
  Future<void> syncNow() => _syncService.syncAll();
}
