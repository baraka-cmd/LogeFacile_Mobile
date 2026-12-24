// Modèle Banner (Data)
// Gère la sérialisation/désérialisation JSON de la bannière

import '../../../../core/services/api_media_url_resolver.dart';

class BannerModel {
  final int id;
  final String title;
  final String? subtitle;
  final String? description;
  final String? imageUrl;
  final String? imageMobileUrl;
  final String? thumbnailUrl;
  final String targetType;
  final String? targetId;
  final String? targetKey;
  final String? externalUrl;
  final String position;
  final String audience;
  final int sortOrder;
  final bool isActive;
  final bool isAnimated;
  final DateTime? startDate;
  final DateTime? endDate;

  const BannerModel({
    required this.id,
    required this.title,
    this.subtitle,
    this.description,
    this.imageUrl,
    this.imageMobileUrl,
    this.thumbnailUrl,
    this.targetType = 'none',
    this.targetId,
    this.targetKey,
    this.externalUrl,
    this.position = 'home_top',
    this.audience = 'all',
    this.sortOrder = 0,
    this.isActive = true,
    this.isAnimated = false,
    this.startDate,
    this.endDate,
  });

  /// Créer depuis JSON
  factory BannerModel.fromJson(Map<String, dynamic> json) {
    final target = json['target'] is Map
        ? Map<String, dynamic>.from(json['target'] as Map)
        : null;
    return BannerModel(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String?,
      description: json['description'] as String?,
      imageUrl: ApiMediaUrlResolver.resolve(
        _firstNonEmpty([
          json['image_url'],
          json['image'],
          json['image_mobile_url'],
          json['image_mobile'],
          json['thumbnail_url'],
          json['thumbnail'],
        ]),
      ),
      imageMobileUrl: ApiMediaUrlResolver.resolve(
        _firstNonEmpty([
          json['image_mobile_url'],
          json['image_mobile'],
          json['image_url'],
          json['image'],
        ]),
      ),
      thumbnailUrl: ApiMediaUrlResolver.resolve(
        _firstNonEmpty([
          json['thumbnail_url'],
          json['thumbnail'],
          json['image_url'],
          json['image'],
        ]),
      ),
      targetType:
          (target?['type'] ?? json['target_type'])?.toString() ?? 'none',
      targetId: json['target_id']?.toString(),
      targetKey: (target?['key'] ?? json['target_key'])?.toString(),
      externalUrl: (target?['external_url'] ?? json['external_url'])
          ?.toString(),
      position: json['position'] as String? ?? 'home_top',
      audience: json['audience'] as String? ?? 'all',
      sortOrder: json['sort_order'] as int? ?? 0,
      isActive: json['is_active'] as bool? ?? true,
      isAnimated: json['is_animated'] as bool? ?? false,
      startDate: DateTime.tryParse(json['start_date'] as String? ?? ''),
      endDate: DateTime.tryParse(json['end_date'] as String? ?? ''),
    );
  }

  static String? _firstNonEmpty(List<dynamic> values) {
    for (final value in values) {
      final candidate = value?.toString().trim();
      if (candidate != null && candidate.isNotEmpty) return candidate;
    }
    return null;
  }

  /// Convertir en JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'description': description,
      'image': imageUrl,
      'image_mobile': imageMobileUrl,
      'thumbnail': thumbnailUrl,
      'target_type': targetType,
      'target_id': targetId,
      'target_key': targetKey,
      'external_url': externalUrl,
      'position': position,
      'audience': audience,
      'sort_order': sortOrder,
      'is_active': isActive,
      'is_animated': isAnimated,
      'start_date': startDate?.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
    };
  }

  /// La bannière est-elle valide (dates) ?
  bool get isValid {
    final now = DateTime.now();

    if (startDate != null && now.isBefore(startDate!)) {
      return false;
    }

    if (endDate != null && now.isAfter(endDate!)) {
      return false;
    }

    return isActive;
  }
}
