import '../../domain/entities/admin_backup.dart';

class AdminBackupModel extends AdminBackup {
  const AdminBackupModel({
    required super.uuid,
    required super.name,
    required super.type,
    required super.scope,
    required super.retentionGroup,
    required super.status,
    required super.fileSize,
    required super.encryptionStatus,
    required super.verificationStatus,
    required super.canDownload,
    required super.canVerify,
    required super.canRestoreIsolated,
    super.disk,
    super.checksum,
    super.databaseEngine,
    super.databaseVersion,
    super.creatorName,
    super.startedAt,
    super.completedAt,
    super.lastVerifiedAt,
    super.expiresAt,
    super.createdAt,
    super.errorMessage,
    super.verificationError,
  });

  factory AdminBackupModel.fromJson(Map<String, dynamic> json) {
    DateTime? date(Object? value) => value == null ? null : DateTime.tryParse(value.toString());
    int? integer(Object? value) => value is num ? value.toInt() : int.tryParse('$value');
    return AdminBackupModel(
      uuid: json['uuid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? 'manual',
      scope: json['scope']?.toString() ?? 'database',
      retentionGroup: json['retention_group']?.toString() ?? 'manual',
      status: json['status']?.toString() ?? 'failed',
      fileSize: integer(json['file_size']),
      encryptionStatus: json['encryption_status']?.toString() ?? 'unknown',
      verificationStatus: json['verification_status']?.toString() ?? 'not_checked',
      canDownload: json['can_download'] == true,
      canVerify: json['can_verify'] == true,
      canRestoreIsolated: json['can_restore_isolated'] == true,
      disk: json['disk']?.toString(),
      checksum: json['checksum']?.toString(),
      databaseEngine: json['database_engine']?.toString(),
      databaseVersion: json['database_version']?.toString(),
      creatorName: json['creator_name']?.toString(),
      startedAt: date(json['started_at']),
      completedAt: date(json['completed_at']),
      lastVerifiedAt: date(json['last_verified_at']),
      expiresAt: date(json['expires_at']),
      createdAt: date(json['created_at']),
      errorMessage: json['error_message']?.toString(),
      verificationError: json['verification_error']?.toString(),
    );
  }
}

class BackupScheduleModel extends BackupSchedule {
  const BackupScheduleModel({
    required super.enabled,
    required super.dailyAt,
    required super.timezone,
    required super.dailyRetentionDays,
    required super.weeklyRetentionWeeks,
    required super.monthlyRetentionMonths,
    required super.manualRetentionDays,
    super.lastDispatchedOn,
  });

  factory BackupScheduleModel.fromJson(Map<String, dynamic> json) => BackupScheduleModel(
    enabled: json['enabled'] == true,
    dailyAt: json['daily_at']?.toString() ?? '02:00',
    timezone: json['timezone']?.toString() ?? 'UTC',
    dailyRetentionDays: _integer(json['daily_retention_days'], 14),
    weeklyRetentionWeeks: _integer(json['weekly_retention_weeks'], 8),
    monthlyRetentionMonths: _integer(json['monthly_retention_months'], 6),
    manualRetentionDays: _integer(json['manual_retention_days'], 30),
    lastDispatchedOn: json['last_dispatched_on']?.toString(),
  );

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'daily_at': dailyAt,
    'daily_retention_days': dailyRetentionDays,
    'weekly_retention_weeks': weeklyRetentionWeeks,
    'monthly_retention_months': monthlyRetentionMonths,
    'manual_retention_days': manualRetentionDays,
  };
}

class BackupOverviewModel extends BackupOverview {
  const BackupOverviewModel({
    required super.totalBackups,
    required super.completedBackups,
    required super.failedBackups,
    required super.pendingBackups,
    required super.storageBytes,
    required super.schedule,
    required super.protection,
    super.latestBackup,
    super.latestVerificationAt,
  });

  factory BackupOverviewModel.fromJson(Map<String, dynamic> json) {
    final protectionJson = _map(json['protection']);
    return BackupOverviewModel(
      totalBackups: _integer(json['total_backups'], 0),
      completedBackups: _integer(json['completed_backups'], 0),
      failedBackups: _integer(json['failed_backups'], 0),
      pendingBackups: _integer(json['pending_backups'], 0),
      storageBytes: _integer(json['storage_bytes'], 0),
      latestBackup: json['latest_backup'] == null
          ? null
          : AdminBackupModel.fromJson(_map(json['latest_backup'])),
      latestVerificationAt: json['latest_verification_at'] == null
          ? null
          : DateTime.tryParse(json['latest_verification_at'].toString()),
      schedule: BackupScheduleModel.fromJson(_map(json['schedule'])),
      protection: BackupProtection(
        encryptionConfigured: protectionJson['encryption_configured'] == true,
        privateStorage: protectionJson['private_storage'] == true,
        remoteStorage: protectionJson['remote_storage'] == true,
        isolatedRestoreAvailable: protectionJson['isolated_restore_available'] == true,
        productionRestoreAvailable: protectionJson['production_restore_available'] == true,
      ),
    );
  }
}

class BackupRestorationModel extends BackupRestoration {
  const BackupRestorationModel({
    required super.operationId,
    required super.backupUuid,
    required super.targetEnvironment,
    required super.status,
    required super.reason,
    super.result,
    super.errorMessage,
    super.requestedAt,
    super.completedAt,
  });

  factory BackupRestorationModel.fromJson(Map<String, dynamic> json) => BackupRestorationModel(
    operationId: json['operation_id']?.toString() ?? '',
    backupUuid: json['backup_uuid']?.toString() ?? '',
    targetEnvironment: json['target_environment']?.toString() ?? 'isolated',
    status: json['status']?.toString() ?? 'failed',
    reason: json['reason']?.toString() ?? '',
    result: json['result'] is Map ? Map<String, dynamic>.from(json['result'] as Map) : null,
    errorMessage: json['error_message']?.toString(),
    requestedAt: _date(json['requested_at']),
    completedAt: _date(json['completed_at']),
  );
}

Map<String, dynamic> _map(Object? value) => value is Map
    ? Map<String, dynamic>.from(value)
    : <String, dynamic>{};

int _integer(Object? value, int fallback) => value is num ? value.toInt() : int.tryParse('$value') ?? fallback;

DateTime? _date(Object? value) => value == null ? null : DateTime.tryParse(value.toString());
