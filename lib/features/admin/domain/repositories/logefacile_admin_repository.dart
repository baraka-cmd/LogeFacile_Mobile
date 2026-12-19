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
  Future<List<AdminListingSummary>> getListings({
    String? search,
    String? moderationStatus,
  });
  Future<AdminListingSummary> getListingDetail(int listingId);
  Future<void> activateUser(int userId);
  Future<void> deactivateUser(int userId);
  Future<void> moderateListing(
    int listingId,
    String moderationStatus,
    String? reason,
  );
}
