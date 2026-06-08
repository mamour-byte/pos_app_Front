part of '../app_database.dart';

extension CashSessionDao on AppDatabase {

  // Ouvrir une session localement
  Future<String> openSessionLocally({
    required String localId,
    required String cashierId,
    required String branchId,
    required double openingBalance,
  }) async {
    await into(cashSessions).insert(CashSessionsCompanion(
      id: Value(localId),
      cashierId: Value(cashierId),
      branchId: Value(branchId),
      openingBalance: Value(openingBalance),
      status: const Value('OPEN'),
    ));
    return localId;
  }

  // Fermer une session localement
  Future<void> closeSessionLocally(
    String sessionId, {
    required double closingBalance,
    required double expectedBalance,
  }) async {
    await (update(cashSessions)..where((s) => s.id.equals(sessionId)))
        .write(CashSessionsCompanion(
      status: const Value('CLOSED'),
      closingBalance: Value(closingBalance),
      expectedBalance: Value(expectedBalance),
      closedAt: Value(DateTime.now()),
    ));
  }

  Future<CashSession?> getOpenSession(String cashierId) =>
      (select(cashSessions)
            ..where(
              (s) =>
                  s.cashierId.equals(cashierId) & s.status.equals('OPEN'),
            ))
          .getSingleOrNull();

  Stream<CashSession?> watchOpenSession(String cashierId) =>
      (select(cashSessions)
            ..where(
              (s) =>
                  s.cashierId.equals(cashierId) & s.status.equals('OPEN'),
            ))
          .watchSingleOrNull();

  Future<void> markSessionSynced(String localId, String remoteId) async {
    // Mettre à jour l'id local avec l'id backend après sync
    await (update(cashSessions)..where((s) => s.id.equals(localId)))
        .write(CashSessionsCompanion(
      id: Value(remoteId),
      synced: const Value(true),
    ));
  }
}
