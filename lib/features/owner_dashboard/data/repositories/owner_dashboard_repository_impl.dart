import '../../domain/entities/owner_dashboard.dart';
import '../models/owner_dashboard_model.dart';
import '../../domain/repositories/owner_dashboard_repository.dart';
import '../sources/owner_dashboard_api.dart';

class OwnerDashboardRepositoryImpl implements OwnerDashboardRepository {
  final OwnerDashboardApi _api;

  OwnerDashboardRepositoryImpl({OwnerDashboardApi? api})
    : _api = api ?? OwnerDashboardApi();

  @override
  Future<OwnerDashboard> getDashboard() async {
    try {
      return OwnerDashboardModel.fromJson(await _api.getDashboard());
    } on OwnerDashboardApiException catch (error) {
      throw OwnerDashboardFailure(error.message, statusCode: error.statusCode);
    }
  }

  @override
  Future<void> dismissOnboarding() async {
    try {
      await _api.dismissOnboarding();
    } on OwnerDashboardApiException catch (error) {
      throw OwnerDashboardFailure(error.message, statusCode: error.statusCode);
    }
  }

  @override
  Future<void> reopenOnboarding() async {
    try {
      await _api.reopenOnboarding();
    } on OwnerDashboardApiException catch (error) {
      throw OwnerDashboardFailure(error.message, statusCode: error.statusCode);
    }
  }
}
