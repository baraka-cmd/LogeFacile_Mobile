import 'package:flutter/foundation.dart';

import '../../domain/entities/logefacile_admin.dart';
import '../../domain/repositories/logefacile_admin_repository.dart';
import '../../data/repositories/logefacile_admin_repository_impl.dart';

class LogeFacileAdminProvider extends ChangeNotifier {
  final LogeFacileAdminRepository _repository;

  LogeFacileAdminProvider({LogeFacileAdminRepository? repository})
    : _repository = repository ?? LogeFacileAdminRepositoryImpl();

  LogeFacileAdminDashboard? _dashboard;
  List<AdminUserSummary> _users = [];
  List<AdminListingSummary> _listings = [];
  bool _loading = false;
  bool _actionLoading = false;
  String? _error;

  LogeFacileAdminDashboard? get dashboard => _dashboard;
  List<AdminUserSummary> get users => List.unmodifiable(_users);
  List<AdminListingSummary> get listings => List.unmodifiable(_listings);
  bool get loading => _loading;
  bool get actionLoading => _actionLoading;
  String? get error => _error;

  /// Charge uniquement les ressources autorisées par les capacités Laravel.
  /// Chaque appel est isolé afin qu'un 403 sur un module ne bloque pas les autres.
  Future<void> loadAvailable({
    required bool canViewDashboard,
    required bool canViewUsers,
    required bool canViewListings,
  }) async {
    _loading = true;
    _error = null;

    // Efface immédiatement les données précédentes : le même Provider peut
    // survivre à une déconnexion puis à la connexion d'un compte moins privilégié.
    _dashboard = null;
    _users = [];
    _listings = [];
    notifyListeners();
    final errors = <String>[];

    if (canViewDashboard) {
      try {
        _dashboard = await _repository.getDashboard();
      } catch (error) {
        errors.add(error.toString());
      }
    }
    if (canViewUsers) {
      try {
        _users = await _repository.getUsers();
      } catch (error) {
        errors.add(error.toString());
      }
    }
    if (canViewListings) {
      try {
        _listings = await _repository.getListings();
      } catch (error) {
        errors.add(error.toString());
      }
    }

    _error = errors.isEmpty ? null : errors.join(' • ');
    _loading = false;
    notifyListeners();
  }

  Future<void> loadAll() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _repository.getDashboard(),
        _repository.getUsers(),
        _repository.getListings(),
      ]);
      _dashboard = results[0] as LogeFacileAdminDashboard;
      _users = results[1] as List<AdminUserSummary>;
      _listings = results[2] as List<AdminListingSummary>;
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadUsers({String? search, String? status}) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _users = await _repository.getUsers(search: search, status: status);
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadListings({String? search, String? moderationStatus}) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _listings = await _repository.getListings(
        search: search,
        moderationStatus: moderationStatus,
      );
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<AdminListingSummary?> getListingDetail(int listingId) async {
    _actionLoading = true;
    _error = null;
    notifyListeners();
    try {
      return await _repository.getListingDetail(listingId);
    } catch (error) {
      _error = error.toString();
      return null;
    } finally {
      _actionLoading = false;
      notifyListeners();
    }
  }

  Future<bool> toggleUser(AdminUserSummary user) async {
    _actionLoading = true;
    _error = null;
    notifyListeners();
    try {
      if (user.isActive) {
        await _repository.deactivateUser(user.id);
      } else {
        await _repository.activateUser(user.id);
      }
      await loadUsers();
      return true;
    } catch (error) {
      _error = error.toString();
      notifyListeners();
      return false;
    } finally {
      _actionLoading = false;
      notifyListeners();
    }
  }

  Future<bool> moderateListing(
    AdminListingSummary listing,
    String status,
    String? reason,
  ) async {
    _actionLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.moderateListing(listing.id, status, reason);
      await loadListings();
      return true;
    } catch (error) {
      _error = error.toString();
      notifyListeners();
      return false;
    } finally {
      _actionLoading = false;
      notifyListeners();
    }
  }
}
