import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/offline/sync_manager.dart';
import '../../../domain/entities/sale.dart';
import '../../../domain/repositories/sale_repository.dart';
import 'sale_state.dart';

class SaleNotifier extends StateNotifier<SaleState> {
  final SaleRepository _repository;
  final SyncManager _syncManager;

  StreamSubscription<SyncState>? _syncSub;

  SaleNotifier(this._repository, this._syncManager)
      : super(const SaleState.initial()) {
    _listenToSync();
    _syncManager.start();
  }

  void _listenToSync() {
    _syncSub = _syncManager.syncStateStream.listen((syncState) {
      state = state.copyWith(syncState: syncState);
      // Après une sync réussie, recharger le pending count
      if (syncState == SyncState.done) _refreshPendingCount();
    });
  }

  Future<void> _refreshPendingCount() async {
    final count = await _syncManager.getPendingCount();
    state = state.copyWith(pendingOfflineCount: count);
  }

  @override
  void dispose() {
    _syncSub?.cancel();
    _syncManager.dispose();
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
    await _refreshPendingCount();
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
      (_) => null,
      (sale) {
        state = state.copyWith(sales: [sale, ...state.sales]);
        // Si vente offline, mettre à jour le pending count
        if (sale.offlineId != null) _refreshPendingCount();
        return sale;
      },
    );
  }

  /// Déclenche une synchronisation manuelle
  Future<void> syncNow() => _syncManager.syncNow();
}
