import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/transaction_type.dart';
import 'default_categories.dart';

/// SQLite 数据库生命周期与初始化管理（支持测试注入内存数据库）。
class DatabaseHelper {
  DatabaseHelper({
    DatabaseFactory? factory,
    this.dbPathOverride,
  }) : _factory = factory ?? databaseFactory;

  static const int databaseVersion = 1;
  static const String databaseFileName = 'duck_count.db';

  final DatabaseFactory _factory;
  final String? dbPathOverride;
  Database? _database;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _open();
    return _database!;
  }

  Future<Database> _open() async {
    final path = dbPathOverride ??
        p.join(await _factory.getDatabasesPath(), databaseFileName);
    return _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: databaseVersion,
        onCreate: _onCreate,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        parent_id INTEGER,
        icon_key TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        is_system INTEGER NOT NULL DEFAULT 0,
        is_archived INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        amount_cents INTEGER NOT NULL,
        category_id INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        occurred_at INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_tx_occurred_at ON transactions(occurred_at DESC, id DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_tx_type_occurred ON transactions(type, occurred_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_tx_category_id ON transactions(category_id)',
    );
    await db.execute(
      'CREATE INDEX idx_cat_type_parent ON categories(type, parent_id, is_archived, sort_order)',
    );

    await _seedDefaultCategories(db);
  }

  Future<void> _seedDefaultCategories(Database db) async {
    await db.transaction((txn) async {
      for (final type in TransactionType.values) {
        final seeds = DefaultCategories.seedsFor(type);
        for (var i = 0; i < seeds.length; i++) {
          final parentSeed = seeds[i];
          final parentId = await txn.insert('categories', {
            'name': parentSeed.name,
            'type': type.dbValue,
            'parent_id': null,
            'icon_key': parentSeed.iconKey,
            'color_value': parentSeed.colorValue,
            'sort_order': i,
            'is_system': 1,
            'is_archived': 0,
          });
          for (var j = 0; j < parentSeed.children.length; j++) {
            final childSeed = parentSeed.children[j];
            await txn.insert('categories', {
              'name': childSeed.name,
              'type': type.dbValue,
              'parent_id': parentId,
              'icon_key': childSeed.iconKey,
              'color_value': childSeed.colorValue,
              'sort_order': j,
              'is_system': 1,
              'is_archived': 0,
            });
          }
        }
      }
    });
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
