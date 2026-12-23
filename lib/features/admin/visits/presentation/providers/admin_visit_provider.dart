import 'package:flutter/foundation.dart';

import '../../data/models/admin_visit_model.dart';
import '../../data/models/visit_dispute_model.dart';
import '../../data/sources/admin_visit_api.dart';

class AdminVisitProvider extends ChangeNotifier {
  final AdminVisitApi _api;
  AdminVisitProvider({AdminVisitApi? api}) : _api = api ?? AdminVisitApi();

  bool isLoading = false;
  bool isLoadingMore = false;
  bool isActionRunning = false;
  String? errorMessage;
  List<AdminVisitModel> visits = [];
  List<Map<String, dynamic>> ownerGroups = [];
  int ownerPage = 1;
  int ownerLastPage = 1;
  bool isLoadingMoreOwners = false;
  Map<String, dynamic> summary = {};
  int currentPage = 1;
  int lastPage = 1;
  int total = 0;
  AdminVisitModel? selectedVisit;
  List<VisitDisputeModel> disputes = [];
  VisitDisputeModel? selectedDispute;
  List<Map<String, dynamic>> escalationRecipients = [];
  int disputePage = 1;
  int disputeLastPage = 1;
  final Map<String, String> visitFilters = {'per_page': '25'};
  final Map<String, String> disputeFilters = {'per_page': '25'};
  bool _pendingVisitReload = false;
  bool _pendingVisitReset = true;
  int? _pendingVisitPage;

  bool get hasMoreVisits => currentPage < lastPage;
  bool get hasMoreDisputes => disputePage < disputeLastPage;
  bool get hasMoreOwners => ownerPage < ownerLastPage;

