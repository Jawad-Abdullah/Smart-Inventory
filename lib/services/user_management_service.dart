import 'package:smart_inventory/data/models/user.dart';
import 'package:smart_inventory/data/repositories/user_repository.dart';

class UserManagementService {
  UserManagementService({UserRepository? repository})
      : _repository = repository ?? UserRepository();

  final UserRepository _repository;

  Future<List<User>> getUsers(int actorUserId) async {
    final actor = await _repository.getById(actorUserId);
    if (actor?.role != 'Admin') {
      throw const UserManagementException('Administrator access is required');
    }
    return _repository.getAllUsers();
  }

  Future<void> changeRole({
    required int actorUserId,
    required int targetUserId,
    required String role,
  }) async {
    if (actorUserId <= 0 || targetUserId <= 0) {
      throw const UserManagementException('User not found');
    }
    if (actorUserId == targetUserId) {
      throw const UserManagementException('You cannot change your own role');
    }
    if (role != 'Admin' && role != 'Staff') {
      throw const UserManagementException('Invalid user role');
    }
    try {
      await _repository.changeRole(
        actorUserId: actorUserId,
        targetUserId: targetUserId,
        role: role,
      );
    } on UserRepositoryException catch (error) {
      throw UserManagementException(error.message);
    }
  }
}

class UserManagementException implements Exception {
  const UserManagementException(this.message);

  final String message;

  @override
  String toString() => message;
}
