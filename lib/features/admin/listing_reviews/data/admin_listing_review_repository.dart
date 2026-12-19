import '../domain/admin_listing_review.dart';
import 'admin_listing_review_api.dart';

class AdminListingReviewRepository {
  AdminListingReviewRepository({AdminListingReviewApi? api})
      : _api = api ?? AdminListingReviewApi();

  final AdminListingReviewApi _api;

  Future<Map<String, dynamic>> getReviews(Map<String, String> filters) =>
      _api.reviews(filters);

  Future<AdminListingReview> getReview(int id) async {
    final response = await _api.review(id);
    return AdminListingReview.fromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }

  Future<List<Map<String, dynamic>>> getHistory(int id) async {
    final response = await _api.history(id);
    return (response['data'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<List<AdminListingReviewReport>> getReports(
    Map<String, String> filters,
  ) async {
    final response = await _api.reports(filters);
    return (response['data'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((item) => AdminListingReviewReport.fromJson(
              Map<String, dynamic>.from(item),
            ))
        .toList();
  }

  Future<void> moderate(
    int id, {
    required String action,
    required String reasonCode,
    required String adminNote,
  }) async {
    await _api.moderate(
      id,
      action: action,
      reasonCode: reasonCode,
      adminNote: adminNote,
    );
  }

  Future<void> resolveReport(
    int id, {
    required String decision,
    required String reasonCode,
    required String adminNote,
  }) async {
    await _api.resolveReport(
      id,
      decision: decision,
      reasonCode: reasonCode,
      adminNote: adminNote,
    );
  }
}
