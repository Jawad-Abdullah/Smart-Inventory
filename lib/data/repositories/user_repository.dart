import 'package:smart_inventory/data/database/db_helper.dart';
import 'package:smart_inventory/data/models/user.dart';
import 'package:sqflite/sqflite.dart';

class UserRepository {
  UserRepository({Future<Database> Function()? databaseProvider})
      : _databaseProvider =
            databaseProvider ?? (() => DatabaseHelper.instance.database);

  final Future<Database> Function() _databaseProvider;

  Future<int> createUser(User user) async {
    final database = await _databaseProvider();
    return database.insert(
      'users',
      user.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<User?> getByEmail(String email) async {
    final database = await _databaseProvider();
    final rows = await database.query(
      'users',
      columns: [
        'id',
        'name',
        'email',
        'password_hash',
        'role',
        'created_at',
      ],
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return User.fromMap(rows.first);
  }

  Future<User?> getById(int id) async {
    final database = await _databaseProvider();
    final rows = await database.query(
      'users',
      columns: [
        'id',
        'name',
        'email',
        'password_hash',
        'role',
        'created_at',
      ],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return User.fromMap(rows.first);
  }

  Future<List<User>> getAllUsers() async {
    final database = await _databaseProvider();
    final rows = await database.query(
      'users',
      columns: [
        'id',
        'name',
        'email',
        'password_hash',
        'role',
        'created_at',
      ],
      orderBy: 'name ASC',
    );
    return rows.map(User.fromMap).toList(growable: false);
  }

  Future<int> updatePassword(int userId, String passwordHash) async {
    final database = await _databaseProvider();
    return database.update(
      'users',
      {'password_hash': passwordHash},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  Future<void> changeRole({
    required int actorUserId,
    required int targetUserId,
    required String role,
  }) async {
    if (role != 'Admin' && role != 'Staff') {
      throw const UserRepositoryException('Invalid user role');
    }
    if (actorUserId == targetUserId) {
      throw const UserRepositoryException('You cannot change your own role');
    }
    final database = await _databaseProvider();
    await database.transaction((transaction) async {
      final actorRows = await transaction.query(
        'users',
        columns: ['role'],
        where: 'id = ?',
        whereArgs: [actorUserId],
        limit: 1,
      );
      if (actorRows.isEmpty || actorRows.single['role'] != 'Admin') {
        throw const UserRepositoryException(
          'Administrator access is required',
        );
      }

      final targetRows = await transaction.query(
        'users',
        columns: ['role'],
        where: 'id = ?',
        whereArgs: [targetUserId],
        limit: 1,
      );
      if (targetRows.isEmpty) {
        throw const UserRepositoryException('User not found');
      }
      if (targetRows.single['role'] == role) {
        return;
      }

      await _updateRole(transaction, targetUserId, role);
    });
  }

  Future<int> _updateRole(
    DatabaseExecutor database,
    int userId,
    String role,
  ) async {
    if (role != 'Admin' && role != 'Staff') {
      throw const UserRepositoryException('Invalid user role');
    }
    if (role == 'Staff') {
      final targetRows = await database.query(
        'users',
        columns: ['role'],
        where: 'id = ?',
        whereArgs: [userId],
        limit: 1,
      );
      if (targetRows.isEmpty) {
        throw const UserRepositoryException('User not found');
      }
      if (targetRows.single['role'] == 'Admin') {
        final adminRows = await database.rawQuery(
          'SELECT COUNT(*) AS admin_count FROM users WHERE role = ?',
          ['Admin'],
        );
        ensureCanDemoteLastAdmin(
          adminCount: Sqflite.firstIntValue(adminRows) ?? 0,
        );
      }
    }
    return database.update(
      'users',
      {'role': role},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  static void ensureCanDemoteLastAdmin({required int adminCount}) {
    if (adminCount <= 1) {
      throw const UserRepositoryException(
        'The last administrator cannot be demoted',
      );
    }
  }
}

class UserRepositoryException implements Exception {
  const UserRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
