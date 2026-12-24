// Provider des bannières
// Gère l'état des bannières et les actions

import 'package:flutter/foundation.dart';
import '../../data/models/banner_model.dart';
import '../../data/sources/banner_api.dart';

enum BannerStatus { initial, loading, loaded, error }

class BannerProvider extends ChangeNotifier {
  final BannerApi _bannerApi;

  BannerProvider({BannerApi? bannerApi})
    : _bannerApi = bannerApi ?? BannerApi();

  BannerStatus _status = BannerStatus.initial;
  BannerStatus _adminStatus = BannerStatus.initial;
  String? _adminErrorMessage;
  int _adminRequestRevision = 0;
  List<BannerModel> _banners = [];
  List<BannerModel> _homeTopBanners = [];
  List<BannerModel> _homeMiddleBanners = [];
  List<BannerModel> _homeBottomBanners = [];
  List<BannerModel> _adminBanners = [];
  String? _errorMessage;
  String _loadedAudience = 'all';
  int _requestRevision = 0;

  // Getters
  BannerStatus get status => _status;
  List<BannerModel> get banners => _banners;
  List<BannerModel> get homeTopBanners => _homeTopBanners;
  List<BannerModel> get homeMiddleBanners => _homeMiddleBanners;
  List<BannerModel> get homeBottomBanners => _homeBottomBanners;
  List<BannerModel> get adminBanners => _adminBanners;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == BannerStatus.loading;
  bool get hasError => _status == BannerStatus.error;
  bool get isEmpty => _banners.isEmpty;
  bool get adminIsLoading => _adminStatus == BannerStatus.loading;
  bool get adminHasError => _adminStatus == BannerStatus.error;
  String? get adminErrorMessage => _adminErrorMessage;

  /// Charger toutes les bannières
  Future<void> loadBanners({
    String audience = 'all',
    String? position = 'home',
  }) async {
    final revision = ++_requestRevision;
    if (audience != _loadedAudience) {
      _loadedAudience = audience;
      _banners = [];
      _homeTopBanners = [];
      _homeMiddleBanners = [];
      _homeBottomBanners = [];
    }
    _setStatus(BannerStatus.loading);
    _clearError();

    try {
      try {
        final result = await _bannerApi.getBanners(position: position, audience: audience);
        if (revision != _requestRevision) return;
        _banners = result;
      } catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (revision != _requestRevision) return;
        final result = await _bannerApi.getBanners(position: position, audience: audience);
        if (revision != _requestRevision) return;
        _banners = result;
      }

      if (revision != _requestRevision) return;

      // Filtrer par position
      _homeTopBanners = _banners
          .where((b) => b.position == 'home_top')
          .toList();
      _homeMiddleBanners = _banners
          .where((b) => b.position == 'home_middle')
          .toList();
      _homeBottomBanners = _banners
          .where((b) => b.position == 'home_bottom')
          .toList();

      _setStatus(BannerStatus.loaded);
    } catch (e) {
      if (revision == _requestRevision) {
        _setError(e.toString());
        _setStatus(BannerStatus.error);
      }
    }

    if (revision == _requestRevision) notifyListeners();
  }

  /// Charger les bannières du haut
  Future<void> loadHomeTopBanners({String audience = 'all'}) async {
    final revision = ++_requestRevision;
    if (audience != _loadedAudience) {
      _loadedAudience = audience;
      _banners = [];
      _homeTopBanners = [];
      _homeMiddleBanners = [];
      _homeBottomBanners = [];
    }
    _setStatus(BannerStatus.loading);

    try {
      final result = await _bannerApi.getBannersByPosition(
        'home_top',
        audience: audience,
      );
      if (revision != _requestRevision) return;
      _homeTopBanners = result;
      _setStatus(BannerStatus.loaded);
    } catch (e) {
      if (revision == _requestRevision) {
        _setError(e.toString());
        _setStatus(BannerStatus.error);
      }
    }

    if (revision == _requestRevision) notifyListeners();
  }

  Future<void> loadAdminBanners() async {
    final revision = ++_adminRequestRevision;
    _adminStatus = BannerStatus.loading;
    _adminErrorMessage = null;
    notifyListeners();
    try {
      final result = await _bannerApi.getAdminBanners();
      if (revision != _adminRequestRevision) return;
      _adminBanners = result;
      _adminStatus = BannerStatus.loaded;
    } catch (e) {
      if (revision == _adminRequestRevision) {
        _adminErrorMessage = e.toString().replaceFirst('Exception: ', '');
        _adminStatus = BannerStatus.error;
      }
    }
    if (revision == _adminRequestRevision) notifyListeners();
  }

  /// Rafraîchir les bannières
  Future<void> refreshBanners() async {
    await loadBanners();
  }

  /// Effacer l'erreur
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // ============================================
  // CRUD BANNIÈRES
  // ============================================

  /// Crée une nouvelle bannière.
  Future<bool> createBanner(Map<String, dynamic> data) async {
    try {
      final response = await _bannerApi.createBanner(data);
      final created = response['data'];
      if (created is Map) {
        final banner = BannerModel.fromJson(Map<String, dynamic>.from(created));
        _adminBanners = [banner, ..._adminBanners];
        _adminStatus = BannerStatus.loaded;
        _adminErrorMessage = null;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _adminErrorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('Erreur createBanner: $e');
      notifyListeners();
      return false;
    }
  }

  /// Met à jour une bannière.
  Future<bool> updateBanner(int id, Map<String, dynamic> data) async {
    try {
      final response = await _bannerApi.updateBanner(id, data);
      final updated = response['data'];
      if (updated is Map) {
        final banner = BannerModel.fromJson(Map<String, dynamic>.from(updated));
        final index = _adminBanners.indexWhere((item) => item.id == id);
        if (index >= 0) _adminBanners[index] = banner;
        _adminErrorMessage = null;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _adminErrorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('Erreur updateBanner: $e');
      notifyListeners();
      return false;
    }
  }

  /// Supprime une bannière.
  Future<bool> deleteBanner(int id) async {
    try {
      await _bannerApi.deleteBanner(id);
      _adminBanners.removeWhere((b) => b.id == id);
      _adminErrorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _adminErrorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('Erreur deleteBanner: $e');
      notifyListeners();
      return false;
    }
  }

  // Méthodes privées
  void _setStatus(BannerStatus newStatus) {
    _status = newStatus;
  }

  void _clearError() {
    _errorMessage = null;
  }

  void _setError(String message) {
    _errorMessage = message.replaceFirst('Exception: ', '');
  }
}
