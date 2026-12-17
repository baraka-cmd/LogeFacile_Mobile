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

  ProfileSummary? get summary => _summary;
  ProfileSummaryStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == ProfileSummaryStatus.loading;
  bool get hasError => _status == ProfileSummaryStatus.error;

  Future<void> load({bool force = false}) async {
    if (_status == ProfileSummaryStatus.loading) return;
    if (!force && _status == ProfileSummaryStatus.loaded) return;

    _status = ProfileSummaryStatus.loading;
    if (force) _summary = null;
    _errorMessage = null;
    notifyListeners();

    try {
      _summary = await _repository.getSummary();
      _status = ProfileSummaryStatus.loaded;
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
      _status = ProfileSummaryStatus.error;
    }
    notifyListeners();
  }

  void clear() {
    _summary = null;
    _errorMessage = null;
    _status = ProfileSummaryStatus.initial;
    notifyListeners();
  }
}
