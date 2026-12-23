import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../../core/network/api_client.dart';

class AdminBackupApi {
  AdminBackupApi({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  Future<Map<String, dynamic>> getStats() async => _data(await _dio.get('/admin/backups/stats'));

  Future<Map<String, dynamic>> getBackups({
    int page = 1,
    int perPage = 50,
    String? status,
    String? type,
    String? scope,
  }) async {
    final queryParameters = <String, Object?>{'page': page, 'per_page': perPage};
    if (status != null) queryParameters['status'] = status;
    if (type != null) queryParameters['type'] = type;
    if (scope != null) queryParameters['scope'] = scope;
    final response = await _dio.get<Map<String, dynamic>>(
      '/admin/backups',
      queryParameters: queryParameters,
    );
    return _responseMap(response.data);
  }

  Future<Map<String, dynamic>> createBackup({
    required String name,
    required String scope,
    required String idempotencyKey,
  }) async => _data(await _dio.post(
    '/admin/backups',
    data: {'name': name, 'scope': scope, 'idempotency_key': idempotencyKey},
  ));

  Future<void> verify(String uuid) async {
    await _dio.post('/admin/backups/${Uri.encodeComponent(uuid)}/verify');
  }

  Future<void> delete(String uuid) async {
    await _dio.delete('/admin/backups/${Uri.encodeComponent(uuid)}');
  }

  Future<BackupRestorationResponse> restoreIsolated({
    required String uuid,
    required String reason,
  }) async {
    final response = await _dio.post(
      '/admin/backups/${Uri.encodeComponent(uuid)}/restore',
      data: {
        'target': 'isolated',
        'confirmation': 'RESTORE_ISOLATED',
        'reason': reason,
      },
    );
    final payload = _data(response);
    return BackupRestorationResponse(
      operationId: payload['operation_id']?.toString() ?? '',
      status: payload['status']?.toString() ?? 'pending',
    );
  }

  Future<Map<String, dynamic>> getRestoration(String operationId) async => _data(
    await _dio.get('/admin/backup-restorations/${Uri.encodeComponent(operationId)}'),
  );

  Future<Map<String, dynamic>> updateSchedule(Map<String, dynamic> schedule) async => _data(
    await _dio.put('/admin/backups/schedule', data: schedule),
  );

  Future<File> download(String uuid) async {
    final directory = await getApplicationDocumentsDirectory();
    final backupDirectory = Directory('${directory.path}${Platform.pathSeparator}LogeFacile${Platform.pathSeparator}backups');
    await backupDirectory.create(recursive: true);
    final file = File('${backupDirectory.path}${Platform.pathSeparator}$uuid.lfbackup');
    try {
      final response = await _dio.download(
        '/admin/backups/${Uri.encodeComponent(uuid)}/download',
        file.path,
        deleteOnError: true,
        options: Options(headers: const {'Cache-Control': 'no-store'}),
      );
      if (response.statusCode != 200 || !await file.exists() || await file.length() == 0) {
        if (await file.exists()) await file.delete();
        throw StateError('Le fichier téléchargé est vide ou invalide.');
      }
      return file;
    } catch (_) {
      if (await file.exists()) await file.delete();
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getSchedule() async => _data(await _dio.get('/admin/backups/schedule'));

  Map<String, dynamic> _data(Response<dynamic> response) {
    final body = _responseMap(response.data);
    final data = body['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const FormatException('Réponse de sauvegarde inattendue.');
  }

  Map<String, dynamic> _responseMap(Object? value) => value is Map
      ? Map<String, dynamic>.from(value)
      : <String, dynamic>{};
}

class BackupRestorationResponse {
  const BackupRestorationResponse({required this.operationId, required this.status});
  final String operationId;
  final String status;
}
