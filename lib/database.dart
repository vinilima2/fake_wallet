import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

class Expense extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(max: 50)();
  TextColumn get name => text().named('name')();
  RealColumn get value => real()();
  IntColumn get category => integer().references(Category, #id)();
  BoolColumn get fixed => boolean()();
  DateTimeColumn get expenseDate => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
}

class Category extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get icon => text()();
  TextColumn get description => text()();
  IntColumn get color => integer()();
}

class Investment extends Table {
  IntColumn get id => integer().autoIncrement()();
  RealColumn get btcAmount => real().withDefault(const Constant(0.0))();
  RealColumn get usdAmount => real().withDefault(const Constant(0.0))();
  RealColumn get otherInvestments => real().withDefault(const Constant(0.0))();
}

@DriftDatabase(tables: [Expense, Category, Investment])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.createTable(investment);
          }
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'fake_wallet_db');
  }
}
