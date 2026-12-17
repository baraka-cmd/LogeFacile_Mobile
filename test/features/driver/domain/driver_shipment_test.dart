import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/auth/domain/entities/user_role.dart';
import 'package:logefacile/features/driver/domain/entities/driver_shipment.dart';

void main() {
  test('parses only the assigned shipment contract', () {
    final shipment = DriverShipment.fromJson({
      'shipment_id': 17,
      'status': 'shipped',
      'order_number': 'SP-2026-0017',
      'location_update_interval_seconds': 15,
      'maximum_accuracy_meters': 75,
      'destination': {
        'recipient_name': 'Client test',
        'phone': '+22890000000',
        'address': 'Lomé',
        'latitude': 6.1725,
        'longitude': 1.2314,
      },
      'items': [
        {'name': 'Produit A', 'quantity': 2},
      ],
    });

    expect(shipment.shipmentId, 17);
    expect(shipment.isOutForDelivery, isFalse);
    expect(shipment.locationUpdateIntervalSeconds, 15);
    expect(shipment.maximumAccuracyMeters, 75);
    expect(shipment.destination?.latitude, 6.1725);
    expect(shipment.items.single.name, 'Produit A');
    expect(shipment.items.single.quantity, 2);
  });

  test('recognizes the dedicated delivery-driver role', () {
    expect(UserRole.fromString('delivery_driver'), UserRole.deliveryDriver);
    expect(
      UserRole.fromList(['client', 'delivery_driver']),
      UserRole.deliveryDriver,
    );
  });
}
