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
  List<AdminListingModerationEventSummary> _listingHistory = [];
  List<AdminListingReportSummary> _listingReports = [];
  List<AdminListingReportSummary> _listingReportInbox = [];
  int _listingReportTotal = 0;
  int _listingReportCurrentPage = 1;
  int _listingReportLastPage = 1;
  bool _listingReportHasMore = false;
  Map<String, int> _listingStatistics = {};
  int _listingTotal = 0;
  int _listingCurrentPage = 1;
  int _listingLastPage = 1;
  bool _listingHasMore = false;
  Map<String, String> _listingFilters = {};
  Map<String, String> _listingReportFilters = {};
  bool _loading = false;
  bool _actionLoading = false;
  String? _error;

  LogeFacileAdminDashboard? get dashboard => _dashboard;
  List<AdminUserSummary> get users => List.unmodifiable(_users);
  List<AdminListingSummary> get listings => List.unmodifiable(_listings);
  List<AdminListingModerationEventSummary> get listingHistory =>
      List.unmodifiable(_listingHistory);
  List<AdminListingReportSummary> get listingReports =>
      List.unmodifiable(_listingReports);
  List<AdminListingReportSummary> get listingReportInbox =>
      List.unmodifiable(_listingReportInbox);
  int get listingReportTotal => _listingReportTotal;
  int get listingReportCurrentPage => _listingReportCurrentPage;
  int get listingReportLastPage => _listingReportLastPage;
  bool get listingReportHasMore => _listingReportHasMore;
  Map<String, int> get listingStatistics => Map.unmodifiable(_listingStatistics);
  int get listingTotal => _listingTotal;
  int get listingCurrentPage => _listingCurrentPage;
  int get listingLastPage => _listingLastPage;
  bool get listingHasMore => _listingHasMore;
  bool get loading => _loading;
  bool get actionLoading => _actionLoading;
  String? get error => _error;

  Future<void> loadAll() async {
    _loading = true;
    _error = null;
    notifyListeners();
    final errors = <String>[];

    try {
      _dashboard = await _repository.getDashboard();
    } catch (error) {
      errors.add('Tableau de bord : $error');
    }

    try {
      _users = await _repository.getUsers();
    } catch (error) {
      errors.add('Utilisateurs : $error');
    }

    try {
      final listingPage = await _repository.getListings();
      _listings = listingPage.items;
      _listingStatistics = listingPage.statistics;
      _listingTotal = listingPage.total;
      _listingCurrentPage = listingPage.currentPage;
      _listingLastPage = listingPage.lastPage;
      _listingHasMore = listingPage.hasMore;
    } catch (error) {
      errors.add('Annonces : $error');
    }

    _error = errors.isEmpty ? null : errors.join('\n');
    _loading = false;
    notifyListeners();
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

  Future<void> loadListings({
    Map<String, String> filters = const {},
  }) async {
    _listingFilters = Map<String, String>.from(filters);
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final page = await _repository.getListings(filters: filters);
      _listings = page.items;
      _listingStatistics = page.statistics;
      _listingTotal = page.total;
      _listingCurrentPage = page.currentPage;
      _listingLastPage = page.lastPage;
      _listingHasMore = page.hasMore;
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadListingHistory(int listingId) async {
    _actionLoading = true;
    _error = null;
    notifyListeners();
    try {
      _listingHistory = await _repository.getListingHistory(listingId);
    } catch (error) {
      _error = error.toString();
    } finally {
      _actionLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadListingReports(int listingId) async {
    _actionLoading = true;
    _error = null;
    notifyListeners();
    try {
      _listingReports = await _repository.getListingReports(listingId);
    } catch (error) {
      _error = error.toString();
    } finally {
      _actionLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadListingReportInbox({
    Map<String, String> filters = const {},
  }) async {
    _listingReportFilters = Map<String, String>.from(filters);
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final page = await _repository.getListingReportInbox(filters: filters);
      _listingReportInbox = page.items;
      _listingReportTotal = page.total;
      _listingReportCurrentPage = page.currentPage;
      _listingReportLastPage = page.lastPage;
      _listingReportHasMore = page.hasMore;
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreListingReports({
    Map<String, String> filters = const {},
  }) async {
    if (_loading || !_listingReportHasMore) return;
    _listingReportFilters = Map<String, String>.from(filters);
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final page = await _repository.getListingReportInbox(
        filters: {
          ...filters,
          'page': (_listingReportCurrentPage + 1).toString(),
        },
      );
      _listingReportInbox = [..._listingReportInbox, ...page.items];
      _listingReportTotal = page.total;
      _listingReportCurrentPage = page.currentPage;
      _listingReportLastPage = page.lastPage;
      _listingReportHasMore = page.hasMore;
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> assignListingReport(int reportId) async {
    _actionLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.assignListingReport(reportId);
      await loadListingReportInbox(filters: _listingReportFilters);
      return true;
    } catch (error) {
      _error = error.toString();
      return false;
    } finally {
      _actionLoading = false;
      notifyListeners();
    }
  }

  Future<bool> resolveListingReport(
    int reportId, {
    required String resolutionCode,
    required String resolution,
  }) async {
    _actionLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.resolveListingReport(
        reportId,
        resolutionCode: resolutionCode,
        resolution: resolution,
      );
      await loadListingReportInbox(filters: _listingReportFilters);
      return true;
    } catch (error) {
      _error = error.toString();
      return false;
    } finally {
      _actionLoading = false;
      notifyListeners();
    }
  }

  Future<bool> dismissListingReport(
    int reportId, {
    required String resolution,
  }) async {
    _actionLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.dismissListingReport(
        reportId,
        resolution: resolution,
      );
      await loadListingReportInbox(filters: _listingReportFilters);
      return true;
    } catch (error) {
      _error = error.toString();
      return false;
    } finally {
      _actionLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreListings({
    Map<String, String> filters = const {},
  }) async {
    if (_loading || !_listingHasMore) return;
    _listingFilters = Map<String, String>.from(filters);
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final page = await _repository.getListings(
        filters: {
          ...filters,
          'page': (_listingCurrentPage + 1).toString(),
        },
      );
      _listings = [..._listings, ...page.items];
      _listingStatistics = page.statistics;
      _listingTotal = page.total;
      _listingCurrentPage = page.currentPage;
      _listingLastPage = page.lastPage;
      _listingHasMore = page.hasMore;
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
      await loadAll();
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
    AdminListingSummary listing, {
    required String action,
    required String reasonCode,
    required String reason,
    String? removalScope,
    List<int> reportIds = const [],
  }) async {
    _actionLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.moderateListing(
        listing.id,
        action: action,
        reasonCode: reasonCode,
        reason: reason,
        removalScope: removalScope,
        reportIds: reportIds,
      );
      await loadListings(filters: _listingFilters);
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
