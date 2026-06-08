part of '../app_database.dart';

// Types d'entités synchronisables
enum SyncEntityType { sale, cashSession, stockMovement }

// Opérations possibles
enum SyncOperation { create, update, close }

extension SyncQueueDao on AppDatabase {

  Future<void> enqueue({
    required String id,
    required SyncEntityType entityType,
    required SyncOperation operation,
    required Map<String, dynamic> payload,
  }) async {
    await into(syncQueue).insert(SyncQueueCompanion(
      id: Value(id),
      entityType: Value(entityType.name.toUpperCase()),
      operation: Value(operation.name.toUpperCase()),
      payload: Value(jsonEncode(payload)),
    ));
  }

  Future<List<SyncQueueData>> getPending() =>
      (select(syncQueue)
            ..where((q) => q.status.equals('PENDING'))
            ..orderBy([(q) => OrderingTerm.asc(q.createdAt)]))
          .get();

  Future<void> markSynced(String id) =>
      (update(syncQueue)..where((q) => q.id.equals(id))).write(
        SyncQueueCompanion(
          status: const Value('SYNCED'),
          syncedAt: Value(DateTime.now()),
        ),
      );

  Future<void> markError(String id, String error) async {
    final row = await (select(syncQueue)..where((q) => q.id.equals(id)))
        .getSingleOrNull();
    final retries = (row?.retryCount ?? 0) + 1;
    await (update(syncQueue)..where((q) => q.id.equals(id))).write(
      SyncQueueCompanion(
        status: const Value('ERROR'),
        errorMessage: Value(error),
        retryCount: Value(retries),
      ),
    );
  }

  // Remettre en PENDING pour un retry manuel
  Future<void> retry(String id) =>
      (update(syncQueue)..where((q) => q.id.equals(id))).write(
        const SyncQueueCompanion(status: Value('PENDING')),
      );

  // Nombre d'éléments en attente — pour le badge UI
  Stream<int> watchPendingCount() =>
      (select(syncQueue)..where((q) => q.status.equals('PENDING')))
          .watch()
          .map((list) => list.length);

  // Nettoyage des entrées synchronisées après 7 jours
  Future<void> cleanSynced() async {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    await (delete(syncQueue)
          ..where(
            (q) =>
                q.status.equals('SYNCED') &
                q.createdAt.isSmallerThanValue(cutoff),
          ))
        .go();
  }

  // Surveillance des ventes hors-ligne en attente (PENDING ou ERROR)
  Stream<int> watchPendingSalesCount() =>
      (select(syncQueue)
            ..where((q) =>
                q.entityType.equals('SALE') &
                (q.status.equals('PENDING') | q.status.equals('ERROR'))))
          .watch()
          .map((list) => list.length);

  // Obtention du nombre de ventes hors-ligne en attente
  Future<int> getPendingSalesCount() =>
      (select(syncQueue)
            ..where((q) =>
                q.entityType.equals('SALE') &
                (q.status.equals('PENDING') | q.status.equals('ERROR'))))
          .get()
          .then((list) => list.length);

  // Récupération de toutes les ventes hors-ligne non synchronisées (PENDING ou ERROR)
  Future<List<SyncQueueData>> getOfflineSales() =>
      (select(syncQueue)
            ..where((q) =>
                q.entityType.equals('SALE') &
                q.operation.equals('CREATE') &
                (q.status.equals('PENDING') | q.status.equals('ERROR')))
            ..orderBy([(q) => OrderingTerm.desc(q.createdAt)]))
          .get();
}

