import 'package:bcrypt/bcrypt.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/data/models/category.dart';
import 'package:smart_inventory/data/models/user.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static const int _databaseVersion = 3;
  static const String _databaseFileName = 'smart_inventory.db';

  Database? _database;
  String? _databasePath;

  Future<String> get databasePath async {
    if (_databasePath != null) {
      return _databasePath!;
    }
    final directory = await getDatabasesPath();
    _databasePath = path.join(directory, _databaseFileName);
    return _databasePath!;
  }

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    final fullPath = await databasePath;
    _database = await openDatabase(
      fullPath,
      version: _databaseVersion,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _database!;
  }

  Future<void> closeDatabase() async {
    final database = _database;
    _database = null;
    if (database != null && database.isOpen) {
      await database.close();
    }
  }

  Future<void> _onCreate(Database database, int version) async {
    await database.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL CHECK (role IN ('Admin', 'Staff')),
        created_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE
      )
    ''');
    await database.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        sku TEXT NOT NULL UNIQUE,
        quantity INTEGER NOT NULL CHECK (quantity >= 0),
        price REAL NOT NULL CHECK (price > 0),
        category_id INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories (id)
      )
    ''');
    await database.execute(
      'CREATE INDEX idx_products_sku ON products (sku)',
    );
    await database.execute(
      'CREATE INDEX idx_products_category_id ON products (category_id)',
    );
    await database.execute('''
      CREATE TABLE stock_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        change_amount INTEGER NOT NULL,
        quantity_after INTEGER NOT NULL CHECK (quantity_after >= 0),
        reason TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (product_id) REFERENCES products (id),
        FOREIGN KEY (user_id) REFERENCES users (id)
      )
    ''');
    await database.execute(
      'CREATE INDEX idx_stock_history_product_id '
      'ON stock_history (product_id)',
    );

    await _seedInitialData(database);
  }

  Future<void> _seedInitialData(Database database) async {
    final timestamp = DateTime.now().toIso8601String();
    final passwordHash = await compute(_hashPassword, defaultAdminPassword);
    final admin = User(
      name: defaultAdminName,
      email: defaultAdminEmail,
      passwordHash: passwordHash,
      role: defaultAdminRole,
      createdAt: timestamp,
    );
    final batch = database.batch();
    batch.insert('users', admin.toMap());
    for (final name in defaultCategoryNames) {
      batch.insert('categories', Category(name: name).toMap());
    }
    await batch.commit(noResult: true);
  }

  Future<void> _onUpgrade(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await database.execute(
        'CREATE INDEX IF NOT EXISTS idx_products_sku ON products (sku)',
      );
      await database.execute(
        'CREATE INDEX IF NOT EXISTS idx_products_category_id '
        'ON products (category_id)',
      );
    }
    if (oldVersion < 3) {
      await database.execute(
        'CREATE INDEX IF NOT EXISTS idx_stock_history_product_id '
        'ON stock_history (product_id)',
      );
    }
  }
}

String _hashPassword(String password) {
  return BCrypt.hashpw(password, BCrypt.gensalt());
}
