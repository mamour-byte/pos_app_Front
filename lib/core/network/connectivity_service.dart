import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../sync/sync_service.dart';

class ConnectivityService {
  final SyncService syncService;
  StreamSubscription? _subscription;

  ConnectivityService({required this.syncService});

  void startListening() {
    _subscription =
        Connectivity().onConnectivityChanged.listen((results) async {
      final isOnline = results.any((r) => r != ConnectivityResult.none);
      if (isOnline) await _onBackOnline();
    });
  }

  void stopListening() => _subscription?.cancel();

  Future<bool> isOnline() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }

  Future<void> _onBackOnline() async {
    // 1. Synchroniser la queue en attente en priorité
    await syncService.syncAll();
    // 2. Rafraîchir le cache local
    await syncService.refreshAll();
  }
}
