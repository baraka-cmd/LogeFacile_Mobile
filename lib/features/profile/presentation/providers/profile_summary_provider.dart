import 'package:flutter/foundation.dart';

import '../../domain/entities/profile_summary.dart';
import '../../domain/repositories/profile_summary_repository.dart';
import '../../data/repositories/profile_summary_repository_impl.dart';

enum ProfileSummaryStatus { initial, loading, loaded, error }

class ProfileSummaryProvider extends ChangeNotifier {
  ProfileSummaryProvider({ProfileSummaryRepository? repository})
      : _repository = repository ?? ProfileSummaryRepositoryImpl();

  final ProfileSummaryRepository _repository;

  ProfileSummary? _summary;
  ProfileSummaryStatus _status = ProfileSummaryStatus.initial;
  String? _errorMessage;
  int _requestVersion = 0;

  ProfileSummary? get summary => _summary;
  ProfileSummaryStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == ProfileSummaryStatus.loading;
  bool get hasError => _status == ProfileSummaryStatus.error;

  int? _userId;

  void onAuthenticationChanged({required bool authenticated, int? userId}) {
    final nextUserId = authenticated ? userId : null;
    if (_userId == nextUserId) return;
    _userId = nextUserId;
    clear(notify: false);
  }

  Future<void> load({bool force = false}) async {
    if (_status == ProfileSummaryStatus.loading && !force) return;
    if (!force && _status == ProfileSummaryStatus.loaded) return;

    final requestVersion = ++_requestVersion;
    _status = ProfileSummaryStatus.loading;
    if (force) _summary = null;
    _errorMessage = null;
    notifyListeners();

    try {
      final summary = await _repository.getSummary();
      if (requestVersion != _requestVersion) return;
      _summary = summary;
      _status = ProfileSummaryStatus.loaded;
    } catch (error) {
      if (requestVersion != _requestVersion) return;
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
      _status = ProfileSummaryStatus.error;
    }
    notifyListeners();
  }

  void clear({bool notify = true}) {
    _requestVersion++;
    _summary = null;
    _errorMessage = null;
    _status = ProfileSummaryStatus.initial;
    if (notify) notifyListeners();
  }
}
