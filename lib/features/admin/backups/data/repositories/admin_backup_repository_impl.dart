import 'dart:io';

import '../../domain/entities/admin_backup.dart';
import '../../domain/repositories/admin_backup_repository.dart';
import '../models/admin_backup_model.dart';
import '../sources/admin_backup_api.dart';

class AdminBackupRepositoryImpl implements AdminBackupRepository {
  AdminBackupRepositoryImpl({AdminBackupApi? api}) : _api = api ?? AdminBackupApi();

  final AdminBackupApi _api;

  @override
  Future<BackupOverview> getOverview() async => BackupOverviewModel.fromJson(await _api.getStats());

  @override
  Future<BackupHistoryPage> getBackups({int page = 1}) async {
    final response = await _api.getBackups(page: page);
    final rows = response['data'];
    final meta = response['meta'] is Map
        ? Map<String, dynamic>.from(response['meta'] as Map)
        : <String, dynamic>{};
    final items = rows is List
        ? rows.whereType<Map>().map((row) => AdminBackupModel.fromJson(Map<String, dynamic>.from(row))).toList()
        : <AdminBackup>[];
    return BackupHistoryPage(
      items: items,
      currentPage: _integer(meta['current_page'], page),
      lastPage: _integer(meta['last_page'], 1).clamp(1, 1000000).toInt(),
      total: _integer(meta['total'], items.length),
    );
  }

  @override
  Future<AdminBackup> create({required String name, required String scope, required String idempotencyKey}) async {
    return AdminBackupModel.fromJson(await _api.createBackup(
      name: name,
      scope: scope,
      idempotencyKey: idempotencyKey,
    ));
  }

  @override
  Future<void> verify(String uuid) => _api.verify(uuid);

  @override
  Future<void> delete(String uuid) => _api.delete(uuid);

  @override
  Future<File> download(String uuid) => _api.download(uuid);

  @override
  Future<BackupRestoration> restoreIsolated({required String uuid, required String reason}) async {
    final response = await _api.restoreIsolated(uuid: uuid, reason: reason);
    return BackupRestorationModel.fromJson({
      'operation_id': response.operationId,
      'backup_uuid': uuid,
      'target_environment': 'isolated',
      'status': response.status,
      'reason': reason,
    });
  }

  @override
  Future<BackupRestoration> getRestoration(String operationId) async {
    final response = await _api.getRestoration(operationId);
    return BackupRestorationModel.fromJson(response);
  }

  @override
  Future<BackupSchedule> updateSchedule(BackupSchedule schedule) async {
    final updated = await _api.updateSchedule(BackupScheduleModel(
      enabled: schedule.enabled,
      dailyAt: schedule.dailyAt,
      timezone: schedule.timezone,
      dailyRetentionDays: schedule.dailyRetentionDays,
      weeklyRetentionWeeks: schedule.weeklyRetentionWeeks,
      monthlyRetentionMonths: schedule.monthlyRetentionMonths,
      manualRetentionDays: schedule.manualRetentionDays,
      lastDispatchedOn: schedule.lastDispatchedOn,
    ).toJson());
    return BackupScheduleModel.fromJson(updated);
  }
}

int _integer(Object? value, int fallback) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? fallback;
