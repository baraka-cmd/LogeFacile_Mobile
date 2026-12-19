import '../../domain/entities/logefacile_admin.dart';
import '../../domain/repositories/logefacile_admin_repository.dart';
import '../sources/logefacile_admin_api.dart';

class LogeFacileAdminRepositoryImpl implements LogeFacileAdminRepository {
  final LogeFacileAdminApi _api;

  LogeFacileAdminRepositoryImpl({LogeFacileAdminApi? api})
    : _api = api ?? LogeFacileAdminApi();

  @override
  Future<LogeFacileAdminDashboard> getDashboard() async {
    final response = await _api.dashboard();
    final data = Map<String, dynamic>.from(response['data'] as Map);
    return LogeFacileAdminDashboard.fromJson(data);
  }

  @override
  Future<List<AdminUserSummary>> getUsers({
    String? search,
    String? status,
  }) async {
    final response = await _api.users(search: search, status: status);
    final data = response['data'] as List<dynamic>;
    return data
        .map(
          (item) =>
              AdminUserSummary.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  @override
  Future<List<AdminListingSummary>> getListings({
    Map<String, String> filters = const {},
  }) async {
    final response = await _api.listings(filters: filters);
    final data = response['data'] as List<dynamic>? ?? const [];
    return data
        .map((item) => AdminListingSummary.fromJson(
              Map<String, dynamic>.from(item as Map),
            ))
        .toList();
  }

  @override
  Future<AdminListingSummary> getListingDetail(int listingId) async {
    final response = await _api.listingDetail(listingId);
    return AdminListingSummary.fromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }

  @override
  Future<List<AdminListingModerationEventSummary>> getListingHistory(
    int listingId,
  ) async {
    final response = await _api.listingHistory(listingId);
    final data = response['data'] as List<dynamic>? ?? const [];
    return data
        .map((item) => AdminListingModerationEventSummary.fromJson(
              Map<String, dynamic>.from(item as Map),
            ))
        .toList();
  }

  @override
  Future<List<AdminListingReportSummary>> getListingReports(int listingId) async {
    final response = await _api.listingReports(listingId);
    final data = response['data'] as List<dynamic>? ?? const [];
    return data
        .map((item) => AdminListingReportSummary.fromJson(
              Map<String, dynamic>.from(item as Map),
            ))
        .toList();
  }

  @override
  Future<List<AdminListingReportSummary>> getListingReportInbox({
    Map<String, String> filters = const {},
  }) async {
    final response = await _api.listingReportInbox(filters: filters);
    final data = response['data'] as List<dynamic>? ?? const [];
    return data
        .map((item) => AdminListingReportSummary.fromJson(
              Map<String, dynamic>.from(item as Map),
            ))
        .toList();
  }

  @override
  Future<AdminListingReportSummary> assignListingReport(int reportId) async {
    final response = await _api.assignListingReport(reportId);
    return AdminListingReportSummary.fromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }

  @override
  Future<AdminListingReportSummary> resolveListingReport(
    int reportId, {
    required String resolutionCode,
    required String resolution,
  }) async {
    final response = await _api.resolveListingReport(
      reportId,
      resolutionCode: resolutionCode,
      resolution: resolution,
    );
    return AdminListingReportSummary.fromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }

  @override
  Future<AdminListingReportSummary> dismissListingReport(
    int reportId, {
    required String resolution,
  }) async {
    final response = await _api.dismissListingReport(
      reportId,
      resolution: resolution,
    );
    return AdminListingReportSummary.fromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }

  @override
  Future<void> activateUser(int userId) => _api.activateUser(userId);

  @override
  Future<void> deactivateUser(int userId) => _api.deactivateUser(userId);

  @override
  Future<void> moderateListing(
    int listingId, {
    required String action,
    required String reasonCode,
    required String reason,
    String? removalScope,
    List<int> reportIds = const [],
  }) async {
    await _api.moderateListing(
      listingId,
      action: action,
      reasonCode: reasonCode,
      reason: reason,
      removalScope: removalScope,
      reportIds: reportIds,
    );
  }
}
