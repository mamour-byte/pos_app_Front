import 'dart:async';
import '../network/connectivity_service.dart';
import '../../data/datasources/local/offline_sale_datasource.dart';
import '../../data/datasources/sale/sale_remote_datasource.dart';

enum SyncState { idle, syncing, done, error }

class SyncManager {
  final OfflineSaleLocalDataSource _local;
  final SaleRemoteDataSource _remote;

  SyncManager(this._local, this._remote);

  final _stateController = StreamController<SyncState>.broadcast();
  Stream<SyncState> get syncStateStream => _stateController.stream;

  StreamSubscription<bool>? _connectivitySub;
  bool _isSyncing = false;

  // ── Démarrage ────────────────────────────────────────────────────────────────

  /// Lance l'écoute de la connectivité et déclenche une sync au démarrage
  void start() {
    _connectivitySub = ConnectivityService.onConnectivityChanged.listen(
      (isOnline) {
        if (isOnline) syncNow();
      },
    );
    // Tentative immédiate au démarrage
    ConnectivityService.isConnected().then((online) {
      if (online) syncNow();
    });
  }

  void dispose() {
    _connectivitySub?.cancel();
    _stateController.close();
  }

  // ── Synchronisation ──────────────────────────────────────────────────────────

  /// Synchronise toutes les ventes pending avec le serveur
  Future<void> syncNow() async {
    if (_isSyncing) return;

    final pending = await _local.getPendingSales();
    if (pending.isEmpty) return;

    _isSyncing = true;
    _stateController.add(SyncState.syncing);

    try {
      // Envoyer en batch via POST /sales/sync
      final synced = await _remote.syncOfflineSales(pending);

      // Marquer chaque vente comme synchronisée
      for (final sale in synced) {
        final offlineId = sale.offlineId;
        if (offlineId != null) {
          await _local.markAsSynced(offlineId);
        }
      }

      // Nettoyer les ventes synchronisées
      await _local.deleteSynced();

      _stateController.add(SyncState.done);
    } catch (e) {
      // Marquer les ventes comme failed pour retry ultérieur
      for (final payload in pending) {
        final offlineId = payload['offlineId'] as String?;
        if (offlineId != null) {
          final current = await _local.getPendingCount();
          await _local.markAsFailed(offlineId, retryCount: current);
        }
      }
      _stateController.add(SyncState.error);
    } finally {
      _isSyncing = false;
    }
  }

  /// Retourne le nombre de ventes en attente de sync
  Future<int> getPendingCount() => _local.getPendingCount();
}
