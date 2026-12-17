import '../../../listings/domain/entities/listing.dart';
import '../../domain/entities/owner_dashboard.dart';

/// Couche de désérialisation de la réponse HTTP du tableau de bord propriétaire.
class OwnerDashboardModel {
  const OwnerDashboardModel._();

  static OwnerDashboard fromJson(Map<String, dynamic> json) {
    final statistics = _map(json['statistics']);
    final owner = _map(json['proprietaire']);
    final onboarding = _map(json['onboarding']);

    return OwnerDashboard(
      statistics: OwnerDashboardStatistics(
        totalListings: _int(statistics['total_annonces']),
        availableListings: _int(statistics['logements_disponibles']),
        rentedListings: _int(statistics['logements_loues']),
        draftListings: _int(statistics['annonces_brouillon']),
        listingsNeedingAttention: _int(statistics['annonces_a_corriger']),
        pendingVisits: _int(statistics['visites_en_attente']),
        upcomingVisits: _int(statistics['visites_a_venir']),
        todayVisits: _int(statistics['visites_aujourdhui']),
        totalReviews: _int(statistics['avis_total']),
        publishedReviews: _int(statistics['avis_publies']),
        averageRating: _double(statistics['note_moyenne']),
        unansweredReviews: _int(statistics['avis_sans_reponse']),
      ),
      recentListings: _list(json['dernieres_annonces'])
          .map((item) => Listing.fromJson(item))
          .toList(growable: false),
      pendingVisits: _visits(json['demandes_en_attente']),
      todayVisits: _visits(json['visites_aujourdhui']),
      recentVisits: _visits(json['visites_recentes']),
      upcomingVisits: _visits(json['prochaines_visites']),
      visitTrend: _list(json['evolution_visites'])
          .map((point) => OwnerVisitTrendPoint(
                date: point['date']?.toString() ?? '',
                label: point['label']?.toString() ?? '',
                count: _int(point['count']),
              ))
          .toList(growable: false),
      recentReviews: _list(json['avis_recents'])
          .map(_review)
          .toList(growable: false),
      visitTrend: _list(json['evolution_visites'])
          .map(_trendPoint)
          .toList(growable: false),
      alerts: _list(json['alerts']).map(_alert).toList(growable: false),
      ownerName: owner['nom']?.toString() ?? '',
      ownerPhone: owner['telephone']?.toString(),
      ownerAvatarUrl: owner['avatar_url']?.toString(),
      onboarding: OwnerOnboarding(
        steps: _list(onboarding['steps'])
            .map(_step)
            .toList(growable: false),
        completedCount: _int(onboarding['completed_count']),
        totalCount: _int(onboarding['total_count']),
        progress: _double(onboarding['progress']),
        dismissed: onboarding['dismissed'] == true,
      ),
    );
  }

  static List<OwnerRecentVisit> _visits(dynamic value) =>
      _list(value).map(_visit).toList(growable: false);

  static OwnerRecentVisit _visit(Map<String, dynamic> json) {
    final listing = _map(json['listing']);
    final tenant = _map(json['tenant']);
    return OwnerRecentVisit(
      id: _int(json['id']),
      reference: json['reference']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      listingTitle: listing['title']?.toString()
          ?? json['listing_title']?.toString()
          ?? 'Logement',
      tenantName: tenant['name']?.toString()
          ?? json['tenant_name']?.toString()
          ?? 'Locataire',
      scheduledAt: DateTime.tryParse(json['scheduled_at']?.toString() ?? ''),
    );
  }


  static OwnerVisitTrendPoint _trendPoint(Map<String, dynamic> json) =>
      OwnerVisitTrendPoint(
        date: json['date']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        count: _int(json['count']),
      );

  static OwnerRecentReview _review(Map<String, dynamic> json) =>
      OwnerRecentReview(
        id: _int(json['id']),
        listingId: _int(json['listing_id']),
        listingTitle: json['listing_title']?.toString() ?? 'Logement',
        rating: _int(json['rating']),
        title: json['title']?.toString(),
        content: json['content']?.toString(),
        tenantName: json['tenant_name']?.toString() ?? 'Locataire',
      );

  static OwnerDashboardAlert _alert(Map<String, dynamic> json) =>
      OwnerDashboardAlert(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        message: json['message']?.toString() ?? '',
        action: json['action']?.toString() ?? '',
      );

  static OwnerOnboardingStep _step(Map<String, dynamic> json) =>
      OwnerOnboardingStep(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        completed: json['completed'] == true,
        action: json['action']?.toString() ?? '',
        listingId: json['listing_id'] == null
            ? null
            : _int(json['listing_id']),
      );

  static Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  static List<Map<String, dynamic>> _list(dynamic value) =>
      value is List
          ? value.whereType<Map>().map(_map).toList(growable: false)
          : const [];

  static int _int(dynamic value) => value is num
      ? value.toInt()
      : int.tryParse(value?.toString() ?? '') ?? 0;

  static double _double(dynamic value) => value is num
      ? value.toDouble()
      : double.tryParse(value?.toString() ?? '') ?? 0;
}
