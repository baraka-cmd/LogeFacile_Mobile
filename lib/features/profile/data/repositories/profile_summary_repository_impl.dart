import '../../domain/entities/profile_summary.dart';
import '../../domain/repositories/profile_summary_repository.dart';
import '../sources/profile_summary_api.dart';

class ProfileSummaryRepositoryImpl implements ProfileSummaryRepository {
  ProfileSummaryRepositoryImpl({ProfileSummaryApi? api})
      : _api = api ?? ProfileSummaryApi();

  final ProfileSummaryApi _api;

  @override
  Future<ProfileSummary> getSummary() => _api.getSummary();
}
