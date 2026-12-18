import 'package:flutter/foundation.dart';

import '../../domain/entities/visit.dart';
import '../../domain/repositories/visit_repository.dart';
import '../../data/repositories/visit_repository_impl.dart';

class VisitProvider extends ChangeNotifier {
  VisitProvider({VisitRepository? repository})
      : _repository = repository ?? VisitRepositoryImpl();

  final VisitRepository _repository;
  List<Visit> _visits = [];
  Visit? _currentVisit;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isSubmitting = false;
  int? _updatingVisitId;
  String? _errorMessage;
  int _currentPage = 0;
  int _total = 0;
  final int _perPage = 20;
  bool _hasMore = false;
  bool? _ownerMode;
  int? _listingId;
  String? _search;
  String? _category;
  Map<String, int> _summary = const {};
  int _listRequestToken = 0;
  int _detailRequestToken = 0;
  int? _activeUserId;
  bool _authenticated = false;

  List<Visit> get visits => List.unmodifiable(_visits);
  Visit? get currentVisit => _currentVisit;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isSubmitting => _isSubmitting;
  int? get updatingVisitId => _updatingVisitId;
  String? get errorMessage => _errorMessage;
  int get total => _total;
  bool get hasMore => _hasMore;
  Map<String, int> get summary => Map.unmodifiable(_summary);

  int get pendingCount => _ownerMode == true
      ? (_summary['pending_action'] ?? 0) + (_summary['reschedule_action'] ?? 0)
      : _summary['in_progress'] ??
            ((_summary['pending_action'] ?? 0) +
                (_summary['tenant_confirmation'] ?? 0) +
                (_summary['reschedule_action'] ?? 0));
  int get confirmedCount => _summary['confirmed'] ?? 0;
  int get todayCount => _summary['today'] ?? 0;
  int get completedCount => _summary['completed'] ?? 0;

  void onAuthenticationChanged({required bool authenticated, int? userId}) {
    final nextUserId = authenticated ? userId : null;
    if (_authenticated == authenticated && _activeUserId == nextUserId) return;
    _authenticated = authenticated;
    _activeUserId = nextUserId;
    clearSessionState(notify: false);
  }

  void clearSessionState({bool notify = true}) {
    _listRequestToken++;
    _detailRequestToken++;
    _visits = [];
    _currentVisit = null;
    _isLoading = false;
    _isLoadingMore = false;
    _isSubmitting = false;
    _updatingVisitId = null;
    _errorMessage = null;
    _currentPage = 0;
    _total = 0;
    _hasMore = false;
    _ownerMode = null;
    _listingId = null;
    _search = null;
    _category = null;
    _summary = const {};
    if (notify) notifyListeners();
  }

