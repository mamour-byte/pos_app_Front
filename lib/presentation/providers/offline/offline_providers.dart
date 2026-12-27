import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flow/core/database/app_database.dart';
import 'package:flow/core/network/connectivity_service.dart';
import 'package:flow/core/sync/sync_service.dart';
import 'package:flow/services/http_service.dart';

// Provider pour la base de données locale
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase();
});

// Provider pour le SyncService
final syncServiceProvider = Provider<SyncService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final httpService = HttpService();
  // Utiliser le getter dio de HttpService qui initialise si nécessaire
  return SyncService(db: db, dio: httpService.dio);
});

// Provider pour le ConnectivityService
final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  final syncService = ref.watch(syncServiceProvider);
  return ConnectivityService(syncService: syncService);
});

// Provider pour le statut de la connectivité
final connectivityStatusProvider = StreamProvider<ConnectionStatus>((ref) {
  final connectivityService = ref.watch(connectivityServiceProvider);
  return connectivityService.statusStream;
});
