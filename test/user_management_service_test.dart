import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/data/repositories/user_repository.dart';
import 'package:smart_inventory/services/user_management_service.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database database;
  late UserRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await database.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL CHECK (role IN ('Admin', 'Staff')),
        created_at TEXT NOT NULL
      )
    ''');
    await database.insert('users', {
      'id': 1,
      'name': 'First admin',
      'email': 'first@example.com',
      'password_hash': 'hash',
      'role': 'Admin',
      'created_at': '2025-01-01',
    });
    await database.insert('users', {
      'id': 2,
      'name': 'Second admin',
      'email': 'second@example.com',
      'password_hash': 'hash',
      'role': 'Admin',
      'created_at': '2025-01-01',
    });
    repository = UserRepository(databaseProvider: () async => database);
  });

  tearDown(() async {
    await database.close();
  });

  test('refuses to demote the last remaining administrator', () async {
    await repository.changeRole(
      actorUserId: 1,
      targetUserId: 2,
      role: 'Staff',
    );

    final rows = await database.rawQuery(
      'SELECT COUNT(*) AS admin_count FROM users WHERE role = ?',
      ['Admin'],
    );
    final adminCount = Sqflite.firstIntValue(rows)!;
    await expectLater(
      Future<void>.sync(
        () => UserRepository.ensureCanDemoteLastAdmin(
          adminCount: adminCount,
        ),
      ),
      throwsA(
        isA<UserRepositoryException>().having(
          (error) => error.message,
          'message',
          'The last administrator cannot be demoted',
        ),
      ),
    );

    expect((await repository.getById(1))?.role, 'Admin');
    expect((await repository.getById(2))?.role, 'Staff');
  });

  test('an administrator cannot change their own role', () async {
    final service = UserManagementService(repository: repository);

    await expectLater(
      service.changeRole(
        actorUserId: 1,
        targetUserId: 1,
        role: 'Staff',
      ),
      throwsA(isA<UserManagementException>()),
    );

    expect((await repository.getById(1))?.role, 'Admin');
  });
}
