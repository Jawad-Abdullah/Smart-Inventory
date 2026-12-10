import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:smart_inventory/data/database/db_helper.dart';
import 'package:smart_inventory/data/repositories/backup_repository.dart';

class BackupService {
  BackupService({
    BackupRepository? repository,
    Future<Directory> Function()? temporaryDirectoryProvider,
    Future<ShareResult> Function(List<XFile> files, {String? subject})? share,
    Future<String> Function()? databasePathProvider,
    Future<void> Function()? closeDatabase,
    Future<void> Function()? openDatabase,
  })  : _repository = repository ?? BackupRepository(),
        _temporaryDirectoryProvider =
            temporaryDirectoryProvider ?? getTemporaryDirectory,
        _share = share ?? Share.shareXFiles,
        _databasePathProvider = databasePathProvider ??
            (() => DatabaseHelper.instance.databasePath),
        _closeDatabase = closeDatabase ?? DatabaseHelper.instance.closeDatabase,
        _openDatabase = openDatabase ?? _openDefaultDatabase;

  final BackupRepository _repository;
  final Future<Directory> Function() _temporaryDirectoryProvider;
  final Future<ShareResult> Function(List<XFile> files, {String? subject})
      _share;
  final Future<String> Function() _databasePathProvider;
  final Future<void> Function() _closeDatabase;
  final Future<void> Function() _openDatabase;

  Future<void> createAndShareBackup() async {
    final directory = await _temporaryDirectoryProvider();
    final timestamp = DateTime.now().toUtc().toIso8601String().replaceAll(
          RegExp(r'[^0-9]'),
          '',
        );
    final backupPath = path.join(
      directory.path,
      'smart_inventory_backup_$timestamp.db',
    );
    await _repository.createBackup(backupPath);
    final backupFile = File(backupPath);
    if (!await backupFile.exists() || await backupFile.length() == 0) {
      throw const BackupServiceException('The database backup is empty');
    }
    await _share(
      [XFile(backupPath, mimeType: 'application/vnd.sqlite3')],
      subject: 'Smart Inventory database backup',
    );
  }

  Future<void> restoreFromFile(String sourcePath) async {
    final source = File(sourcePath);
    if (!await source.exists() || await source.length() == 0) {
      throw const BackupServiceException('The selected backup file is empty');
    }
    await BackupRepository.validateDatabaseFile(sourcePath);

    final databasePath = await _databasePathProvider();
    final stagingPath = '$databasePath.restore.tmp';
    final rollbackPath = '$databasePath.rollback';
    final stagedFile = File(stagingPath);
    final currentFile = File(databasePath);
    final rollbackFile = File(rollbackPath);
    var databaseClosed = false;
    var originalMoved = false;

    try {
      if (await stagedFile.exists()) {
        await stagedFile.delete();
      }
      if (await rollbackFile.exists()) {
        await rollbackFile.delete();
      }
      await source.copy(stagingPath);
      await BackupRepository.validateDatabaseFile(stagingPath);

      await _closeDatabase();
      databaseClosed = true;
      if (!await currentFile.exists()) {
        throw const BackupServiceException(
          'The current database file could not be found',
        );
      }
      await currentFile.rename(rollbackPath);
      originalMoved = true;
      await stagedFile.rename(databasePath);

      await BackupRepository.validateDatabaseFile(databasePath);
      await _openDatabase();
    } catch (error) {
      if (databaseClosed) {
        await _closeDatabase();
      }
      if (originalMoved) {
        if (await currentFile.exists()) {
          await currentFile.delete();
        }
        if (await rollbackFile.exists()) {
          await rollbackFile.rename(databasePath);
        }
        await _openDatabase();
      }
      if (error is BackupServiceException ||
          error is BackupRepositoryException) {
        throw BackupServiceException(error.toString());
      }
      throw BackupServiceException('Unable to restore the backup: $error');
    } finally {
      if (await stagedFile.exists()) {
        await stagedFile.delete();
      }
      if (originalMoved && await rollbackFile.exists()) {
        await rollbackFile.delete();
      }
    }
  }

  static Future<void> _openDefaultDatabase() async {
    await DatabaseHelper.instance.database;
  }
}

class BackupServiceException implements Exception {
  const BackupServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
