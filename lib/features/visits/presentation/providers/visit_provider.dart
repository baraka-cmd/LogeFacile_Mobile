import 'package:flutter/foundation.dart';

import '../../domain/entities/visit.dart';
import '../../domain/entities/visit_page.dart';
import '../../domain/entities/visit_listing_option.dart';
import '../../domain/repositories/visit_repository.dart';
import '../../data/repositories/visit_repository_impl.dart';

class VisitProvider extends ChangeNotifier {
  VisitProvider({VisitRepository? repository})
    : _repository = repository ?? VisitRepositoryImpl();

  final VisitRepository _repository;
  List<Visit> _visits = [];
  Visit? _currentVisit;
  bool _isLoadingList = false;
  bool _isLoadingDetail = false;
  bool _isLoadingMore = false;
  bool _isSubmitting = false;
  int? _updatingVisitId;
  String? _errorMessage;
  int _currentPage = 0;
  bool _hasMore = true;
  int _listRequestVersion = 0;
  int _detailRequestVersion = 0;
  bool _ownerMode = false;
  int? _listingId;
  String? _status;
  String? _search;
  String? _period;
  String? _sort = 'newest';
  Map<String, int> _counts = const {};
  Map<String, int> _statusCounts = const {};
  int _totalCount = 0;
  List<VisitListingOption> _ownerListings = [];
  bool _isLoadingOwnerListings = false;

  List<Visit> get visits => List.unmodifiable(_visits);
  Visit? get currentVisit => _currentVisit;
  bool get isLoading => _isLoadingList || _isLoadingDetail;
  bool get isLoadingMore => _isLoadingMore;
  bool get isSubmitting => _isSubmitting;
  int? get updatingVisitId => _updatingVisitId;
  String? get errorMessage => _errorMessage;
  bool get hasMore => _hasMore;
  int get totalCount => _totalCount;
  List<VisitListingOption> get ownerListings => List.unmodifiable(_ownerListings);
  bool get isLoadingOwnerListings => _isLoadingOwnerListings;
  Map<String, int> get statusCounts => Map.unmodifiable(_statusCounts);
  int get pendingCount => _counts['action_required'] ??
      _visits.where((visit) => visit.status == 'pending').length;
  int get proposalsReceivedCount => _counts['proposals_received'] ??
      _visits.where((visit) => visit.status == 'reschedule_pending').length;
  int get confirmedCount => _counts['confirmed'] ??
      _visits.where((visit) => visit.status == 'confirmed').length;
  int get todayCount => _counts['today'] ??
      _visits.where((visit) => visit.isToday && visit.status == 'confirmed').length;
  int get upcomingCount => _counts['upcoming'] ??
      _visits.where((visit) => visit.isUpcoming).length;
  int get completedCount => _counts['completed'] ??
      _visits.where((visit) => visit.status == 'completed').length;

  Future<void> loadOwnerListings() async {
    if (_isLoadingOwnerListings) return;
    _isLoadingOwnerListings = true;
    notifyListeners();
    try {
      _ownerListings = await _repository.getOwnerListings();
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoadingOwnerListings = false;
      notifyListeners();
    }
  }

