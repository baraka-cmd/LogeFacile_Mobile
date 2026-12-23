import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/backups/domain/entities/admin_backup.dart';
import 'package:logefacile/features/admin/backups/domain/repositories/admin_backup_repository.dart';
import 'package:logefacile/features/admin/backups/presentation/providers/admin_backup_provider.dart';

void main() {
  test('loads server history pages and preserves the page metadata', () async {
    final repository = _PagedBackupRepository();
    final provider = AdminBackupProvider(repository: repository);
    addTearDown(provider.dispose);

    await provider.load();
    expect(provider.currentPage, 1);
    expect(provider.lastPage, 2);
    expect(provider.backupTotal, 3);
    expect(provider.backups.single.uuid, 'backup-page-1');

    await provider.load(showLoading: false, page: 2);
    expect(repository.requestedPages, [1, 2]);
    expect(provider.currentPage, 2);
    expect(provider.lastPage, 2);
    expect(provider.backups.single.uuid, 'backup-page-2');
  });
}

class _PagedBackupRepository implements AdminBackupRepository {
  final requestedPages = <int>[];

  @override
  Future<BackupOverview> getOverview() async => const BackupOverview(
    totalBackups: 3,
    completedBackups: 3,
    failedBackups: 0,
    pendingBackups: 0,
    storageBytes: 300,
    schedule: BackupSchedule(
      enabled: true,
      dailyAt: '02:00',
      timezone: 'UTC',
      dailyRetentionDays: 14,
      weeklyRetentionWeeks: 8,
      monthlyRetentionMonths: 6,
      manualRetentionDays: 30,
    ),
    protection: BackupProtection(
      encryptionConfigured: true,
      privateStorage: true,
      remoteStorage: false,
      isolatedRestoreAvailable: true,
      productionRestoreAvailable: false,
    ),
  );

  @override
  Future<BackupHistoryPage> getBackups({int page = 1}) async {
    requestedPages.add(page);
    return BackupHistoryPage(
      items: [_backup('backup-page-$page')],
      currentPage: page,
      lastPage: 2,
      total: 3,
    );
  }

  @override
  Future<AdminBackup> create({required String name, required String scope, required String idempotencyKey}) =>
      throw UnimplementedError();
  @override
  Future<void> delete(String uuid) => throw UnimplementedError();
  @override
  Future<File> download(String uuid) => throw UnimplementedError();
  @override
  Future<BackupRestoration> getRestoration(String operationId) => throw UnimplementedError();
  @override
  Future<BackupRestoration> restoreIsolated({required String uuid, required String reason}) => throw UnimplementedError();
  @override
  Future<BackupSchedule> updateSchedule(BackupSchedule schedule) => throw UnimplementedError();
  @override
  Future<void> verify(String uuid) => throw UnimplementedError();
}

AdminBackup _backup(String uuid) => AdminBackup(
  uuid: uuid,
  name: 'Archive de test',
  type: 'manual',
  scope: 'full',
  retentionGroup: 'manual',
  status: 'completed',
  fileSize: 100,
  encryptionStatus: 'aes-256-gcm:v1',
  verificationStatus: 'valid',
  canDownload: true,
  canVerify: true,
  canRestoreIsolated: true,
);
