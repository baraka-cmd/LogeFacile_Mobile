import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/data/models/admin_setting_model.dart';
import 'package:logefacile/features/admin/domain/entities/admin_setting.dart';

void main() {
  group('AdminSettingModel', () {
    test('parses LogeFacile domain metadata and optimistic version', () {
      final setting = AdminSettingModel.fromJson({
        'id': 7,
        'key': 'real_estate.max_listing_images',
        'label': 'Nombre maximal de photos par logement',
        'value': '8',
        'group': 'real_estate',
        'domain': 'real_estate',
        'permission': 'admin.settings.real_estate.update',
        'view_permission': 'admin.settings.real_estate.view',
        'editable': true,
        'is_sensitive': false,
        'impact': 'new_operations',
        'type': 'integer',
        'description': 'Limite des photos.',
        'is_public': true,
        'is_active': true,
        'version': 4,
        'public_url': 'https://cdn.logefacile.cd/logo.png',
        'validation': {'min': 1, 'max': 20, 'options': ['USD', 'CDF']},
        'created_at': '2026-12-19T10:00:00Z',
        'updated_at': '2026-12-19T11:00:00Z',
      });

      expect(setting.group, AdminSettingGroup.realEstate);
      expect(setting.label, 'Nombre maximal de photos par logement');
      expect(setting.permission, 'admin.settings.real_estate.update');
      expect(setting.editable, isTrue);
      expect(setting.version, 4);
      expect(setting.publicUrl, 'https://cdn.logefacile.cd/logo.png');
      expect(setting.intValue, 8);
      expect(setting.validation['max'], 20);
    });

    test('serializes metadata and version without losing the domain', () {
      final setting = AdminSettingModel.fromJson({
        'id': 8,
        'key': 'contact_address',
        'label': 'Adresse officielle',
        'value': 'Goma, RDC',
        'group': 'communication',
        'permission': 'admin.settings.communication.update',
        'editable': true,
        'type': 'string',
        'is_public': true,
        'is_active': true,
        'version': 2,
        'created_at': '2026-12-19T10:00:00Z',
        'updated_at': '2026-12-19T11:00:00Z',
      });

      final json = setting.toJson();
      expect(json['group'], 'communication');
      expect(json['permission'], 'admin.settings.communication.update');
      expect(json['version'], 2);
    });
  });
}
