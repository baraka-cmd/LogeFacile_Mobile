import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/backups/data/models/admin_backup_model.dart';

void main() {
  group('Admin backup DTOs', () {
    test('parses the overview and protection state returned by the API', () {
      final overview = BackupOverviewModel.fromJson({
        'total_backups': 4,
        'completed_backups': 3,
        'failed_backups': 1,
        'pending_backups': 0,
        'storage_bytes': 8192,
        'schedule': {
          'enabled': true,
          'daily_at': '02:00',
          'timezone': 'Africa/Kinshasa',
          'daily_retention_days': 14,
          'weekly_retention_weeks': 8,
          'monthly_retention_months': 6,
          'manual_retention_days': 30,
          'last_dispatched_on': '2026-12-20',
        },
        'protection': {
          'encryption_configured': true,
          'private_storage': true,
          'remote_storage': false,
          'isolated_restore_available': true,
          'production_restore_available': false,
        },
      });

      expect(overview.totalBackups, 4);
      expect(overview.completedBackups, 3);
      expect(overview.schedule.timezone, 'Africa/Kinshasa');
      expect(overview.protection.encryptionConfigured, isTrue);
      expect(overview.protection.productionRestoreAvailable, isFalse);
    });

    test('keeps scheduling values in the API request format', () {
      const schedule = BackupScheduleModel(
        enabled: true,
        dailyAt: '03:15',
        timezone: 'Africa/Kinshasa',
        dailyRetentionDays: 14,
        weeklyRetentionWeeks: 8,
        monthlyRetentionMonths: 6,
        manualRetentionDays: 30,
      );

      expect(schedule.toJson(), {
        'enabled': true,
        'daily_at': '03:15',
        'daily_retention_days': 14,
        'weekly_retention_weeks': 8,
        'monthly_retention_months': 6,
        'manual_retention_days': 30,
      });
    });
  });
}
