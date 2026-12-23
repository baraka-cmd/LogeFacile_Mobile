class ParticipantVisitDisputeModel {
  final int id;
  final int visitId;
  final String category;
  final String description;
  final String status;
  final String? resolutionType;
  final String? resolutionReason;
  final DateTime? createdAt;
  final List<Map<String, dynamic>> messages;
  final List<Map<String, dynamic>> evidences;

  const ParticipantVisitDisputeModel({
    required this.id,
    required this.visitId,
    required this.category,
    required this.description,
    required this.status,
    this.resolutionType,
    this.resolutionReason,
    this.createdAt,
    this.messages = const [],
    this.evidences = const [],
  });

  factory ParticipantVisitDisputeModel.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> list(dynamic value) => value is List
        ? value
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
        : <Map<String, dynamic>>[];

    return ParticipantVisitDisputeModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      visitId: (json['visit_id'] as num?)?.toInt() ?? 0,
      category: json['category']?.toString() ?? 'other',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'open',
      resolutionType: json['resolution_type']?.toString(),
      resolutionReason: json['resolution_reason']?.toString(),
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'].toString()),
      messages: list(json['messages']),
      evidences: list(json['evidences']),
    );
  }
}
