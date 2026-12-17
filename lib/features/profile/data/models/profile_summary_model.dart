import '../../domain/entities/profile_summary.dart';

class ProfileSummaryModel extends ProfileSummary {
  const ProfileSummaryModel({
    required super.role,
    super.visitsTotal,
    super.visitsPending,
    super.favoritesTotal,
    super.listingsTotal,
    super.visitsReceived,
    super.reviewsReceived,
    super.notificationsUnread,
  });

  factory ProfileSummaryModel.fromJson(Map<String, dynamic> json) {
    final activity = json['activity'];
    if (activity is! Map) {
      throw const FormatException('Résumé d’activité absent ou invalide.');
    }
    final values = Map<String, dynamic>.from(activity);

    return ProfileSummaryModel(
      role: _readString(json['role']),
      visitsTotal: _readInt(values['visits_total']),
      visitsPending: _readInt(values['visits_pending']),
      favoritesTotal: _readInt(values['favorites_total']),
      listingsTotal: _readInt(values['listings_total']),
      visitsReceived: _readInt(values['visits_received']),
      reviewsReceived: _readInt(values['reviews_received']),
      notificationsUnread: _readInt(values['notifications_unread']),
    );
  }

  static String _readString(dynamic value) {
    if (value is! String || !{'tenant', 'owner'}.contains(value)) {
      throw const FormatException('Rôle de profil invalide.');
    }
    return value;
  }

  static int _readInt(dynamic value) {
    if (value == null) return 0;
    if (value is int && value >= 0) return value;
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null && parsed >= 0) return parsed;
    }
    throw const FormatException('Compteur du profil invalide.');
  }
}
