part of '../app_database.dart';

extension BranchDao on AppDatabase {

  Future<void> cacheBranches(List<BranchesCompanion> rows) async {
    await batch((b) {
      b.deleteWhere(branches, (_) => const Constant(true));
      b.insertAllOnConflictUpdate(branches, rows);
    });
  }

  Future<List<Branche>> getBranches() => select(branches).get();

  Stream<List<Branche>> watchBranches() => select(branches).watch();

  Future<Branche?> getBranchById(String id) =>
      (select(branches)..where((b) => b.id.equals(id))).getSingleOrNull();

  // Sauvegarder l'utilisateur connecté
  Future<void> saveCurrentUser({
    required String userId,
    required String name,
    required String role,
    required String companyId,
    String? phoneNumber,
    String? branchId,
  }) async {
    await delete(currentUser).go();
    await into(currentUser).insert(CurrentUserCompanion(
      userId: Value(userId),
      name: Value(name),
      phoneNumber: Value(phoneNumber),
      role: Value(role),
      companyId: Value(companyId),
      branchId: Value(branchId),
    ));
  }

  Future<CurrentUserData?> getCurrentUser() =>
      select(currentUser).getSingleOrNull();

  Future<void> clearCurrentUser() => delete(currentUser).go();
}
