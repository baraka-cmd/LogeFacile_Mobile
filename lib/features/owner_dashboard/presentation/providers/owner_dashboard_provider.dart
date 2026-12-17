import 'package:flutter/foundation.dart';

import '../../domain/entities/owner_dashboard.dart';
import '../../domain/repositories/owner_dashboard_repository.dart';
import '../../data/repositories/owner_dashboard_repository_impl.dart';

class OwnerDashboardProvider extends ChangeNotifier {
  final OwnerDashboardRepository _repository;

  OwnerDashboardProvider({OwnerDashboardRepository? repository})
    : _repository = repository ?? OwnerDashboardRepositoryImpl();

  OwnerDashboard? _dashboard;
  bool _loading = false;
  String? _error;

  OwnerDashboard? get dashboard => _dashboard;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load({bool refresh = false}) async {
    if (_loading) return;
    _loading = true;
    if (!refresh) _dashboard = null;
    _error = null;
    notifyListeners();

    try {
      _dashboard = await _repository.getDashboard();
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> dismissOnboarding() async {
    try {
      await _repository.dismissOnboarding();
      await load(refresh: true);
      return true;
    } catch (error) {
      _error = error.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> reopenOnboarding() async {
    try {
      await _repository.reopenOnboarding();
      await load(refresh: true);
      return true;
    } catch (error) {
      _error = error.toString();
      notifyListeners();
      return false;
    }
  }
}
