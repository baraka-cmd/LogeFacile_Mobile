import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';

class AdminMarketplaceApi {
  AdminMarketplaceApi({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  Future<List<Map<String, dynamic>>> getSellers({
    String? search,
    String? accountStatus,
    String? kycStatus,
    String? storeStatus,
    int page = 1,
  }) async {
    final response = await _dio.get(
      '/admin/sellers',
      queryParameters: {
        'page': page,
        'per_page': 20,
        if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
        if (accountStatus != null) 'account_status': accountStatus,
        if (kycStatus != null) 'kyc_status': kycStatus,
        if (storeStatus != null) 'store_status': storeStatus,
      },
    );
    return _listData(response.data);
  }

  Future<Map<String, dynamic>> getSeller(int id) async =>
      _mapData((await _dio.get('/admin/sellers/$id')).data);

  Future<Map<String, dynamic>> getSellerStats() async =>
      _mapData((await _dio.get('/admin/sellers/stats')).data);

  Future<List<Map<String, dynamic>>> getSellerHistory(int id) async =>
      _listData((await _dio.get('/admin/sellers/$id/history')).data);

  Future<void> updateSeller(int id, Map<String, dynamic> data) async {
    await _dio.put('/admin/sellers/$id', data: data);
  }

  Future<void> activateStore(int id) async {
    await _dio.post('/admin/sellers/$id/activate');
  }

  Future<void> deactivateStore(int id) async {
    await _dio.post('/admin/sellers/$id/deactivate');
  }

  Future<void> suspendStore(int id, String reason) async {
    await _dio.post('/admin/sellers/$id/suspend', data: {'reason': reason});
  }

  Future<void> unsuspendStore(int id) async {
    await _dio.post('/admin/sellers/$id/unsuspend');
  }

  Future<void> setStoreFeatured(int id, bool featured) async {
    await _dio.patch(
      '/admin/sellers/$id/feature',
      data: {'is_featured': featured},
    );
  }

  Future<List<Map<String, dynamic>>> getKycSubmissions({
    String? search,
    String? status,
    int page = 1,
  }) async {
    final response = await _dio.get(
      '/admin/kyc',
      queryParameters: {
        'page': page,
        'per_page': 20,
        if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
        if (status != null) 'status': status,
      },
    );
    return _listData(response.data);
  }

  Future<Map<String, dynamic>> getKycStats() async =>
      _mapData((await _dio.get('/admin/kyc/stats')).data);

  Future<Map<String, dynamic>> getKycSubmission(int id) async =>
      _mapData((await _dio.get('/admin/kyc/$id')).data);

  Future<List<Map<String, dynamic>>> getKycHistory(int id) async =>
      _listData((await _dio.get('/admin/kyc/$id/history')).data);

  Future<Uint8List> getKycDocument(int submissionId, int documentId) async {
    final response = await _dio.get<List<int>>(
      '/admin/kyc/$submissionId/documents/$documentId',
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) {
      throw const FormatException('Le document reçu est vide.');
    }
    return Uint8List.fromList(bytes);
  }

  Future<String> getIdentityNumber(int submissionId) async {
    final response = _mapData(
      (await _dio.get('/admin/kyc/$submissionId/identity-number')).data,
    );
    final number = response['document_number'];
    if (number is! String || number.isEmpty) {
      throw const FormatException('Le numéro d’identité est indisponible.');
    }
    return number;
  }

  Future<void> claimKyc(int id) async {
    await _dio.post('/admin/kyc/$id/claim');
  }

  Future<void> requestKycCorrection(int id, String reason) async {
    await _dio.post(
      '/admin/kyc/$id/request-correction',
      data: {'reason': reason},
    );
  }

  Future<void> approveKyc(int id) async {
    await _dio.post('/admin/kyc/$id/approve');
  }

  Future<void> rejectKyc(int id, String reason) async {
    await _dio.post('/admin/kyc/$id/reject', data: {'reason': reason});
  }

  Future<List<Map<String, dynamic>>> getManageablePermissions() async =>
      _listData((await _dio.get('/admin/access/permissions')).data);

  Future<Map<String, dynamic>> getStaffRole() async =>
      _mapData((await _dio.get('/admin/access/staff-role')).data);

  Future<void> updateStaffPermissions(
    List<String> permissionNames, {
    required int expectedVersion,
  }) async {
    await _dio.put(
      '/admin/access/staff-role/permissions',
      data: {
        'permission_names': permissionNames,
        'expected_version': expectedVersion,
      },
    );
  }

  Future<List<Map<String, dynamic>>> getAccessRoles() async =>
      _listData((await _dio.get('/admin/access/roles')).data);

  Future<void> createAccessRole(Map<String, dynamic> data) async {
    await _dio.post('/admin/access/roles', data: data);
  }

  Future<void> updateAccessRole(int id, Map<String, dynamic> data) async {
    await _dio.put('/admin/access/roles/$id', data: data);
  }

  Future<void> deleteAccessRole(int id) async {
    await _dio.delete('/admin/access/roles/$id');
  }

  Future<Map<String, dynamic>> getAdminStaff({
    String? search,
    int page = 1,
  }) async {
    return _mapData(
      (await _dio.get(
        '/admin/access/staff',
        queryParameters: {
          'page': page,
          'per_page': 50,
          if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
        },
      )).data,
    );
  }

  Future<void> updateAdminStaffRoles(int userId, List<String> roleNames) async {
    await _dio.put(
      '/admin/access/staff/$userId/roles',
      data: {'role_names': roleNames},
    );
  }

  List<Map<String, dynamic>> _listData(dynamic response) {
    if (response is! Map<String, dynamic> || response['data'] is! List) {
      throw const FormatException('Format de réponse API invalide.');
    }
    return (response['data'] as List)
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Map<String, dynamic> _mapData(dynamic response) {
    if (response is! Map<String, dynamic> ||
        response['data'] is! Map<String, dynamic>) {
      throw const FormatException('Format de réponse API invalide.');
    }
    return Map<String, dynamic>.from(response['data'] as Map);
  }
}
