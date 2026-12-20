// ============================================
// ENTITÉ LEGAL DOCUMENT (DOMAINE) - PREMIUM
// ============================================
// Représente un document légal versionné.
// Design ShopPro.
// ============================================

class LegalDocument {
  final int id;
  final String title;
  final String slug;
  final String type;
  final String content;
  final String version;
  final DateTime? publishedAt;
  final DateTime? effectiveAt;
  final String audience;
  final bool requiresAcceptance;
  final bool isActive;
  final bool isAccepted;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const LegalDocument({
    required this.id,
    required this.title,
    required this.slug,
    required this.type,
    required this.content,
    this.version = '1.0.0',
    this.publishedAt,
    this.effectiveAt,
    this.audience = 'all',
    this.requiresAcceptance = false,
    this.isActive = true,
    this.isAccepted = false,
    this.createdAt,
    this.updatedAt,
  });

  // ============================================
  // TYPES DE DOCUMENTS
  // ============================================

  static const String typeTermsConditions = 'terms_conditions';
  static const String typePrivacyPolicy = 'privacy_policy';
  static const String typeRefundPolicy = 'refund_policy';
  static const String typeShippingPolicy = 'shipping_policy';
  static const String typeListingRules = 'listing_rules';
  static const String typeVisitRules = 'visit_rules';
  static const String typeReviewRules = 'review_rules';
  static const String typeModerationPolicy = 'moderation_policy';
  static const String typeOwnerVerificationPolicy = 'owner_verification_policy';
  static const String typeAbout = 'about';
  static const String typeOther = 'other';

  // ============================================
  // LABEL DU TYPE
  // ============================================

  String get typeLabel {
    switch (type) {
      case typeTermsConditions:
        return 'Conditions d\'utilisation';
      case typePrivacyPolicy:
        return 'Politique de confidentialité';
      case typeRefundPolicy:
        return 'Politique de remboursement';
      case typeShippingPolicy:
        return 'Politique de livraison';
      case typeListingRules:
        return 'Règles de publication des annonces';
      case typeVisitRules:
        return 'Règles relatives aux visites';
      case typeReviewRules:
        return 'Règles relatives aux avis';
      case typeModerationPolicy:
        return 'Politique de modération';
      case typeOwnerVerificationPolicy:
        return 'Vérification des propriétaires';
      case typeAbout:
        return 'À propos';
      case typeOther:
        return 'Autre';
      default:
        return 'Document';
    }
  }

  // ============================================
  // VALIDATION
  // ============================================

  bool get isValid {
    return id > 0 && title.isNotEmpty && content.isNotEmpty;
  }

  /// Le document est-il publié ?
  bool get isPublished {
    final applicableAt = effectiveAt ?? publishedAt;
    return isActive &&
        applicableAt != null &&
        !applicableAt.isAfter(DateTime.now());
  }

  // ============================================
  // FORMATAGE
  // ============================================

  /// Date de publication formatée
  String get formattedPublishedAt {
    if (publishedAt == null) return 'Non publié';
    final local = publishedAt!.toLocal();
    return '${local.day}/${local.month}/${local.year}';
  }

  String get formattedEffectiveAt {
    if (effectiveAt == null) return formattedPublishedAt;
    final local = effectiveAt!.toLocal();
    return '${local.day}/${local.month}/${local.year}';
  }

  // ============================================
  // MÉTHODES
  // ============================================

  LegalDocument copyWith({
    int? id,
    String? title,
    String? slug,
    String? type,
    String? content,
    String? version,
    DateTime? publishedAt,
    DateTime? effectiveAt,
    String? audience,
    bool? requiresAcceptance,
    bool? isActive,
    bool? isAccepted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return LegalDocument(
      id: id ?? this.id,
      title: title ?? this.title,
      slug: slug ?? this.slug,
      type: type ?? this.type,
      content: content ?? this.content,
      version: version ?? this.version,
      publishedAt: publishedAt ?? this.publishedAt,
      effectiveAt: effectiveAt ?? this.effectiveAt,
      audience: audience ?? this.audience,
      requiresAcceptance: requiresAcceptance ?? this.requiresAcceptance,
      isActive: isActive ?? this.isActive,
      isAccepted: isAccepted ?? this.isAccepted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // ============================================
  // JSON
  // ============================================

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'slug': slug,
      'type': type,
      'content': content,
      'version': version,
      'published_at': publishedAt?.toIso8601String(),
      'effective_at': effectiveAt?.toIso8601String(),
      'audience': audience,
      'requires_acceptance': requiresAcceptance,
      'is_active': isActive,
      'is_accepted': isAccepted,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory LegalDocument.fromJson(Map<String, dynamic> json) {
    return LegalDocument(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      type: json['type'] as String? ?? 'other',
      content: json['content'] as String? ?? '',
      version: json['version'] as String? ?? '1.0.0',
      publishedAt: DateTime.tryParse(json['published_at'] as String? ?? ''),
      effectiveAt: DateTime.tryParse(json['effective_at'] as String? ?? ''),
      audience: json['audience'] as String? ?? 'unknown',
      requiresAcceptance: json['requires_acceptance'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      isAccepted: json['is_accepted'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
    );
  }

  // ============================================
  // TOSTRING
  // ============================================

  @override
  String toString() {
    return 'LegalDocument(id: $id, title: $title, '
        'type: $typeLabel, version: $version, published: $isPublished)';
  }
}
