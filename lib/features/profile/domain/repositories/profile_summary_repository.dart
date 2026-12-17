import '../entities/profile_summary.dart';

abstract class ProfileSummaryRepository {
  Future<ProfileSummary> getSummary();
}
