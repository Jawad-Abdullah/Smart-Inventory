import 'package:bcrypt/bcrypt.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/data/repositories/user_repository.dart';
import 'package:smart_inventory/services/auth_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database database;
  late UserRepository repository;
  late AuthService service;
  late String originalHash;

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
    originalHash = BCrypt.hashpw(
      'correct-current',
      BCrypt.gensalt(logRounds: 4),
    );
    await database.insert('users', {
      'id': 1,
      'name': 'Test User',
      'email': 'test@example.com',
      'password_hash': originalHash,
      'role': 'Staff',
      'created_at': '2025-01-01',
    });
    repository = UserRepository(databaseProvider: () async => database);
    service = AuthService(repository: repository);
  });

  tearDown(() async {
    await database.close();
  });

  test('rejects a password change when the current password is wrong',
      () async {
    await expectLater(
      service.changePassword(
        userId: 1,
        currentPassword: 'wrong-current',
        newPassword: 'new-password-123',
      ),
      throwsA(
        isA<AuthException>().having(
          (error) => error.message,
          'message',
          'Current password is incorrect',
        ),
      ),
    );

    expect((await repository.getById(1))?.passwordHash, originalHash);
  });

  test('stores the new hash so only the new password can log in', () async {
    await service.changePassword(
      userId: 1,
      currentPassword: 'correct-current',
      newPassword: 'new-password-123',
    );

    expect((await repository.getById(1))?.passwordHash, isNot(originalHash));
    await expectLater(
      service.login('test@example.com', 'correct-current'),
      throwsA(isA<AuthException>()),
    );
    expect(
      (await service.login('test@example.com', 'new-password-123')).id,
      1,
    );
  });
}
