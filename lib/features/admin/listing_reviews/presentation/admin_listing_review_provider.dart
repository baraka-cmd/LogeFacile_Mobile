import 'package:flutter/foundation.dart';

import '../data/admin_listing_review_repository.dart';
import '../domain/admin_listing_review.dart';

class AdminListingReviewProvider extends ChangeNotifier {
  AdminListingReviewProvider({AdminListingReviewRepository? repository})
      : _repository = repository ?? AdminListingReviewRepository();

  final AdminListingReviewRepository _repository;

  List<AdminListingReview> _reviews = [];
  List<AdminListingReviewReport> _reports = [];
  Map<String, dynamic> _statistics = {};
  AdminListingReview? _selectedReview;
  List<Map<String, dynamic>> _history = [];
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  bool _loading = false;
  bool _actionLoading = false;
  String? _error;

  List<AdminListingReview> get reviews => List.unmodifiable(_reviews);
  List<AdminListingReviewReport> get reports => List.unmodifiable(_reports);
  Map<String, dynamic> get statistics => Map.unmodifiable(_statistics);
  AdminListingReview? get selectedReview => _selectedReview;
  List<Map<String, dynamic>> get history => List.unmodifiable(_history);
  int get page => _page;
  int get lastPage => _lastPage;
  int get total => _total;
  bool get loading => _loading;
  bool get actionLoading => _actionLoading;
  String? get error => _error;

  Future<void> loadReviews({
    String search = '',
    String publicationStatus = '',
    String reported = '',
    String ratingBucket = '',
    String reportStatus = '',
    int? listingId,
    int? ownerId,
    String period = '',
    String dateFrom = '',
    String dateTo = '',
    int page = 1,
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();
    final filters = <String, String>{
      'page': '$page',
      'per_page': '20',
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (publicationStatus.isNotEmpty) 'publication_status': publicationStatus,
      if (reported.isNotEmpty) 'reported': reported,
      if (ratingBucket.isNotEmpty) 'rating_bucket': ratingBucket,
      if (reportStatus.isNotEmpty) 'report_status': reportStatus,
      if (listingId != null) 'listing_id': '$listingId',
      if (ownerId != null) 'owner_id': '$ownerId',
      if (period.isNotEmpty) 'period': period,
      if (dateFrom.isNotEmpty) 'date_from': dateFrom,
      if (dateTo.isNotEmpty) 'date_to': dateTo,
    };
    try {
      final response = await _repository.getReviews(filters);
      _reviews = (response['data'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((item) => AdminListingReview.fromJson(
                Map<String, dynamic>.from(item),
              ))
          .toList();
      _statistics = response['statistics'] is Map
          ? Map<String, dynamic>.from(response['statistics'] as Map)
          : {};
      final pagination = response['pagination'] is Map
          ? Map<String, dynamic>.from(response['pagination'] as Map)
          : <String, dynamic>{};
      _page = (pagination['current_page'] as num? ?? page).toInt();
      _lastPage = (pagination['last_page'] as num? ?? 1).toInt();
      _total = (pagination['total'] as num? ?? 0).toInt();
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadReports({String status = '', int page = 1}) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _reports = await _repository.getReports({
        'page': '$page',
        'per_page': '20',
        if (status.isNotEmpty) 'status': status,
      });
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadDetail(int reviewId) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final values = await Future.wait([
        _repository.getReview(reviewId),
        _repository.getHistory(reviewId),
      ]);
      _selectedReview = values[0] as AdminListingReview;
      _history = values[1] as List<Map<String, dynamic>>;
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> moderate({
    required int reviewId,
    required String action,
    required String reasonCode,
    required String adminNote,
  }) async {
    _actionLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.moderate(
        reviewId,
        action: action,
        reasonCode: reasonCode,
        adminNote: adminNote,
      );
      await loadDetail(reviewId);
      return true;
    } catch (error) {
      _error = error.toString();
      return false;
    } finally {
      _actionLoading = false;
      notifyListeners();
    }
  }

  Future<bool> resolveReport({
    required int reportId,
    required String decision,
    required String reasonCode,
    required String adminNote,
    String status = '',
  }) async {
    _actionLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.resolveReport(
        reportId,
        decision: decision,
        reasonCode: reasonCode,
        adminNote: adminNote,
      );
      await loadReports(status: status);
      return true;
    } catch (error) {
      _error = error.toString();
      return false;
    } finally {
      _actionLoading = false;
      notifyListeners();
    }
  }
}
