import 'package:flutter/foundation.dart';

import '../../data/sources/admin_support_api.dart';
import '../../domain/entities/admin_support.dart';

class AdminSupportProvider extends ChangeNotifier {
  AdminSupportProvider({AdminSupportApi? api})
    : _api = api ?? AdminSupportApi();

  final AdminSupportApi _api;

  AdminSupportStats? _stats;
  List<AdminSupportTicket> _tickets = [];
  List<AdminSupportAgent> _agents = [];
  AdminSupportTicket? _selectedTicket;
  final Map<String, String> _filters = {};
  bool _loading = false;
  bool _loadingMore = false;
  bool _actionLoading = false;
  String? _error;
  int _page = 1;
  int _lastPage = 1;
  int _totalTickets = 0;
  bool _reloadQueued = false;
  int? _authenticatedUserId;
  int _sessionGeneration = 0;

  AdminSupportStats? get stats => _stats;
  List<AdminSupportTicket> get tickets => List.unmodifiable(_tickets);
  List<AdminSupportAgent> get agents => List.unmodifiable(_agents);
  AdminSupportTicket? get selectedTicket => _selectedTicket;
  Map<String, String> get filters => Map.unmodifiable(_filters);
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get actionLoading => _actionLoading;
  String? get error => _error;
  bool get hasMore => _page < _lastPage;
  int get currentPage => _page;
  int get lastPage => _lastPage;
  int get totalTickets => _totalTickets;

  void onAuthenticationChanged({required bool authenticated, int? userId}) {
    if (!authenticated || userId != _authenticatedUserId) {
      _stats = null;
      _tickets = [];
      _agents = [];
      _selectedTicket = null;
      _filters.clear();
      _error = null;
      _page = 1;
      _lastPage = 1;
      _totalTickets = 0;
      _reloadQueued = false;
      _authenticatedUserId = authenticated ? userId : null;
      _sessionGeneration++;
      notifyListeners();
    }
  }

