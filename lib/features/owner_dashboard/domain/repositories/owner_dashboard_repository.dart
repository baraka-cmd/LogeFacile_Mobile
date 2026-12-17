import '../entities/owner_dashboard.dart';

abstract class OwnerDashboardRepository {
  Future<OwnerDashboard> getDashboard();
  Future<void> dismissOnboarding();
  Future<void> reopenOnboarding();
}
