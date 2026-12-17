import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/orders/domain/entities/shipment_gps_tracking.dart';

void main() {
  test('live GPS tracking parses only the location sent by the API', () {
    final tracking = ShipmentGpsTracking.fromJson({
      'shipment_id': 12,
      'status': 'out_for_delivery',
      'gps_state': 'live',
      'gps_available': true,
      'location': {
        'latitude': 6.1725,
        'longitude': 1.2314,
        'accuracy_meters': 12.5,
        'captured_at': '2026-11-23T13:55:00Z',
      },
      'destination': {
        'latitude': 6.1800,
        'longitude': 1.2400,
        'label': 'Adresse de livraison',
      },
      'captured_at': '2026-11-23T13:55:00Z',
      'refresh_interval_seconds': 30,
    });

    expect(tracking.isLive, isTrue);
    expect(tracking.location?.latitude, 6.1725);
    expect(tracking.destination?.label, 'Adresse de livraison');
  });

  test('stale GPS response is never treated as live', () {
    final tracking = ShipmentGpsTracking.fromJson({
      'shipment_id': 12,
      'status': 'out_for_delivery',
      'gps_state': 'stale',
      'gps_available': false,
      'location': null,
      'destination': null,
      'refresh_interval_seconds': 30,
    });

    expect(tracking.isLive, isFalse);
  });

  test('keeps refreshing while last-mile GPS is pending or stale', () {
    for (final gpsState in ['unavailable', 'stale', 'live']) {
      final tracking = ShipmentGpsTracking.fromJson({
        'shipment_id': 12,
        'status': 'out_for_delivery',
        'gps_state': gpsState,
        'gps_available': gpsState == 'live',
        'location': gpsState == 'live'
            ? {'latitude': 6.1725, 'longitude': 1.2314}
            : null,
        'refresh_interval_seconds': 30,
      });

      expect(tracking.shouldRefresh, isTrue, reason: gpsState);
    }
  });

  test('stops refreshing when the shipment tracking is terminal', () {
    final tracking = ShipmentGpsTracking.fromJson({
      'shipment_id': 12,
      'status': 'delivered',
      'gps_state': 'terminal',
      'gps_available': false,
      'refresh_interval_seconds': 30,
    });

    expect(tracking.shouldRefresh, isFalse);
  });
}