  Future<void> loadInbox({bool reset = true}) async {
    if (_loading || _loadingMore) {
      if (reset) _reloadQueued = true;
      return;
    }
    if (reset) {
      _loading = true;
      _page = 1;
    } else {
      if (!hasMore) return;
      _loadingMore = true;
    }
    _error = null;
    final generation = _sessionGeneration;
    notifyListeners();

    try {
      final requestedPage = reset ? 1 : _page + 1;
      final response = await _api.getTickets(
        page: requestedPage,
        perPage: 20,
        search: _filters['search'],
        status: _filters['status'],
        priority: _filters['priority'],
        category: _filters['category'],
        assignedTo: int.tryParse(_filters['assigned_to'] ?? ''),
        unassignedOnly: _filters['unassigned_only'] == '1',
        urgentOnly: _filters['urgent_only'] == '1',
        unreadOnly: _filters['unread_only'] == '1',
        dateFrom: DateTime.tryParse(_filters['date_from'] ?? ''),
        dateTo: DateTime.tryParse(_filters['date_to'] ?? ''),
      );
      if (generation != _sessionGeneration) return;
      final raw = response['data'];
      final pageTickets = raw is List
          ? raw
                .whereType<Map>()
                .map(
                  (item) => AdminSupportTicket.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList(growable: false)
          : <AdminSupportTicket>[];
      final pagination = response['pagination'];
      if (pagination is Map) {
        _page = _readInt(pagination['current_page'], requestedPage);
        _lastPage = _readInt(pagination['last_page'], _page);
        _totalTickets = _readInt(
          pagination['total'],
          reset ? pageTickets.length : _totalTickets + pageTickets.length,
        );
      } else {
        _page = requestedPage;
        _lastPage = _page;
        _totalTickets = reset
            ? pageTickets.length
            : _totalTickets + pageTickets.length;
      }
      if (reset) {
        _tickets = pageTickets;
      } else {
        _tickets = [..._tickets, ...pageTickets];
      }
    } catch (error) {
      if (generation == _sessionGeneration) _error = _message(error);
    } finally {
      _loading = false;
      _loadingMore = false;
      final reloadQueued = _reloadQueued && generation == _sessionGeneration;
      _reloadQueued = false;
      notifyListeners();
      if (reloadQueued) await loadInbox();
    }
  }

  Future<void> loadStats() async {
    final generation = _sessionGeneration;
    try {
      final response = await _api.getStats();
      if (generation != _sessionGeneration) return;
      final data = response['data'];
      if (data is Map) {
        _stats = AdminSupportStats.fromJson(Map<String, dynamic>.from(data));
      }
      notifyListeners();
    } catch (error) {
      if (generation == _sessionGeneration) {
        _error = _message(error);
        notifyListeners();
      }
    }
  }

  Future<void> loadAgents() async {
    final generation = _sessionGeneration;
    try {
      final response = await _api.getAgents();
      if (generation != _sessionGeneration) return;
      final data = response['data'];
      _agents = data is List
          ? data
                .whereType<Map>()
                .map(
                  (item) => AdminSupportAgent.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList(growable: false)
          : [];
      notifyListeners();
    } catch (error) {
      if (generation == _sessionGeneration) {
        _error = _message(error);
        notifyListeners();
      }
    }
  }

  Future<void> loadTicket(int ticketId) async {
    _loading = true;
    _error = null;
    _selectedTicket = null;
    final generation = _sessionGeneration;
    notifyListeners();
    try {
      final response = await _api.getTicket(ticketId);
      if (generation != _sessionGeneration) return;
      final data = response['data'];
      if (data is! Map) throw Exception('Détail du ticket indisponible.');
      _selectedTicket = AdminSupportTicket.fromJson(
        Map<String, dynamic>.from(data),
      );
    } catch (error) {
      if (generation == _sessionGeneration) _error = _message(error);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void setFilter(String key, String? value) {
    if (value == null || value.isEmpty) {
      _filters.remove(key);
    } else {
      _filters[key] = value;
    }
    loadInbox();
  }

  void setDateRange(DateTime? start, DateTime? end) {
    if (start == null || end == null) {
      _filters.remove('date_from');
      _filters.remove('date_to');
    } else {
      _filters['date_from'] = start.toIso8601String();
      _filters['date_to'] = end.toIso8601String();
    }
    loadInbox();
  }

  void clearFilters() {
    _filters.clear();
    loadInbox();
  }

  void setFlag(String key, bool enabled) {
    if (enabled) {
      _filters[key] = '1';
    } else {
      _filters.remove(key);
    }
    loadInbox();
  }

  Future<bool> assignTicket(int ticketId, int? agentId) =>
      _runAction((generation) async {
        await _api.assignTicket(ticketId, agentId: agentId);
        await _reloadAfterAction(ticketId, generation);
      });

  Future<bool> updatePriority(
    int ticketId,
    String priority, {
    String? reason,
  }) => _runAction((generation) async {
    await _api.updatePriority(ticketId, priority: priority, reason: reason);
    await _reloadAfterAction(ticketId, generation);
  });

  Future<bool> updateStatus(int ticketId, String status, {String? note}) =>
      _runAction((generation) async {
        await _api.updateStatus(ticketId, status: status, note: note);
        await _reloadAfterAction(ticketId, generation);
      });

  Future<bool> reply(
    int ticketId, {
    required String message,
    String? attachmentPath,
  }) => _runAction((generation) async {
    await _api.reply(
      ticketId,
      message: message,
      attachmentPath: attachmentPath,
    );
    await _reloadAfterAction(ticketId, generation);
  });

  Future<String> downloadAttachment(String url) => _api.downloadAttachment(url);

  Future<bool> _runAction(Future<void> Function(int generation) action) async {
    if (_actionLoading) return false;
    final generation = _sessionGeneration;
    _actionLoading = true;
    _error = null;
    notifyListeners();
    try {
      await action(generation);
      return generation == _sessionGeneration;
    } catch (error) {
      if (generation == _sessionGeneration) _error = _message(error);
      return false;
    } finally {
      _actionLoading = false;
      notifyListeners();
    }
  }

  Future<void> _reloadAfterAction(int ticketId, int generation) async {
    final detail = await _api.getTicket(ticketId);
    if (generation != _sessionGeneration) return;
    final data = detail['data'];
    if (data is Map) {
      _selectedTicket = AdminSupportTicket.fromJson(
        Map<String, dynamic>.from(data),
      );
    }
    await loadInbox();
    if (generation != _sessionGeneration) return;
    await loadStats();
  }

  String _message(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  int _readInt(dynamic value, int fallback) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? fallback;
}
