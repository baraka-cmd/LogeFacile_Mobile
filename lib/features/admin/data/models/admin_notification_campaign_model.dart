import '../../domain/entities/admin_notification_campaign.dart';

class AdminNotificationCampaignModel extends AdminNotificationCampaign {
  const AdminNotificationCampaignModel({
    required super.id,
    required super.title,
    super.name,
    required super.body,
    required super.audience,
    required super.status,
    required super.totalRecipients,
    required super.sentCount,
    required super.failedCount,
    required super.channels,
    super.scheduledAt,
    super.createdBy,
    super.approvedBy,
    super.approvedAt,
    super.requiresApproval,
    super.skippedCount,
    super.processedCount,
  });

  factory AdminNotificationCampaignModel.fromJson(Map<String, dynamic> json) {
    final channels = json['channels'];
    return AdminNotificationCampaignModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
      name: json['name'] as String? ?? json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      audience: json['audience'] as String? ?? 'all',
      status: json['status'] as String? ?? 'draft',
      totalRecipients: (json['total_recipients'] as num?)?.toInt() ?? 0,
      sentCount: (json['sent_count'] as num?)?.toInt() ?? 0,
      failedCount: (json['failed_count'] as num?)?.toInt() ?? 0,
      channels: channels is List
          ? channels.whereType<String>().toList(growable: false)
          : const ['in_app'],
      scheduledAt: DateTime.tryParse(json['scheduled_at'] as String? ?? ''),
      createdBy: (json['created_by'] as num?)?.toInt(),
      approvedBy: (json['approved_by'] as num?)?.toInt(),
      approvedAt: DateTime.tryParse(json['approved_at'] as String? ?? ''),
      requiresApproval: json['requires_approval'] == true,
      skippedCount: (json['skipped_count'] as num?)?.toInt() ?? 0,
      processedCount: (json['processed_count'] as num?)?.toInt() ?? 0,
    );
  }
}