  Future<void> loadVisits({
    required bool ownerMode,
    bool refresh = false,
    int? listingId,
    String? search,
    String? category,
  }) async {
    final contextChanged = _ownerMode != ownerMode || _listingId != listingId;
    final queryChanged = _search != search || _category != category;
    if (_isLoading && !refresh && !contextChanged && !queryChanged) return;
    final requestToken = ++_listRequestToken;
    _ownerMode = ownerMode;
    _listingId = listingId;
    _search = search;
    _category = category;
    _isLoading = true;
    _errorMessage = null;
    if (refresh || contextChanged || queryChanged) {
      _visits = [];
      _isLoadingMore = false;
      _currentPage = 0;
      _hasMore = false;
    }
    notifyListeners();
    try {
      final page = await _repository.getVisits(
        ownerMode: ownerMode,
        listingId: listingId,
        page: 1,
        perPage: _perPage,
        search: _search,
        category: _category,
      );
      if (requestToken != _listRequestToken) return;
      _visits = page.visits;
      _currentPage = page.currentPage;
      _total = page.total;
      _hasMore = page.hasMore;
      _summary = page.summary;
    } catch (error) {
      if (requestToken == _listRequestToken) _errorMessage = _cleanError(error);
    } finally {
      if (requestToken == _listRequestToken) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || !_hasMore || _ownerMode == null) return;
    final requestToken = _listRequestToken;
    _isLoadingMore = true;
    notifyListeners();
    try {
      final page = await _repository.getVisits(
        ownerMode: _ownerMode!,
        listingId: _listingId,
        page: _currentPage + 1,
        perPage: _perPage,
        search: _search,
        category: _category,
      );
      if (requestToken != _listRequestToken) return;
      final knownIds = _visits.map((visit) => visit.id).toSet();
      _visits = [
        ..._visits,
        ...page.visits.where((visit) => !knownIds.contains(visit.id)),
      ];
      _currentPage = page.currentPage;
      _total = page.total;
      _hasMore = page.hasMore;
      _summary = page.summary;
    } catch (error) {
      if (requestToken == _listRequestToken) _errorMessage = _cleanError(error);
    } finally {
      if (requestToken == _listRequestToken) {
        _isLoadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadVisit({required int id, required bool ownerMode}) async {
    final requestToken = ++_detailRequestToken;
    _isLoading = true;
    _errorMessage = null;
    _currentVisit = null;
    notifyListeners();
    try {
      final visit = await _repository.getVisit(id: id, ownerMode: ownerMode);
      if (requestToken != _detailRequestToken) return;
      _currentVisit = visit;
      _replaceVisit(_currentVisit!);
    } catch (error) {
      if (requestToken == _detailRequestToken) {
        _errorMessage = _cleanError(error);
      }
    } finally {
      if (requestToken == _detailRequestToken) {
        _isLoading = false;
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
      _replaceVisit(visit, addIfMissing: true);
      await _refreshSummary();
      return visit;
    } catch (error) {
      _errorMessage = _cleanError(error);
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> acceptVisit(int id) =>
      _performAction(id, (repository) => repository.acceptVisit(id));
  Future<bool> rejectVisit(int id, {String? reason}) => _performAction(
    id,
    (repository) => repository.rejectVisit(id, reason: reason),
  );
  Future<bool> confirmVisit({required int id, required bool ownerMode}) =>
      _performAction(
        id,
        (repository) => repository.confirmVisit(id: id, ownerMode: ownerMode),
      );
  Future<bool> declineProposal({
    required int id,
    required bool ownerMode,
    String? reason,
  }) => _performAction(
    id,
    (repository) => repository.declineProposal(
      id: id,
      ownerMode: ownerMode,
      reason: reason,
    ),
  );
  Future<bool> proposeTime({
    required int id,
    required bool ownerMode,
    required DateTime proposedFor,
    String? reason,
  }) => _performAction(
    id,
    (repository) => repository.proposeTime(
      id: id,
      ownerMode: ownerMode,
      proposedFor: proposedFor,
      reason: reason,
    ),
  );
  Future<bool> cancelVisit({
    required int id,
    required bool ownerMode,
    String? reason,
  }) => _performAction(
    id,
    (repository) =>
        repository.cancelVisit(id: id, ownerMode: ownerMode, reason: reason),
  );
  Future<bool> completeVisit(
    int id, {
    required bool noShow,
    String? noShowBy,
    String? reason,
  }) => _performAction(
    id,
    (repository) => repository.completeVisit(
      id,
      noShow: noShow,
      noShowBy: noShowBy,
      reason: reason,
    ),
  );

  void clearCurrentVisit() {
    _detailRequestToken++;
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
      await _refreshSummary();
      return true;
    } catch (error) {
      _errorMessage = _cleanError(error);
      return false;
    } finally {
      _updatingVisitId = null;
      notifyListeners();
    }
  }

  Future<void> _refreshSummary() async {
    if (_ownerMode == null) return;
    try {
      final page = await _repository.getVisits(
        ownerMode: _ownerMode!,
        listingId: _listingId,
        page: 1,
        perPage: 1,
        search: _search,
        category: _category,
      );
      _summary = page.summary;
      _total = page.total;
    } catch (_) {
      // The primary action already succeeded; a summary refresh must not
      // turn that success into a visible action failure.
    }
  }

  bool _matchesCurrentCategory(Visit visit) {
    final isOwner = _ownerMode == true;
    return switch (_category) {
      'action_required' => visit.nextActionBy == (isOwner ? 'owner' : 'tenant'),
      'confirmed' => visit.status == 'confirmed',
      'today' => visit.isToday,
      'upcoming' => visit.isUpcoming,
      'completed' => visit.status == 'completed' || visit.status == 'no_show',
      'history' => const {
        'rejected',
        'cancelled',
        'expired',
        'completed',
        'no_show',
      }.contains(visit.status),
      _ => true,
    };
  }

  void _replaceVisit(Visit visit, {bool addIfMissing = false}) {
    final index = _visits.indexWhere((item) => item.id == visit.id);
    final matchesCategory = _matchesCurrentCategory(visit);

    if (index == -1) {
      if (addIfMissing && matchesCategory) {
        _visits = [visit, ..._visits];
        _total += 1;
      }
      return;
    }

    if (!matchesCategory) {
      _visits = [..._visits]..removeAt(index);
      if (_total > 0) _total -= 1;
      return;
    }

    _visits = [
      for (var i = 0; i < _visits.length; i++)
        if (i == index) visit else _visits[i],
    ];
  }

  String _cleanError(Object error) =>
      error.toString().replaceFirst('Exception: ', '');
}
