import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../sync/sync_service.dart';

enum ConnectionStatus { online, offline }

class ConnectivityService {
  final SyncService syncService;
  StreamSubscription? _subscription;
  final StreamController<ConnectionStatus> _statusController =
      StreamController<ConnectionStatus>.broadcast();

  ConnectivityService({required this.syncService});

  Stream<ConnectionStatus> get statusStream => _statusController.stream;

  ConnectionStatus _lastStatus = ConnectionStatus.online;

  Future<void> startListening() async {
    _subscription = Connectivity().onConnectivityChanged.listen((
      results,
    ) async {
      final isOnline = results.any((r) => r != ConnectivityResult.none);
      final nextStatus = isOnline
          ? ConnectionStatus.online
          : ConnectionStatus.offline;

      if (nextStatus != _lastStatus) {
        _lastStatus = nextStatus;
        _statusController.add(nextStatus);
      }

      if (isOnline) {
        await _onBackOnline();
      }
    });

    final currentlyOnline = await isOnline();
    _lastStatus = currentlyOnline
        ? ConnectionStatus.online
        : ConnectionStatus.offline;
  }

  void stopListening() => _subscription?.cancel();

  Future<bool> isOnline() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }

  void dispose() {
    _subscription?.cancel();
    _statusController.close();
  }

  Future<void> _onBackOnline() async {
    // 1. Synchroniser la queue en attente en priorité
    await syncService.syncAll();
    // 2. Rafraîchir le cache local
    await syncService.refreshAll();
  }
}
