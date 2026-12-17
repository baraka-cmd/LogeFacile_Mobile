import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../models/visit_model.dart';

class VisitApi {
  VisitApi({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  String _basePath(bool ownerMode) =>
      ownerMode ? '/owner/visits' : '/me/visits';

  Future<List<VisitModel>> getVisits({
    required bool ownerMode,
    int? listingId,
  }) async {
    try {
      final response = await _dio.get(
        _basePath(ownerMode),
        queryParameters: listingId == null ? null : {'listing_id': listingId},
      );
      final data = response.data['data'];
      if (response.data['success'] != true || data is! List) {
        throw Exception('Le serveur n’a pas retourné la liste des visites.');
      }
      return data
          .whereType<Map>()
          .map((json) => VisitModel.fromJson(Map<String, dynamic>.from(json)))
          .toList(growable: false);
    } on DioException catch (error) {
      throw _messageFrom(error);
    }
  }

  Future<VisitModel> getVisit({
    required int id,
    required bool ownerMode,
  }) async {
    try {
      final response = await _dio.get('${_basePath(ownerMode)}/$id');
      return _visitFromResponse(response);
    } on DioException catch (error) {
      throw _messageFrom(error);
    }
  }

  Future<VisitModel> requestVisit({
    required int listingId,
    required DateTime requestedFor,
    String? message,
  }) async {
    try {
      final response = await _dio.post(
        '/me/visits',
        data: {
          'listing_id': listingId,
          'requested_for': requestedFor.toUtc().toIso8601String(),
          if (message != null && message.trim().isNotEmpty)
            'message': message.trim(),
        },
      );
      return _visitFromResponse(response);
    } on DioException catch (error) {
      throw _messageFrom(error);
    }
  }

  Future<VisitModel> acceptVisit(int id) => _post('/owner/visits/$id/accept');

  Future<VisitModel> rejectVisit(int id, {String? reason}) =>
      _post('/owner/visits/$id/reject', data: {'reason': reason});

  Future<VisitModel> confirmVisit({required int id, required bool ownerMode}) =>
      _post('${_basePath(ownerMode)}/$id/confirm');

  Future<VisitModel> proposeTime({
    required int id,
    required bool ownerMode,
    required DateTime proposedFor,
    String? reason,
  }) => _post(
    '${_basePath(ownerMode)}/$id/propose-time',
    data: {
      'proposed_for': proposedFor.toUtc().toIso8601String(),
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
    },
  );

  Future<VisitModel> cancelVisit({
    required int id,
    required bool ownerMode,
    String? reason,
  }) => _post('${_basePath(ownerMode)}/$id/cancel', data: {'reason': reason});

  Future<VisitModel> completeVisit(int id, {required bool noShow}) =>
      _post('/owner/visits/$id/${noShow ? 'no-show' : 'complete'}');

  Future<VisitModel> _post(String path, {Object? data}) async {
    try {
      final response = await _dio.post(path, data: data);
      return _visitFromResponse(response);
    } on DioException catch (error) {
      throw _messageFrom(error);
    }
  }

  VisitModel _visitFromResponse(Response<dynamic> response) {
    final data = response.data['data'];
    if (response.data['success'] != true || data is! Map) {
      throw Exception(
        response.data['message']?.toString() ??
            'Le serveur n’a pas retourné la visite.',
      );
    }
    return VisitModel.fromJson(Map<String, dynamic>.from(data));
  }

  Exception _messageFrom(DioException error) {
    final responseData = error.response?.data;
    if (responseData is Map) {
      final message = responseData['message']?.toString();
      if (message != null && message.trim().isNotEmpty) {
        return Exception(message);
      }
      final errors = responseData['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final firstError = errors.values.first;
        if (firstError is List && firstError.isNotEmpty) {
          return Exception(firstError.first.toString());
        }
      }
    }
    return Exception('Impossible de communiquer avec le serveur.');
  }
}
