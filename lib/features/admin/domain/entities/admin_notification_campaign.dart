class AdminNotificationCampaign {
  const AdminNotificationCampaign({
    required this.id,
    required this.title,
    this.name = '',
    required this.body,
    required this.audience,
    required this.status,
    required this.totalRecipients,
    required this.sentCount,
    required this.failedCount,
    required this.channels,
    this.scheduledAt,
    this.createdBy,
    this.approvedBy,
    this.approvedAt,
    this.requiresApproval = false,
    this.skippedCount = 0,
    this.processedCount = 0,
  });

  final int id;
  final String title;
  final String name;
  final String body;
  final String audience;
  final String status;
  final int totalRecipients;
  final int sentCount;
  final int failedCount;
  final List<String> channels;
  final DateTime? scheduledAt;
  final int? createdBy;
  final int? approvedBy;
  final DateTime? approvedAt;
  final bool requiresApproval;
  final int skippedCount;
  final int processedCount;
}
