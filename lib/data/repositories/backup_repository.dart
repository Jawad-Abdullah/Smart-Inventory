import 'package:sqflite/sqflite.dart';
import 'package:smart_inventory/data/database/db_helper.dart';

class BackupRepository {
  BackupRepository({Future<Database> Function()? databaseProvider})
      : _databaseProvider =
            databaseProvider ?? (() => DatabaseHelper.instance.database);

  final Future<Database> Function() _databaseProvider;

  static const Map<String, Set<String>> _requiredColumns = {
    'users': {
      'id',
      'name',
      'email',
      'password_hash',
      'role',
      'created_at',
    },
    'categories': {'id', 'name'},
    'products': {
      'id',
      'name',
      'sku',
      'quantity',
      'price',
      'category_id',
      'is_deleted',
      'created_at',
      'updated_at',
    },
    'stock_history': {
      'id',
      'product_id',
      'user_id',
      'change_amount',
      'quantity_after',
      'reason',
      'created_at',
    },
  };

  Future<void> createBackup(String destinationPath) async {
    final database = await _databaseProvider();
    await database.rawQuery('VACUUM INTO ?', [destinationPath]);
  }

  static Future<void> validateDatabaseFile(String filePath) async {
    final database = await openDatabase(
      filePath,
      readOnly: true,
      singleInstance: false,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
    );
    try {
      final integrityRows = await database.rawQuery('PRAGMA integrity_check');
      if (integrityRows.length != 1 ||
          integrityRows.single.values.first != 'ok') {
        throw const BackupRepositoryException(
          'The selected file is not a valid SQLite database',
        );
      }

      final tableRows = await database.rawQuery(
        '''
        SELECT name
        FROM sqlite_master
        WHERE type = ? AND name IN (?, ?, ?, ?)
        ''',
        ['table', ..._requiredColumns.keys],
      );
      final tableNames = tableRows.map((row) => row['name'] as String).toSet();
      final missingTables =
          _requiredColumns.keys.toSet().difference(tableNames);
      if (missingTables.isNotEmpty) {
        throw BackupRepositoryException(
          'The backup is missing required tables: '
          '${missingTables.join(', ')}',
        );
      }

      for (final entry in _requiredColumns.entries) {
        final columnRows =
            await database.rawQuery('PRAGMA table_info("${entry.key}")');
        final columns = columnRows.map((row) => row['name'] as String).toSet();
        final missingColumns = entry.value.difference(columns);
        if (missingColumns.isNotEmpty) {
          throw BackupRepositoryException(
            'The backup has an invalid ${entry.key} table',
          );
        }
      }

      final foreignKeyErrors =
          await database.rawQuery('PRAGMA foreign_key_check');
      if (foreignKeyErrors.isNotEmpty) {
        throw const BackupRepositoryException(
          'The backup contains invalid related records',
        );
      }
    } on BackupRepositoryException {
      rethrow;
    } catch (error) {
      throw BackupRepositoryException(
        'The selected file could not be validated: $error',
      );
    } finally {
      await database.close();
    }
  }
}

class BackupRepositoryException implements Exception {
  const BackupRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