  Future<void> loadVisits({
    required bool ownerMode,
    bool refresh = false,
    int? listingId,
    String? status,
    String? search,
    String? period,
    String? sort,
  }) async {
    if (_isLoadingList && !refresh) return;
    _ownerMode = ownerMode;
    _listingId = listingId;
    _status = status;
    _search = search;
    _period = period;
    _sort = sort ?? _sort;
    final requestVersion = ++_listRequestVersion;
    final page = refresh || _currentPage == 0 ? 1 : _currentPage;
    _isLoadingList = true;
    _errorMessage = null;
    if (refresh) {
      _currentPage = 0;
      _hasMore = true;
    }
    notifyListeners();

    try {
      final result = await _repository.getVisits(
        ownerMode: ownerMode,
        page: page,
        listingId: listingId,
        status: status,
        search: search,
        period: period,
        sort: _sort,
      );
      if (requestVersion != _listRequestVersion) return;
      _applyPage(result, append: false);
    } catch (error) {
      if (requestVersion == _listRequestVersion) {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      if (requestVersion == _listRequestVersion) {
        _isLoadingList = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMoreVisits() async {
    if (_isLoadingMore || _isLoadingList || !_hasMore) return;
    final requestVersion = _listRequestVersion;
    _isLoadingMore = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.getVisits(
        ownerMode: _ownerMode,
        page: _currentPage + 1,
        listingId: _listingId,
        status: _status,
        search: _search,
        period: _period,
        sort: _sort,
      );
      if (requestVersion != _listRequestVersion) return;
      _applyPage(result, append: true);
    } catch (error) {
      // Keep already displayed rows when a later page fails.
      if (requestVersion == _listRequestVersion) {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  void _applyPage(VisitPage page, {required bool append}) {
    if (append) {
      final knownIds = _visits.map((visit) => visit.id).toSet();
      _visits = [
        ..._visits,
        ...page.visits.where((visit) => !knownIds.contains(visit.id)),
      ];
    } else {
      _visits = page.visits;
    }
    _currentPage = page.currentPage;
    _hasMore = page.hasMore;
    _totalCount = page.total;
    _counts = page.counts;
    _statusCounts = page.statusCounts;
  }

  Future<void> loadVisit({required int id, required bool ownerMode}) async {
    _ownerMode = ownerMode;
    final requestVersion = ++_detailRequestVersion;
    _isLoadingDetail = true;
    _errorMessage = null;
    _currentVisit = null;
    notifyListeners();
    try {
      final visit = await _repository.getVisit(id: id, ownerMode: ownerMode);
      if (requestVersion != _detailRequestVersion) return;
      _currentVisit = visit;
      _replaceVisit(visit);
    } catch (error) {
      if (requestVersion == _detailRequestVersion) {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      if (requestVersion == _detailRequestVersion) {
        _isLoadingDetail = false;
        notifyListeners();
      }
    }
  }

  Future<Visit?> requestVisit({
    required int listingId,
    required DateTime requestedFor,
    String? message,
  }) async {
    if (_isSubmitting) return null;
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final visit = await _repository.requestVisit(
        listingId: listingId,
        requestedFor: requestedFor,
        message: message,
      );
      _replaceVisit(visit);
      _totalCount += 1;
      return visit;
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> acceptVisit(int id) => _performAction(id, (repository) {
    return repository.acceptVisit(id);
  });

  Future<bool> rejectVisit(int id, {String? reason}) =>
      _performAction(id, (repository) {
        return repository.rejectVisit(id, reason: reason);
      });

  Future<bool> confirmVisit({required int id, required bool ownerMode}) =>
      _performAction(id, (repository) {
        return repository.confirmVisit(id: id, ownerMode: ownerMode);
      });

  Future<bool> proposeTime({
    required int id,
    required bool ownerMode,
    required DateTime proposedFor,
    String? reason,
  }) => _performAction(id, (repository) {
    return repository.proposeTime(
      id: id,
      ownerMode: ownerMode,
      proposedFor: proposedFor,
      reason: reason,
    );
  });

  Future<bool> cancelVisit({
    required int id,
    required bool ownerMode,
    String? reason,
  }) => _performAction(id, (repository) {
    return repository.cancelVisit(id: id, ownerMode: ownerMode, reason: reason);
  });

  Future<bool> completeVisit(
    int id, {
    required bool noShow,
    String? noShowBy,
    String? reason,
  }) => _performAction(id, (repository) {
    return repository.completeVisit(
      id,
      noShow: noShow,
      noShowBy: noShowBy,
      reason: reason,
    );
  });

  void clearCurrentVisit() {
    _detailRequestVersion++;
    _currentVisit = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _performAction(
    int id,
    Future<Visit> Function(VisitRepository repository) action,
  ) async {
    if (_updatingVisitId != null) return false;
    _updatingVisitId = id;
    _errorMessage = null;
    notifyListeners();
    try {
      final visit = await action(_repository);
      _currentVisit = visit;
      _replaceVisit(visit);
      await loadVisits(
        ownerMode: _ownerMode,
        refresh: true,
        listingId: _listingId,
        status: _status,
        search: _search,
        period: _period,
        sort: _sort,
      );
      return true;
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _updatingVisitId = null;
      notifyListeners();
    }
  }

  void _replaceVisit(Visit visit) {
    final index = _visits.indexWhere((item) => item.id == visit.id);
    if (index == -1) {
      _visits = [visit, ..._visits];
    } else {
      _visits = [
        for (var i = 0; i < _visits.length; i++)
          if (i == index) visit else _visits[i],
      ];
    }
  }
}
