import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';
part 'daos/product_dao.dart';
part 'daos/branch_dao.dart';
part 'daos/cash_session_dao.dart';
part 'daos/sync_queue_dao.dart';

// ── Produits ──────────────────────────────────────────────────────────────────

class Products extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  RealColumn get price => real()();
  TextColumn get sku => text().nullable()();
  TextColumn get barcode => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  BoolColumn get trackStock => boolean().withDefault(const Constant(false))();
  TextColumn get categoryId => text().nullable()();
  TextColumn get categoryName => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Catégories ────────────────────────────────────────────────────────────────

class ProductCategories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Stocks par boutique ───────────────────────────────────────────────────────

class ProductStocks extends Table {
  TextColumn get productId => text()();
  TextColumn get branchId => text()();
  IntColumn get stock => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {productId, branchId};
}

// ── Boutiques ─────────────────────────────────────────────────────────────────

class Branches extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get address => text().nullable()();
  TextColumn get phone => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Sessions de caisse ────────────────────────────────────────────────────────

class CashSessions extends Table {
  TextColumn get id => text()();           // UUID local jusqu'à sync
  TextColumn get cashierId => text()();
  TextColumn get branchId => text()();
  TextColumn get status => text().withDefault(const Constant('OPEN'))();
  RealColumn get openingBalance => real()();
  RealColumn get closingBalance => real().nullable()();
  RealColumn get expectedBalance => real().nullable()();
  DateTimeColumn get openedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get closedAt => dateTime().nullable()();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Utilisateur connecté (singleton) ─────────────────────────────────────────

class CurrentUser extends Table {
  IntColumn get rowId => integer().autoIncrement()();  // toujours 1 seul enregistrement
  TextColumn get userId => text()();
  TextColumn get name => text()();
  TextColumn get phoneNumber => text().nullable()();
  TextColumn get role => text()();
  TextColumn get companyId => text()();
  TextColumn get branchId => text().nullable()();
}

// ── File de synchronisation générique ────────────────────────────────────────

class SyncQueue extends Table {
  TextColumn get id => text()();                  // UUID local
  TextColumn get entityType => text()();          // SALE, CASH_SESSION, STOCK_MOVEMENT
  TextColumn get operation => text()();           // CREATE, UPDATE, CLOSE
  TextColumn get payload => text()();             // JSON
  TextColumn get status => text()
      .withDefault(const Constant('PENDING'))();  // PENDING, SYNCED, ERROR
  TextColumn get errorMessage => text().nullable()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get syncedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Database ──────────────────────────────────────────────────────────────────

@DriftDatabase(tables: [
  Products,
  ProductCategories,
  ProductStocks,
  Branches,
  CashSessions,
  CurrentUser,
  SyncQueue,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, from, to) async {
          // Migrations futures ici
        },
      );

  static QueryExecutor _openConnection() {
    return LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, 'pos.db'));
      return NativeDatabase.createInBackground(file);
    });
  }
}
