import 'package:bcrypt/bcrypt.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:smart_inventory/data/models/user.dart';
import 'package:smart_inventory/data/repositories/user_repository.dart';

class AuthService {
  static const String sessionUserIdKey = 'logged_in_user_id';

  AuthService({UserRepository? repository})
      : _repository = repository ?? UserRepository();

  final UserRepository _repository;

  Future<User> login(String email, String password) async {
    final normalizedEmail = email.trim().toLowerCase();
    final user = await _repository.getByEmail(normalizedEmail);
    final passwordMatches = user == null
        ? false
        : await compute(_verifyPassword, {
            'password': password,
            'hash': user.passwordHash,
          });
    if (user == null || !passwordMatches) {
      throw const AuthException('Invalid email or password');
    }
    return user;
  }

  Future<User> register(
    String name,
    String email,
    String password,
  ) async {
    final trimmedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();

    if (trimmedName.length < 2) {
      throw const AuthException('Name must be at least 2 characters');
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalizedEmail)) {
      throw const AuthException('Enter a valid email');
    }
    if (password.length < 8) {
      throw const AuthException(
        'Password must be at least 8 characters',
      );
    }

    final existingUser = await _repository.getByEmail(normalizedEmail);
    if (existingUser != null) {
      throw const AuthException('An account with this email already exists');
    }

    final user = User(
      name: trimmedName,
      email: normalizedEmail,
      passwordHash: await compute(_hashPassword, password),
      role: 'Staff',
      createdAt: DateTime.now().toIso8601String(),
    );

    try {
      final id = await _repository.createUser(user);
      return (await _repository.getById(id)) ?? user;
    } on DatabaseException {
      throw const AuthException('An account with this email already exists');
    }
  }

  Future<User> changePassword({
    required int userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    if (userId <= 0) {
      throw const AuthException('Your account could not be found');
    }
    if (newPassword.length < 8) {
      throw const AuthException(
        'New password must be at least 8 characters',
      );
    }
    final user = await _repository.getById(userId);
    if (user == null) {
      throw const AuthException('Your account could not be found');
    }
    final passwordMatches = await compute(_verifyPassword, {
      'password': currentPassword,
      'hash': user.passwordHash,
    });
    if (!passwordMatches) {
      throw const AuthException('Current password is incorrect');
    }

    final newHash = await compute(_hashPassword, newPassword);
    final updatedCount = await _repository.updatePassword(userId, newHash);
    if (updatedCount != 1) {
      throw const AuthException('Unable to save the new password');
    }
    final updatedUser = await _repository.getById(userId);
    if (updatedUser == null) {
      throw const AuthException('Your account could not be found');
    }
    return updatedUser;
  }

  Future<void> logout() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(sessionUserIdKey);
  }

  Future<User?> getCurrentUser(int userId) {
    return _repository.getById(userId);
  }
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

bool _verifyPassword(Map<String, String> values) {
  return BCrypt.checkpw(values['password']!, values['hash']!);
}

String _hashPassword(String password) {
  return BCrypt.hashpw(password, BCrypt.gensalt());
}
