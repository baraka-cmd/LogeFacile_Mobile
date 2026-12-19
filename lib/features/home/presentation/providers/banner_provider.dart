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
  List<BannerModel> _banners = [];
  List<BannerModel> _homeTopBanners = [];
  List<BannerModel> _homeMiddleBanners = [];
  List<BannerModel> _homeBottomBanners = [];
  List<BannerModel> _adminBanners = [];
  String? _errorMessage;
  int _requestRevision = 0;
  int _adminCurrentPage = 1;
  int _adminLastPage = 1;
  int _adminTotal = 0;
  bool _isLoadingMoreAdminBanners = false;
  String? _adminPositionFilter;
  String? _adminAudienceFilter;
  String? _adminStatusFilter;

  // Getters
  BannerStatus get status => _status;
  List<BannerModel> get banners => _banners;
  List<BannerModel> get homeTopBanners => _homeTopBanners;
  List<BannerModel> get homeMiddleBanners => _homeMiddleBanners;
  List<BannerModel> get homeBottomBanners => _homeBottomBanners;
  List<BannerModel> get adminBanners => _adminBanners;
  int get adminTotal => _adminTotal;
  bool get hasMoreAdminBanners => _adminCurrentPage < _adminLastPage;
  bool get isLoadingMoreAdminBanners => _isLoadingMoreAdminBanners;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == BannerStatus.loading;
  bool get hasError => _status == BannerStatus.error;
  bool get isEmpty => _banners.isEmpty;

  /// Charger toutes les bannières
  Future<void> loadBanners({
    String audience = 'all',
    String? position = 'home',
  }) async {
    final revision = ++_requestRevision;
    _clearPublicBanners();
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
    _clearPublicBanners();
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

  Future<void> loadAdminBanners({
    String? position,
    String? audience,
    String? status,
  }) async {
    final revision = ++_requestRevision;
    _adminPositionFilter = position;
    _adminAudienceFilter = audience;
    _adminStatusFilter = status;
    _setStatus(BannerStatus.loading);
    _clearError();
    try {
      final page = await _bannerApi.getAdminBannersPage(
        page: 1,
        perPage: 15,
        position: position,
        audience: audience,
        status: status,
      );
      if (revision != _requestRevision) return;
      _adminBanners = page['items'] as List<BannerModel>;
      _adminCurrentPage = page['current_page'] as int;
      _adminLastPage = page['last_page'] as int;
      _adminTotal = page['total'] as int;
      _banners = _adminBanners;
      _setStatus(BannerStatus.loaded);
    } catch (e) {
      if (revision == _requestRevision) {
        _setError(e.toString());
        _setStatus(BannerStatus.error);
      }
    }
    if (revision == _requestRevision) notifyListeners();
  }

  Future<void> loadMoreAdminBanners() async {
    if (_isLoadingMoreAdminBanners || !hasMoreAdminBanners) return;
    final revision = _requestRevision;
    _isLoadingMoreAdminBanners = true;
    notifyListeners();
    try {
      final page = await _bannerApi.getAdminBannersPage(
        page: _adminCurrentPage + 1,
        perPage: 15,
        position: _adminPositionFilter,
        audience: _adminAudienceFilter,
        status: _adminStatusFilter,
      );
      if (revision != _requestRevision) return;
      _adminBanners = [
        ..._adminBanners,
        ...(page['items'] as List<BannerModel>),
      ];
      _adminCurrentPage = page['current_page'] as int;
      _adminLastPage = page['last_page'] as int;
      _adminTotal = page['total'] as int;
      _banners = _adminBanners;
    } catch (e) {
      if (revision == _requestRevision) _setError(e.toString());
    } finally {
      _isLoadingMoreAdminBanners = false;
      if (revision == _requestRevision) notifyListeners();
    }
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
        await loadAdminBanners(
          position: _adminPositionFilter,
          audience: _adminAudienceFilter,
          status: _adminStatusFilter,
        );
      }
      return true;
    } catch (e) {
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
        await loadAdminBanners(
          position: _adminPositionFilter,
          audience: _adminAudienceFilter,
          status: _adminStatusFilter,
        );
      }
      return true;
    } catch (e) {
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
      _banners = _adminBanners;
      _adminTotal = (_adminTotal - 1).clamp(0, 1 << 31);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Erreur deleteBanner: $e');
      notifyListeners();
      return false;
    }
  }

  // Méthodes privées
  void _clearPublicBanners() {
    _banners = [];
    _homeTopBanners = [];
    _homeMiddleBanners = [];
    _homeBottomBanners = [];
  }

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
