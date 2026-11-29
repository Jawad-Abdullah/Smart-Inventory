import 'package:smart_inventory/data/database/db_helper.dart';
import 'package:smart_inventory/data/models/user.dart';
import 'package:sqflite/sqflite.dart';

class UserRepository {
  Future<int> createUser(User user) async {
    final database = await DatabaseHelper.instance.database;
    return database.insert(
      'users',
      user.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<User?> getByEmail(String email) async {
    final database = await DatabaseHelper.instance.database;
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
    final database = await DatabaseHelper.instance.database;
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
    final database = await DatabaseHelper.instance.database;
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

  Future<int> updateRole(int userId, String role) async {
    final database = await DatabaseHelper.instance.database;
    return database.update(
      'users',
      {'role': role},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  Future<int> updatePassword(int userId, String passwordHash) async {
    final database = await DatabaseHelper.instance.database;
    return database.update(
      'users',
      {'password_hash': passwordHash},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }
}
