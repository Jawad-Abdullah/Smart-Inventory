import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:smart_inventory/data/repositories/dashboard_repository.dart';

class DashboardProvider extends ChangeNotifier {
  DashboardProvider({DashboardRepository? repository})
      : _repository = repository ?? DashboardRepository();

  final DashboardRepository _repository;
  DashboardData? _data;
  bool _loading = false;
  String? _error;
  int _requestId = 0;

  DashboardData? get data => _data;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> refresh() async {
    final requestId = ++_requestId;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _repository.getDashboardData();
      if (requestId == _requestId) {
        _data = data;
      }
    } catch (error) {
      if (requestId == _requestId) {
        _error = 'Unable to load dashboard: $error';
      }
    } finally {
      if (requestId == _requestId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _requestId++;
    super.dispose();
  }
}
