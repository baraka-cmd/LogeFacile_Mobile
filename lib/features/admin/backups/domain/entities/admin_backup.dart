class AdminBackup {
  const AdminBackup({
    required this.uuid,
    required this.name,
    required this.type,
    required this.scope,
    required this.retentionGroup,
    required this.status,
    required this.fileSize,
    required this.encryptionStatus,
    required this.verificationStatus,
    required this.canDownload,
    required this.canVerify,
    required this.canRestoreIsolated,
    this.disk,
    this.checksum,
    this.databaseEngine,
    this.databaseVersion,
    this.creatorName,
    this.startedAt,
    this.completedAt,
    this.lastVerifiedAt,
    this.expiresAt,
    this.createdAt,
    this.errorMessage,
    this.verificationError,
  });

  final String uuid;
  final String name;
  final String type;
  final String scope;
  final String retentionGroup;
  final String status;
  final int? fileSize;
  final String encryptionStatus;
  final String verificationStatus;
  final bool canDownload;
  final bool canVerify;
  final bool canRestoreIsolated;
  final String? disk;
  final String? checksum;
  final String? databaseEngine;
  final String? databaseVersion;
  final String? creatorName;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? lastVerifiedAt;
  final DateTime? expiresAt;
  final DateTime? createdAt;
  final String? errorMessage;
  final String? verificationError;

  bool get isActive => status == 'pending' || status == 'running';
  Duration? get duration => startedAt != null && completedAt != null
      ? completedAt!.difference(startedAt!)
      : null;

  AdminBackup copyWith({String? status, String? verificationStatus}) => AdminBackup(
    uuid: uuid,
    name: name,
    type: type,
    scope: scope,
    retentionGroup: retentionGroup,
    status: status ?? this.status,
    fileSize: fileSize,
    encryptionStatus: encryptionStatus,
    verificationStatus: verificationStatus ?? this.verificationStatus,
    canDownload: canDownload,
    canVerify: canVerify,
    canRestoreIsolated: canRestoreIsolated,
    disk: disk,
    checksum: checksum,
    databaseEngine: databaseEngine,
    databaseVersion: databaseVersion,
    creatorName: creatorName,
    startedAt: startedAt,
    completedAt: completedAt,
    lastVerifiedAt: lastVerifiedAt,
    expiresAt: expiresAt,
    createdAt: createdAt,
    errorMessage: errorMessage,
    verificationError: verificationError,
  );
}

class BackupSchedule {
  const BackupSchedule({
    required this.enabled,
    required this.dailyAt,
    required this.timezone,
    required this.dailyRetentionDays,
    required this.weeklyRetentionWeeks,
    required this.monthlyRetentionMonths,
    required this.manualRetentionDays,
    this.lastDispatchedOn,
  });

  final bool enabled;
  final String dailyAt;
  final String timezone;
  final int dailyRetentionDays;
  final int weeklyRetentionWeeks;
  final int monthlyRetentionMonths;
  final int manualRetentionDays;
  final String? lastDispatchedOn;
}

class BackupProtection {
  const BackupProtection({
    required this.encryptionConfigured,
    required this.privateStorage,
    required this.remoteStorage,
    required this.isolatedRestoreAvailable,
    required this.productionRestoreAvailable,
  });

  final bool encryptionConfigured;
  final bool privateStorage;
  final bool remoteStorage;
  final bool isolatedRestoreAvailable;
  final bool productionRestoreAvailable;
}

class BackupOverview {
  const BackupOverview({
    required this.totalBackups,
    required this.completedBackups,
    required this.failedBackups,
    required this.pendingBackups,
    required this.storageBytes,
    required this.schedule,
    required this.protection,
    this.latestBackup,
    this.latestVerificationAt,
  });

  final int totalBackups;
  final int completedBackups;
  final int failedBackups;
  final int pendingBackups;
  final int storageBytes;
  final BackupSchedule schedule;
  final BackupProtection protection;
  final AdminBackup? latestBackup;
  final DateTime? latestVerificationAt;
}

class BackupHistoryPage {
  const BackupHistoryPage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<AdminBackup> items;
  final int currentPage;
  final int lastPage;
  final int total;
}

class BackupRestoration {
  const BackupRestoration({
    required this.operationId,
    required this.backupUuid,
    required this.targetEnvironment,
    required this.status,
    required this.reason,
    this.result,
    this.errorMessage,
    this.requestedAt,
    this.completedAt,
  });

  final String operationId;
  final String backupUuid;
  final String targetEnvironment;
  final String status;
  final String reason;
  final Map<String, dynamic>? result;
  final String? errorMessage;
  final DateTime? requestedAt;
  final DateTime? completedAt;

  bool get isActive => status == 'pending' || status == 'running';
}
