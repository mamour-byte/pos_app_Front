import '../../../core/offline/sync_manager.dart';
import '../../../domain/entities/sale.dart';
import '../../../domain/repositories/sale_repository.dart';

enum SaleStatus { initial, loading, loaded, error }

class SaleState {
  final SaleStatus status;
  final List<Sale> sales;
  final DailySalesSummary? todayTotal;
  final double? monthlyTotal;
  final List<DailySalesSummary> weeklySummary;
  final String? error;
  final SyncState syncState;
  final int pendingOfflineCount;

  const SaleState._({
    required this.status,
    this.sales = const [],
    this.todayTotal,
    this.monthlyTotal,
    this.weeklySummary = const [],
    this.error,
    this.syncState = SyncState.idle,
    this.pendingOfflineCount = 0,
  });

  const SaleState.initial() : this._(status: SaleStatus.initial);
  const SaleState.loading() : this._(status: SaleStatus.loading);

  const SaleState.loaded({
    List<Sale> sales = const [],
    DailySalesSummary? todayTotal,
    double? monthlyTotal,
    List<DailySalesSummary> weeklySummary = const [],
  }) : this._(
          status: SaleStatus.loaded,
          sales: sales,
          todayTotal: todayTotal,
          monthlyTotal: monthlyTotal,
          weeklySummary: weeklySummary,
        );

  const SaleState.error(String message)
      : this._(status: SaleStatus.error, error: message);

  bool get isLoading => status == SaleStatus.loading;
  bool get hasData => status == SaleStatus.loaded;
  bool get isSyncing => syncState == SyncState.syncing;
  bool get hasPendingOffline => pendingOfflineCount > 0;

  SaleState copyWith({
    SaleStatus? status,
    List<Sale>? sales,
    DailySalesSummary? todayTotal,
    double? monthlyTotal,
    List<DailySalesSummary>? weeklySummary,
    String? error,
    SyncState? syncState,
    int? pendingOfflineCount,
  }) {
    return SaleState._(
      status: status ?? this.status,
      sales: sales ?? this.sales,
      todayTotal: todayTotal ?? this.todayTotal,
      monthlyTotal: monthlyTotal ?? this.monthlyTotal,
      weeklySummary: weeklySummary ?? this.weeklySummary,
      error: error ?? this.error,
      syncState: syncState ?? this.syncState,
      pendingOfflineCount: pendingOfflineCount ?? this.pendingOfflineCount,
    );
  }
}
