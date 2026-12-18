import '../../../../features/auth/data/sources/auth_api.dart';
import '../models/profile_summary_model.dart';

class ProfileSummaryApi {
  ProfileSummaryApi({AuthApi? authApi}) : _authApi = authApi ?? AuthApi();

  final AuthApi _authApi;

  Future<ProfileSummaryModel> getSummary() async {
    final response = await _authApi.getProfileSummary();
    final data = response['data'];
    if (data is! Map) {
      throw const FormatException('Résumé du profil absent ou invalide.');
    }
    return ProfileSummaryModel.fromJson(Map<String, dynamic>.from(data));
  }
}
