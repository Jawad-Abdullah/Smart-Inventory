import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';
import 'package:smart_inventory/data/repositories/backup_repository.dart';
import 'package:smart_inventory/services/backup_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory directory;
  late Database database;
  late String databasePath;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('inventory-backup-test-');
    databasePath = '${directory.path}${Platform.pathSeparator}live.db';
    database = await _createDatabase(databasePath, 'Current');
  });

  tearDown(() async {
    if (database.isOpen) {
      await database.close();
    }
    await directory.delete(recursive: true);
  });

  test('backup can be shared and validated as a complete SQLite database',
      () async {
    String? sharedPath;
    final service = BackupService(
      repository: BackupRepository(databaseProvider: () async => database),
      temporaryDirectoryProvider: () async => directory,
      share: (files, {subject}) async {
        sharedPath = files.single.path;
        return const ShareResult('shared', ShareResultStatus.success);
      },
    );

    await service.createAndShareBackup();

    expect(sharedPath, isNotNull);
    await BackupRepository.validateDatabaseFile(sharedPath!);
    final sharedFile = File(sharedPath!);
    expect(await sharedFile.exists(), isTrue);
    await sharedFile.delete();
  });

  test('restore replaces data only after validating the backup', () async {
    final backupPath =
        '${directory.path}${Platform.pathSeparator}valid_backup.db';
    final backupDatabase = await _createDatabase(backupPath, 'Restored');
    await backupDatabase.close();

    final service = BackupService(
      repository: BackupRepository(databaseProvider: () async => database),
      databasePathProvider: () async => databasePath,
      closeDatabase: () async => database.close(),
      openDatabase: () async {
        database = await databaseFactoryFfi.openDatabase(databasePath);
      },
    );

    await service.restoreFromFile(backupPath);

    final rows = await database.query('categories', columns: ['name']);
    expect(rows.single['name'], 'Restored');
  });

  test('invalid backup leaves the current database untouched', () async {
    final invalidPath =
        '${directory.path}${Platform.pathSeparator}invalid_backup.db';
    await File(invalidPath).writeAsString('not a SQLite database');
    final service = BackupService(
      repository: BackupRepository(databaseProvider: () async => database),
      databasePathProvider: () async => databasePath,
      closeDatabase: () async => database.close(),
      openDatabase: () async {
        database = await databaseFactoryFfi.openDatabase(databasePath);
      },
    );

    await expectLater(
      service.restoreFromFile(invalidPath),
      throwsA(isA<BackupRepositoryException>()),
    );
    expect(database.isOpen, isTrue);
    final rows = await database.query('categories', columns: ['name']);
    expect(rows.single['name'], 'Current');
  });
}

Future<Database> _createDatabase(String path, String categoryName) async {
  final database = await databaseFactoryFfi.openDatabase(path);
  await database.execute('''
    CREATE TABLE users (
      id INTEGER PRIMARY KEY,
      name TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      role TEXT NOT NULL,
      created_at TEXT NOT NULL
    )
  ''');
  await database.execute('''
    CREATE TABLE categories (
      id INTEGER PRIMARY KEY,
      name TEXT NOT NULL UNIQUE
    )
  ''');
  await database.execute('''
    CREATE TABLE products (
      id INTEGER PRIMARY KEY,
      name TEXT NOT NULL,
      sku TEXT NOT NULL UNIQUE,
      quantity INTEGER NOT NULL,
      price REAL NOT NULL,
      category_id INTEGER NOT NULL,
      is_deleted INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (category_id) REFERENCES categories (id)
    )
  ''');
  await database.execute('''
    CREATE TABLE stock_history (
      id INTEGER PRIMARY KEY,
      product_id INTEGER NOT NULL,
      user_id INTEGER NOT NULL,
      change_amount INTEGER NOT NULL,
      quantity_after INTEGER NOT NULL,
      reason TEXT NOT NULL,
      created_at TEXT NOT NULL,
      FOREIGN KEY (product_id) REFERENCES products (id),
      FOREIGN KEY (user_id) REFERENCES users (id)
    )
  ''');
  await database.insert('categories', {'id': 1, 'name': categoryName});
  return database;
}