  Future<void> loadVisits({bool reset = true, int? page}) async {
    if (isLoading) {
      _pendingVisitReload = true;
      _pendingVisitReset = reset;
      _pendingVisitPage = page;
      return;
    }
    if (reset) {
      currentPage = page ?? 1;
      visits = [];
    }
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final response = await _api.visits({
        ...visitFilters,
        'page': '$currentPage',
      });
      final page = AdminVisitPage.fromJson(response);
      visits = reset ? page.visits : [...visits, ...page.visits];
      summary = page.summary;
      currentPage = page.currentPage;
      lastPage = page.lastPage;
      total = page.total;
      if (reset) await loadOwnerGroups();
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      await _finishLoading();
    }
  }

  Future<void> _finishLoading() async {
    isLoading = false;
    notifyListeners();
    if (!_pendingVisitReload) return;

    final reset = _pendingVisitReset;
    final page = _pendingVisitPage;
    _pendingVisitReload = false;
    _pendingVisitReset = true;
    _pendingVisitPage = null;
    await loadVisits(reset: reset, page: page);
  }

  Future<void> loadOwnerGroups() async {
    try {
      final filters = Map<String, String>.from(visitFilters)
        ..remove('owner_id');
      filters['page'] = '1';
      final response = await _api.owners(filters);
      final data = response['data'] is List
          ? response['data'] as List
          : const [];
      ownerGroups = data
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      final pagination = response['pagination'] is Map
          ? Map<String, dynamic>.from(response['pagination'])
          : <String, dynamic>{};
      ownerPage = (pagination['current_page'] as num?)?.toInt() ?? 1;
      ownerLastPage = (pagination['last_page'] as num?)?.toInt() ?? 1;
      notifyListeners();
    } catch (_) {
      // The visit list remains usable if the grouped summary endpoint fails.
      ownerGroups = [];
    }
  }

  Future<void> loadMoreOwnerGroups() async {
    if (isLoadingMoreOwners || !hasMoreOwners) return;
    isLoadingMoreOwners = true;
    notifyListeners();
    try {
      final filters = Map<String, String>.from(visitFilters)
        ..remove('owner_id');
      final nextPage = ownerPage + 1;
      filters['page'] = '$nextPage';
      final response = await _api.owners(filters);
      final data = response['data'] is List
          ? response['data'] as List
          : const [];
      ownerGroups = [
        ...ownerGroups,
        ...data.whereType<Map>().map((item) => Map<String, dynamic>.from(item)),
      ];
      final pagination = response['pagination'] is Map
          ? Map<String, dynamic>.from(response['pagination'])
          : <String, dynamic>{};
      ownerPage = (pagination['current_page'] as num?)?.toInt() ?? nextPage;
      ownerLastPage =
          (pagination['last_page'] as num?)?.toInt() ?? ownerLastPage;
    } finally {
      isLoadingMoreOwners = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreVisits() async {
    if (isLoadingMore || !hasMoreVisits) return;
    isLoadingMore = true;
    currentPage += 1;
    notifyListeners();
    try {
      final response = await _api.visits({
        ...visitFilters,
        'page': '$currentPage',
      });
      final page = AdminVisitPage.fromJson(response);
      visits = [...visits, ...page.visits];
      currentPage = page.currentPage;
      lastPage = page.lastPage;
      total = page.total;
    } catch (error) {
      currentPage -= 1;
      errorMessage = error.toString();
    } finally {
      isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> loadVisit(int id) async {
    isLoading = true;
    errorMessage = null;
    selectedVisit = null;
    notifyListeners();
    try {
      final response = await _api.visit(id);
      selectedVisit = AdminVisitModel.fromJson(
        Map<String, dynamic>.from(response['data'] as Map),
      );
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      await _finishLoading();
    }
  }

  Future<void> loadDisputes({bool reset = true}) async {
    if (isLoading) return;
    if (reset) {
      disputePage = 1;
      disputes = [];
    }
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final response = await _api.disputes({
        ...disputeFilters,
        'page': '$disputePage',
      });
      final data = response['data'] is List
          ? response['data'] as List
          : const [];
      final items = data
          .whereType<Map>()
          .map((e) => VisitDisputeModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      disputes = reset ? items : [...disputes, ...items];
      final pagination = response['pagination'] is Map
          ? Map<String, dynamic>.from(response['pagination'])
          : <String, dynamic>{};
      disputePage = (pagination['current_page'] as num?)?.toInt() ?? 1;
      disputeLastPage = (pagination['last_page'] as num?)?.toInt() ?? 1;
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      await _finishLoading();
    }
  }

  Future<void> loadMoreDisputes() async {
    if (isLoadingMore || !hasMoreDisputes) return;
    isLoadingMore = true;
    disputePage += 1;
    notifyListeners();
    try {
      final response = await _api.disputes({
        ...disputeFilters,
        'page': '$disputePage',
      });
      final data = response['data'] is List
          ? response['data'] as List
          : const [];
      disputes = [
        ...disputes,
        ...data.whereType<Map>().map(
          (e) => VisitDisputeModel.fromJson(Map<String, dynamic>.from(e)),
        ),
      ];
      final pagination = response['pagination'] is Map
          ? Map<String, dynamic>.from(response['pagination'])
          : <String, dynamic>{};
      disputePage =
          (pagination['current_page'] as num?)?.toInt() ?? disputePage;
      disputeLastPage =
          (pagination['last_page'] as num?)?.toInt() ?? disputeLastPage;
    } catch (error) {
      disputePage -= 1;
      errorMessage = error.toString();
    } finally {
      isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> loadDispute(int id) async {
    isLoading = true;
    errorMessage = null;
    selectedDispute = null;
    notifyListeners();
    try {
      final response = await _api.dispute(id);
      selectedDispute = VisitDisputeModel.fromJson(
        Map<String, dynamic>.from(response['data'] as Map),
      );
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      await _finishLoading();
    }
  }

  Future<void> runAction(
    Future<void> Function() action, {
    int? disputeId,
  }) async {
    isActionRunning = true;
    errorMessage = null;
    notifyListeners();
    try {
      await action();
      if (disputeId != null) {
        final response = await _api.dispute(disputeId);
        selectedDispute = VisitDisputeModel.fromJson(
          Map<String, dynamic>.from(response['data'] as Map),
        );
      }
      await loadDisputes();
    } catch (error) {
      errorMessage = error.toString();
      rethrow;
    } finally {
      isActionRunning = false;
      notifyListeners();
    }
  }

  Future<int> createDispute(
    int visitId,
    String category,
    String description, {
    int? subjectUserId,
    List<int> contestedEventIds = const [],
  }) async {
    isActionRunning = true;
    errorMessage = null;
    notifyListeners();
    try {
      final response = await _api.openDispute(
        visitId,
        category,
        description,
        subjectUserId: subjectUserId,
        contestedEventIds: contestedEventIds,
      );
      final id = (response['data']?['id'] as num?)?.toInt();
      if (id == null)
        throw Exception(
          'La réponse API ne contient pas la référence du dossier.',
        );
      await loadVisit(visitId);
      return id;
    } catch (error) {
      errorMessage = error.toString();
      rethrow;
    } finally {
      isActionRunning = false;
      notifyListeners();
    }
  }

  Future<void> apiAssign(int id, int? userId) async {
    await _api.assign(id, userId);
  }

  Future<void> apiRequestExplanation(
    int id,
    int recipientId,
    String body,
  ) async {
    await _api.requestExplanation(id, recipientId, body);
  }

  Future<void> apiRequestEvidence(int id, int recipientId, String body) async {
    await _api.requestEvidence(id, recipientId, body);
  }

  Future<void> apiResolve(
    int id,
    String resolution,
    String reason, {
    bool notifyParticipants = true,
  }) async {
    await _api.resolve(
      id,
      resolution,
      reason,
      notifyParticipants: notifyParticipants,
    );
  }

  Future<void> apiDismiss(int id, String reason) async {
    await _api.dismiss(id, reason);
  }

  Future<void> loadEscalationRecipients() async {
    try {
      final response = await _api.escalationRecipients();
      final data = response['data'] is List
          ? response['data'] as List
          : const [];
      escalationRecipients = data
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      errorMessage = null;
      notifyListeners();
    } catch (error) {
      errorMessage = error.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> apiEscalate(int id, String reason, int recipientId) async {
    await _api.escalate(id, reason, recipientId);
  }

  Future<void> openEvidence(int disputeId, int evidenceId, String name) =>
      _api.openEvidence(disputeId, evidenceId, name);
}
