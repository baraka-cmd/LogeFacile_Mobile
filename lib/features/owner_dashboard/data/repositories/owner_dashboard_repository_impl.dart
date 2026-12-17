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
    return OwnerDashboardModel.fromJson(await _api.getDashboard());
  }

  @override
  Future<void> dismissOnboarding() async {
    await _api.dismissOnboarding();
  }

  @override
  Future<void> reopenOnboarding() async {
    await _api.reopenOnboarding();
  }
}
