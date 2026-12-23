import 'dart:io';

import '../entities/admin_backup.dart';

abstract interface class AdminBackupRepository {
  Future<BackupOverview> getOverview();
  Future<BackupHistoryPage> getBackups({int page = 1});
  Future<AdminBackup> create({required String name, required String scope, required String idempotencyKey});
  Future<void> verify(String uuid);
  Future<void> delete(String uuid);
  Future<File> download(String uuid);
  Future<BackupRestoration> restoreIsolated({required String uuid, required String reason});
  Future<BackupRestoration> getRestoration(String operationId);
  Future<BackupSchedule> updateSchedule(BackupSchedule schedule);
}
