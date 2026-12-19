import 'package:flutter/foundation.dart';

import '../../data/models/admin_listing_review_model.dart';
import '../../data/sources/admin_listing_review_api.dart';

class AdminListingReviewProvider extends ChangeNotifier {
  AdminListingReviewProvider({AdminListingReviewApi? api}) : _api = api ?? AdminListingReviewApi();
  final AdminListingReviewApi _api;

  List<AdminListingReviewModel> reviews = [];
  List<AdminListingReviewReportModel> reports = [];
  List<AdminListingReviewHistoryModel> history = [];
  AdminListingReviewModel? selectedReview;
  Map<String, dynamic> statistics = {};
  Map<String, dynamic> reportStatistics = {};
  bool loading = false;
  bool actionLoading = false;
  String? error;
  int page = 1;
  int lastPage = 1;
  int reportPage = 1;
  int reportLastPage = 1;
  Map<String, String> _lastReviewFilters = const {'page': '1', 'per_page': '20'};
  Map<String, String> _lastReportFilters = const {'page': '1', 'per_page': '20'};

  Future<void> loadReviews({
    String search = '', String publicationStatus = '', String reportStatus = '',
    String ratingBucket = '', String period = '', String reported = '',
    int? rating, int? listingId, int? ownerId, String dateFrom = '', String dateTo = '', int targetPage = 1, bool preserveCurrentFilters = false,
  }) async {
    loading = true; error = null; notifyListeners();
    try {
      final filters = preserveCurrentFilters
          ? {..._lastReviewFilters, 'page': '$targetPage'}
          : {
              'page': '$targetPage', 'per_page': '20',
              if (search.trim().isNotEmpty) 'search': search.trim(),
              if (publicationStatus.isNotEmpty) 'publication_status': publicationStatus,
              if (reportStatus.isNotEmpty) 'report_status': reportStatus,
              if (ratingBucket.isNotEmpty) 'rating_bucket': ratingBucket,
              if (period.isNotEmpty) 'period': period,
              if (reported.isNotEmpty) 'reported': reported,
              if (rating != null) 'rating': '$rating',
              if (listingId != null) 'listing_id': '$listingId',
              if (ownerId != null) 'owner_id': '$ownerId',
              if (dateFrom.isNotEmpty) 'date_from': dateFrom,
              if (dateTo.isNotEmpty) 'date_to': dateTo,
            };
      _lastReviewFilters = Map<String, String>.unmodifiable(filters);
      final response = await _api.listReviews(filters);
      final data = response['data'] is List ? response['data'] as List : const [];
      reviews = data.whereType<Map>().map((item) =>
        AdminListingReviewModel.fromJson(Map<String, dynamic>.from(item))).toList();
      statistics = response['statistics'] is Map
          ? Map<String, dynamic>.from(response['statistics'] as Map) : {};
      final pagination = response['pagination'] is Map
          ? Map<String, dynamic>.from(response['pagination'] as Map) : {};
      page = _int(pagination['current_page'], targetPage);
      lastPage = _int(pagination['last_page'], 1);
    } catch (exception) {
      error = exception.toString();
    } finally {
      loading = false; notifyListeners();
    }
  }

  Future<void> loadReports({
    String search = '', String status = '', String reason = '',
    int? listingId, int? ownerId, String dateFrom = '', String dateTo = '', int targetPage = 1,
    bool preserveCurrentFilters = false,
  }) async {
    loading = true; error = null; notifyListeners();
    try {
      final filters = preserveCurrentFilters
          ? {..._lastReportFilters, 'page': '$targetPage'}
          : {
              'page': '$targetPage', 'per_page': '20',
              if (search.trim().isNotEmpty) 'search': search.trim(),
              if (status.isNotEmpty) 'status': status,
              if (reason.isNotEmpty) 'reason': reason,
              if (listingId != null) 'listing_id': '$listingId',
              if (ownerId != null) 'owner_id': '$ownerId',
              if (dateFrom.isNotEmpty) 'date_from': dateFrom,
              if (dateTo.isNotEmpty) 'date_to': dateTo,
            };
      _lastReportFilters = Map<String, String>.unmodifiable(filters);
      final response = await _api.listReports(filters);
      final data = response['data'] is List ? response['data'] as List : const [];
      reports = data.whereType<Map>().map((item) =>
        AdminListingReviewReportModel.fromJson(Map<String, dynamic>.from(item))).toList();
      reportStatistics = response['statistics'] is Map
          ? Map<String, dynamic>.from(response['statistics'] as Map) : {};
      final pagination = response['pagination'] is Map
          ? Map<String, dynamic>.from(response['pagination'] as Map) : {};
      reportPage = _int(pagination['current_page'], targetPage);
      reportLastPage = _int(pagination['last_page'], 1);
    } catch (exception) {
      error = exception.toString();
    } finally {
      loading = false; notifyListeners();
    }
  }

  Future<bool> loadDetail(int reviewId) async {
    loading = true; error = null; notifyListeners();
    try {
      final response = await _api.detail(reviewId);
      selectedReview = AdminListingReviewModel.fromJson(Map<String, dynamic>.from(response['data'] as Map));
      history = (await _api.history(reviewId)).map(AdminListingReviewHistoryModel.fromJson).toList();
      return true;
    } catch (exception) {
      error = exception.toString(); selectedReview = null; history = [];
      return false;
    } finally {
      loading = false; notifyListeners();
    }
  }

  Future<bool> moderate(int reviewId, {
    required String action, required String reasonCode, required String adminNote,
  }) async {
    actionLoading = true; error = null; notifyListeners();
    try {
      await _api.moderate(reviewId, action: action, reasonCode: reasonCode, adminNote: adminNote);
      await loadDetail(reviewId);
      await loadReviews(targetPage: page, preserveCurrentFilters: true);
      await loadReports(targetPage: reportPage, preserveCurrentFilters: true);
      return true;
    } catch (exception) {
      error = exception.toString(); return false;
    } finally {
      actionLoading = false; notifyListeners();
    }
  }

  Future<bool> resolveReport(int reportId, {
    required String decision, required String reasonCode, required String adminNote,
  }) async {
    actionLoading = true; error = null; notifyListeners();
    try {
      int? affectedReviewId;
      for (final report in reports) {
        if (report.id == reportId) {
          affectedReviewId = report.reviewId;
          break;
        }
      }
      await _api.resolveReport(reportId, decision: decision, reasonCode: reasonCode, adminNote: adminNote);
      await loadReports(targetPage: reportPage, preserveCurrentFilters: true);
      await loadReviews(targetPage: page, preserveCurrentFilters: true);
      if (affectedReviewId != null && selectedReview?.id == affectedReviewId) {
        await loadDetail(affectedReviewId);
      }
      return true;
    } catch (exception) {
      error = exception.toString(); return false;
    } finally {
      actionLoading = false; notifyListeners();
    }
  }

  int _int(dynamic value, [int fallback = 0]) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? fallback;
}
