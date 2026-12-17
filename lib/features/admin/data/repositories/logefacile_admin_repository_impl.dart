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
    String? search,
    String? moderationStatus,
  }) async {
    final response = await _api.listings(
      search: search,
      moderationStatus: moderationStatus,
    );
    final data = response['data'] as List<dynamic>;
    return data
        .map(
          (item) => AdminListingSummary.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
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
  Future<void> activateUser(int userId) => _api.activateUser(userId);

  @override
  Future<void> deactivateUser(int userId) => _api.deactivateUser(userId);

  @override
  Future<void> moderateListing(
    int listingId,
    String moderationStatus,
    String? reason,
  ) => _api.moderateListing(listingId, moderationStatus, reason);
}
