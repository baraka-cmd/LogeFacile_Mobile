import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/owner_dashboard/data/models/owner_dashboard_model.dart';

void main() {
  test('maps grouped statistics and operational visit sections', () {
    final dashboard = OwnerDashboardModel.fromJson({
      'proprietaire': {'nom': 'Propriétaire test', 'telephone': '0990000000'},
      'statistics': {
        'total_annonces': 8,
        'logements_disponibles': 4,
        'logements_loues': 2,
        'annonces_brouillon': 1,
        'annonces_a_corriger': 1,
        'visites_en_attente': 3,
        'visites_aujourdhui': 2,
        'visites_a_venir': 5,
        'avis_total': 6,
        'avis_publies': 5,
        'note_moyenne': 4.6,
        'avis_sans_reponse': 1,
      },
      'dernieres_annonces': [],
      'demandes_en_attente': [
        {
          'id': 11,
          'status': 'pending',
          'listing': {'title': 'Maison Himbi'},
          'tenant': {'name': 'Locataire A'},
        },
      ],
      'visites_aujourdhui': [
        {
          'id': 12,
          'status': 'confirmed',
          'scheduled_at': '2026-12-17T10:30:00Z',
          'listing': {'title': 'Appartement Katindo'},
          'tenant': {'name': 'Locataire B'},
        },
      ],
      'visites_recentes': [],
      'prochaines_visites': [],
      'evolution_visites': [
        {'date': '2026-12-11', 'label': '11/12', 'count': 0},
        {'date': '2026-12-17', 'label': '17/12', 'count': 3},
      ],
      'avis_recents': [],
      'evolution_visites': [
        {'date': '2026-12-11', 'label': '11/12', 'count': 0},
        {'date': '2026-12-12', 'label': '12/12', 'count': 3},
      ],
      'alerts': [],
      'onboarding': {
        'steps': [
          {
            'id': 'listing_quality',
            'title': 'Complétez votre annonce',
            'completed': false,
            'action': 'listing_detail',
            'listing_id': 27,
          },
        ],
        'completed_count': 2,
        'total_count': 5,
        'progress': 0.4,
        'dismissed': false,
      },
    });

    expect(dashboard.statistics.draftListings, 1);
    expect(dashboard.statistics.listingsNeedingAttention, 1);
    expect(dashboard.statistics.averageRating, 4.6);
    expect(dashboard.pendingVisits.single.id, 11);
    expect(dashboard.todayVisits.single.listingTitle, 'Appartement Katindo');
    expect(dashboard.onboarding.steps.single.listingId, 27);
    expect(dashboard.visitTrend, hasLength(2));
    expect(dashboard.visitTrend[1].date, '2026-12-12');
    expect(dashboard.visitTrend[1].count, 3);
    expect(dashboard.visitTrend, hasLength(2));
    expect(dashboard.visitTrend.last.count, 3);
  });

  test('tolerates optional collections missing from older API responses', () {
    final dashboard = OwnerDashboardModel.fromJson({
      'proprietaire': {'nom': 'Ancien propriétaire'},
      'statistics': {
        'total_annonces': 1,
        'logements_disponibles': 1,
        'logements_loues': 0,
      },
      'dernieres_annonces': [],
    });

    expect(dashboard.pendingVisits, isEmpty);
    expect(dashboard.visitTrend, isEmpty);
    expect(dashboard.todayVisits, isEmpty);
    expect(dashboard.visitTrend, isEmpty);
    expect(dashboard.statistics.draftListings, 0);
    expect(dashboard.onboarding.dismissed, isFalse);
  });
}
