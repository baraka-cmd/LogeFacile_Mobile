import '../../domain/entities/app_about.dart';
import '../sources/app_about_api.dart';

class AppAboutRepositoryImpl {
  AppAboutRepositoryImpl({AppAboutApi? api}) : _api = api ?? AppAboutApi();

  final AppAboutApi _api;

  Future<AppAbout> getAbout() => _api.fetch();
}
