import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/seller/data/models/seller_profile_model.dart';

void main() {
  test('parses and preserves the explicit shipped order count', () {
    final profile = SellerProfileModel.fromJson({
      'id': 1,
      'user_id': 2,
      'shop_name': 'Boutique',
      'shop_slug': 'boutique',
      'kyc_status': 'pending',
      'kyc_status_label': 'En attente',
      'shipped_orders_count': 3,
      'shop_category': 'phones_accessories',
      'seller_type': 'business',
      'kyc_submission_status': 'correction_requested',
      'kyc_feedback': 'Ajoutez une pièce lisible.',
    });

    expect(profile.shippedOrdersCount, 3);
    expect(profile.shopCategory, 'phones_accessories');
    expect(profile.sellerType, 'business');
    expect(profile.kycSubmissionStatus, 'correction_requested');
    expect(profile.kycFeedback, 'Ajoutez une pièce lisible.');
    expect(profile.copyWith().shippedOrdersCount, 3);
    expect(profile.copyWith().kycFeedback, 'Ajoutez une pièce lisible.');
    expect(profile.copyWith(shippedOrdersCount: 4).shippedOrdersCount, 4);
  });
}
