import '../entities/logefacile_admin.dart';

abstract class LogeFacileAdminRepository {
  Future<LogeFacileAdminDashboard> getDashboard({
    String period = '30d',
    String? from,
    String? to,
    String? timezone,
    int activityPage = 1,
    int activityPerPage = 10,
  });
  Future<List<AdminUserSummary>> getUsers({String? search, String? status});
  Future<AdminListingPage> getListings({
    Map<String, String> filters = const {},
    String? search,
    String? moderationStatus,
  });
  Future<AdminListingSummary> getListingDetail(int listingId);
  Future<List<AdminListingModerationEventSummary>> getListingHistory(
    int listingId,
  );
  Future<List<AdminListingReportSummary>> getListingReports(int listingId);
  Future<AdminListingReportsPage> getListingReportInbox({
    Map<String, String> filters = const {},
  });
  Future<AdminListingReportSummary> assignListingReport(int reportId);
  Future<AdminListingReportSummary> resolveListingReport(
    int reportId, {
    required String resolutionCode,
    required String resolution,
  });
  Future<AdminListingReportSummary> dismissListingReport(
    int reportId, {
    required String resolution,
  });
  Future<void> activateUser(int userId);
  Future<void> deactivateUser(int userId);
  Future<void> moderateListing(
    int listingId,
    String action, {
    required String reason,
    String reasonCode = 'policy_violation',
    String removalScope = 'temporary',
    List<int> reportIds = const [],
  });
}
