import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../../domain/entities/sale.dart';
import '../../../data/models/sale_model.dart';

import 'database_helper.dart';

/// Statuts possibles d'une vente offline
enum OfflineSaleStatus { pending, syncing, synced, failed }

class OfflineSaleLocalDataSource {
  static const _table = 'offline_sales';

  Future<Database> get _database async {
    return await DatabaseHelper.instance.database;
  }

  // ── Écriture ────────────────────────────────────────────────────────────────

  /// Sauvegarde une vente offline avec statut `pending`
  Future<void> saveSale(Sale sale) async {
    final db = await _database;
    final payload = {
      'items': sale.items
          .map((i) => SaleItemModel.fromEntity(i).toJson())
          .toList(),
      'paymentMethod': SaleModel.paymentMethodToString(sale.paymentMethod),
      if (sale.branchId != null) 'branchId': sale.branchId,
      if (sale.offlineId != null) 'offlineId': sale.offlineId,
    };

    await db.insert(
      _table,
      {
        'id': sale.id,
        'offlineId': sale.offlineId ?? sale.id,
        'payload': jsonEncode(payload),
        'status': OfflineSaleStatus.pending.name,
        'createdAt': sale.createdAt.millisecondsSinceEpoch,
        'retryCount': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ── Lecture ─────────────────────────────────────────────────────────────────

  /// Retourne toutes les ventes en attente de sync
  Future<List<Map<String, dynamic>>> getPendingSales() async {
    final db = await _database;
    final rows = await db.query(
      _table,
      where: 'status = ? OR status = ?',
      whereArgs: [
        OfflineSaleStatus.pending.name,
        OfflineSaleStatus.failed.name,
      ],
      orderBy: 'createdAt ASC',
    );
    return rows
        .map((r) => jsonDecode(r['payload'] as String) as Map<String, dynamic>)
        .toList();
  }

  /// Retourne le nombre de ventes en attente
  Future<int> getPendingCount() async {
    final db = await _database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $_table WHERE status = ? OR status = ?',
      [OfflineSaleStatus.pending.name, OfflineSaleStatus.failed.name],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Retourne toutes les ventes (pour affichage offline)
  Future<List<Sale>> getAllSales() async {
    final db = await _database;
    final rows = await db.query(_table, orderBy: 'createdAt DESC');
    return rows.map((r) => _rowToSale(r)).toList();
  }

  // ── Mise à jour statut ───────────────────────────────────────────────────────

  Future<void> markAsSyncing(String offlineId) =>
      _updateStatus(offlineId, OfflineSaleStatus.syncing);

  Future<void> markAsSynced(String offlineId) =>
      _updateStatus(offlineId, OfflineSaleStatus.synced);

  Future<void> markAsFailed(String offlineId, {int retryCount = 0}) async {
    final db = await _database;
    await db.update(
      _table,
      {
        'status': OfflineSaleStatus.failed.name,
        'retryCount': retryCount,
      },
      where: 'offlineId = ?',
      whereArgs: [offlineId],
    );
  }

  Future<void> _updateStatus(String offlineId, OfflineSaleStatus status) async {
    final db = await _database;
    await db.update(
      _table,
      {'status': status.name},
      where: 'offlineId = ?',
      whereArgs: [offlineId],
    );
  }

  /// Supprime les ventes synchronisées (nettoyage)
  Future<void> deleteSynced() async {
    final db = await _database;
    await db.delete(
      _table,
      where: 'status = ?',
      whereArgs: [OfflineSaleStatus.synced.name],
    );
  }

  // ── Helper ───────────────────────────────────────────────────────────────────

  Sale _rowToSale(Map<String, dynamic> row) {
    final payload = jsonDecode(row['payload'] as String) as Map<String, dynamic>;
    final items = (payload['items'] as List<dynamic>)
        .map((e) => SaleItemModel.fromJson(e as Map<String, dynamic>).toEntity())
        .toList();

    return Sale(
      id: row['id'] as String,
      items: items,
      total: items.fold(0.0, (s, i) => s + i.subtotal),
      paymentMethod: SaleModel.parsePaymentMethod(
          payload['paymentMethod'] as String? ?? 'CASH'),
      companyId: '',
      branchId: payload['branchId'] as String?,
      offlineId: row['offlineId'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['createdAt'] as int),
    );
  }
}
