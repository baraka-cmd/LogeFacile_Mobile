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
  bool _isSubmitting = false;
  int? _updatingVisitId;
  String? _errorMessage;

  List<Visit> get visits => List.unmodifiable(_visits);
  Visit? get currentVisit => _currentVisit;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  int? get updatingVisitId => _updatingVisitId;
  String? get errorMessage => _errorMessage;
  int get pendingCount => _visits
      .where(
        (visit) => [
          'pending',
          'awaiting_tenant_confirmation',
          'reschedule_pending',
        ].contains(visit.status),
      )
      .length;
  int get confirmedCount =>
      _visits.where((visit) => visit.status == 'confirmed').length;
  int get todayCount => _visits.where((visit) => visit.isToday).length;

  Future<void> loadVisits({
    required bool ownerMode,
    bool refresh = false,
    int? listingId,
  }) async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    if (refresh) notifyListeners();
    try {
      _visits = await _repository.getVisits(
        ownerMode: ownerMode,
        listingId: listingId,
      );
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadVisit({required int id, required bool ownerMode}) async {
    _isLoading = true;
    _errorMessage = null;
    _currentVisit = null;
    notifyListeners();
    try {
      _currentVisit = await _repository.getVisit(id: id, ownerMode: ownerMode);
      _replaceVisit(_currentVisit!);
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Visit?> requestVisit({
    required int listingId,
    required DateTime requestedFor,
    String? message,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final visit = await _repository.requestVisit(
        listingId: listingId,
        requestedFor: requestedFor,
        message: message,
      );
      _visits = [visit, ..._visits];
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

  Future<bool> completeVisit(int id, {required bool noShow}) =>
      _performAction(id, (repository) {
        return repository.completeVisit(id, noShow: noShow);
      });

  void clearCurrentVisit() {
    _currentVisit = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _performAction(
    int id,
    Future<Visit> Function(VisitRepository repository) action,
  ) async {
    _updatingVisitId = id;
    _errorMessage = null;
    notifyListeners();
    try {
      final visit = await action(_repository);
      _currentVisit = visit;
      _replaceVisit(visit);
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
