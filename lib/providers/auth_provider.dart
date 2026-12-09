import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_inventory/data/models/user.dart';
import 'package:smart_inventory/services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? authService})
      : _authService = authService ?? AuthService();

  static const String _sessionUserIdKey = 'logged_in_user_id';

  final AuthService _authService;
  User? _currentUser;
  bool _isLoading = false;
  String? _error;

  User? get currentUser => _currentUser;
  bool get isAdmin => _currentUser?.role == 'Admin';
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<bool> login(String email, String password) async {
    _setLoading(true);
    _error = null;
    try {
      final user = await _authService.login(email, password);
      await _saveSession(user.id);
      _currentUser = user;
      return true;
    } on AuthException catch (exception) {
      _error = exception.message;
      return false;
    } catch (_) {
      _error = 'Invalid email or password';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> register(
    String name,
    String email,
    String password,
  ) async {
    _setLoading(true);
    _error = null;
    try {
      final user = await _authService.register(name, email, password);
      await _saveSession(user.id);
      _currentUser = user;
      return true;
    } on AuthException catch (exception) {
      _error = exception.message;
      return false;
    } catch (_) {
      _error = 'Unable to create account';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> changePassword({
    required int userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    _setLoading(true);
    _error = null;
    try {
      final user = await _authService.changePassword(
        userId: userId,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      if (_currentUser?.id == userId) {
        _currentUser = user;
      }
      return true;
    } on AuthException catch (exception) {
      _error = exception.message;
      return false;
    } catch (error) {
      _error = 'Unable to change password: $error';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _currentUser = null;
    _error = null;
    notifyListeners();
  }

  Future<void> tryAutoLogin() async {
    _isLoading = true;
    try {
      final preferences = await SharedPreferences.getInstance();
      final userId = preferences.getInt(_sessionUserIdKey);
      if (userId == null) {
        _currentUser = null;
        return;
      }

      final user = await _authService.getCurrentUser(userId);
      if (user == null) {
        await preferences.remove(_sessionUserIdKey);
        _currentUser = null;
      } else {
        _currentUser = user;
      }
    } catch (_) {
      _currentUser = null;
      _error = 'Unable to restore your session';
    } finally {
      _isLoading = false;
    }
  }

  Future<void> _saveSession(int? userId) async {
    if (userId == null) {
      throw const AuthException('Unable to start the session');
    }
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_sessionUserIdKey, userId);
  }

  void clearError() {
    if (_error == null) {
      return;
    }
    _error = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
