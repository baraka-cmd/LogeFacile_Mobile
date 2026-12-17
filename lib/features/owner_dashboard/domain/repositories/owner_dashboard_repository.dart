import '../entities/owner_dashboard.dart';

abstract class OwnerDashboardRepository {
  Future<OwnerDashboard> getDashboard();
  Future<void> dismissOnboarding();
  Future<void> reopenOnboarding();
}

class OwnerDashboardFailure implements Exception {
  final String message;
  final int? statusCode;

  const OwnerDashboardFailure(this.message, {this.statusCode});

  @override
  String toString() => message;
}
