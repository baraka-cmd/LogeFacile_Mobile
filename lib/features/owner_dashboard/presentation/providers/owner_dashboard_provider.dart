import 'package:flutter/foundation.dart';

import '../../domain/entities/owner_dashboard.dart';
import '../../domain/repositories/owner_dashboard_repository.dart';
import '../../data/repositories/owner_dashboard_repository_impl.dart';

enum OwnerDashboardStatus {
  initial,
  loading,
  loaded,
  refreshing,
  error,
  unauthorized,
  forbidden,
}

class OwnerDashboardProvider extends ChangeNotifier {
  final OwnerDashboardRepository _repository;

  OwnerDashboardProvider({OwnerDashboardRepository? repository})
    : _repository = repository ?? OwnerDashboardRepositoryImpl();

  OwnerDashboard? _dashboard;
  OwnerDashboardStatus _status = OwnerDashboardStatus.initial;
  String? _error;
  int _requestGeneration = 0;
  int? _activeUserId;
  bool _authenticated = false;

  OwnerDashboard? get dashboard => _dashboard;
  OwnerDashboardStatus get status => _status;
  bool get loading =>
      _status == OwnerDashboardStatus.loading ||
      _status == OwnerDashboardStatus.refreshing;
  String? get error => _error;


  void onAuthenticationChanged({required bool authenticated, int? userId}) {
    final nextUserId = authenticated ? userId : null;
    if (_authenticated == authenticated && _activeUserId == nextUserId) return;
    _authenticated = authenticated;
    _activeUserId = nextUserId;
    clearForSessionChange(notify: false);
  }

  void clearForSessionChange({bool notify = true}) {
    _requestGeneration++;
    _dashboard = null;
    _error = null;
    _status = OwnerDashboardStatus.initial;
    if (notify) notifyListeners();
  }

  Future<void> load({bool refresh = false}) async {
    // Chaque chargement invalide les réponses précédentes : un changement de
    // session propriétaire ne peut pas réafficher les données du compte précédent.
    final generation = ++_requestGeneration;
    _status = refresh && _dashboard != null
        ? OwnerDashboardStatus.refreshing
        : OwnerDashboardStatus.loading;
    _error = null;
    if (!refresh) _dashboard = null;
    notifyListeners();

    try {
      final result = await _repository.getDashboard();
      if (generation != _requestGeneration) return;
      _dashboard = result;
      _status = OwnerDashboardStatus.loaded;
    } catch (error) {
      if (generation != _requestGeneration) return;
      _error = error.toString();
      if (error is OwnerDashboardFailure && error.statusCode == 401) {
        _dashboard = null;
        _status = OwnerDashboardStatus.unauthorized;
      } else if (error is OwnerDashboardFailure && error.statusCode == 403) {
        _dashboard = null;
        _status = OwnerDashboardStatus.forbidden;
      } else {
        _status = OwnerDashboardStatus.error;
      }
    } finally {
      if (generation == _requestGeneration) notifyListeners();
    }
  }

  Future<bool> dismissOnboarding() async {
    try {
      await _repository.dismissOnboarding();
      await load(refresh: true);
      return _status == OwnerDashboardStatus.loaded;
    } catch (error) {
      _setFailure(error);
      return false;
    }
  }

  Future<bool> reopenOnboarding() async {
    try {
      await _repository.reopenOnboarding();
      await load(refresh: true);
      return _status == OwnerDashboardStatus.loaded;
    } catch (error) {
      _setFailure(error);
      return false;
    }
  }

  void _setFailure(Object error) {
    _error = error.toString();
    if (error is OwnerDashboardFailure && error.statusCode == 401) {
      _dashboard = null;
      _status = OwnerDashboardStatus.unauthorized;
    } else if (error is OwnerDashboardFailure && error.statusCode == 403) {
      _dashboard = null;
      _status = OwnerDashboardStatus.forbidden;
    } else {
      _status = OwnerDashboardStatus.error;
    }
    notifyListeners();
  }
}
