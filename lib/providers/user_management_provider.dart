import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:smart_inventory/data/models/user.dart';
import 'package:smart_inventory/services/user_management_service.dart';

class UserManagementProvider extends ChangeNotifier {
  UserManagementProvider({UserManagementService? service})
      : _service = service ?? UserManagementService();

  final UserManagementService _service;
  List<User> _users = const [];
  bool _loading = false;
  String? _error;
  int _requestId = 0;

  List<User> get users => _users;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> loadUsers(int actorUserId) async {
    final requestId = ++_requestId;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final users = await _service.getUsers(actorUserId);
      if (requestId == _requestId) {
        _users = users;
      }
    } catch (error) {
      if (requestId == _requestId) {
        _error = 'Unable to load users: $error';
      }
    } finally {
      if (requestId == _requestId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> changeRole({
    required int actorUserId,
    required int targetUserId,
    required String role,
  }) async {
    try {
      await _service.changeRole(
        actorUserId: actorUserId,
        targetUserId: targetUserId,
        role: role,
      );
      await loadUsers(actorUserId);
      return _error == null;
    } on UserManagementException catch (error) {
      _error = error.message;
      notifyListeners();
      return false;
    } catch (error) {
      _error = 'Unable to update user role: $error';
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _requestId++;
    super.dispose();
  }
}
