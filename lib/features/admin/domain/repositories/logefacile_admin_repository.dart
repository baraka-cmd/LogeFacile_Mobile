import '../entities/logefacile_admin.dart';

abstract class LogeFacileAdminRepository {
  Future<LogeFacileAdminDashboard> getDashboard();
  Future<List<AdminUserSummary>> getUsers({String? search, String? status});
  Future<List<AdminListingSummary>> getListings({
    Map<String, String> filters = const {},
  });
  Future<AdminListingSummary> getListingDetail(int listingId);
  Future<List<AdminListingModerationEventSummary>> getListingHistory(
    int listingId,
  );
  Future<List<AdminListingReportSummary>> getListingReports(int listingId);
  Future<List<AdminListingReportSummary>> getListingReportInbox({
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
    int listingId, {
    required String action,
    required String reasonCode,
    required String reason,
    String? removalScope,
    List<int> reportIds = const [],
  });
}
