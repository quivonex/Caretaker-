import 'package:caretaker_mobile/models/centers/care_center_model.dart';
import 'package:caretaker_mobile/services/live_location.dart';
import 'package:caretaker_mobile/utils/helpers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BUG-087 Doctor Name formatting', () {
    test('adds Dr. prefix when missing', () {
      expect(Fmt.doctorName('Apte'), 'Dr. Apte');
      expect(Fmt.doctorName('  Kulkarni '), 'Dr. Kulkarni');
    });

    test('does not duplicate Dr. or Dr or डॉ.', () {
      expect(Fmt.doctorName('Dr. Apte'), 'Dr. Apte');
      expect(Fmt.doctorName('dr. apte'), 'dr. apte');
      expect(Fmt.doctorName('Dr Sharma'), 'Dr Sharma');
      expect(Fmt.doctorName('डॉ. आपटे'), 'डॉ. आपटे');
      expect(Fmt.doctorName(''), '');
      expect(Fmt.doctorName(null), '');
    });
  });

  group('BUG-075 Care Center facilities formatting', () {
    test('formats facility objects into strings', () {
      final json = {
        'id': 1,
        'has_center': true,
        'facilities': [
          {'name': 'AC room', 'rate': 500, 'unit': 'DAY'},
          'Wheelchair',
          {'name': 'Nursing', 'rate': '1000', 'unit': 'month'},
        ]
      };
      final model = CareCenterModel.fromJson(json);
      expect(model.facilities[0], 'AC room - ₹500 per day');
      expect(model.facilities[1], 'Wheelchair');
      expect(model.facilities[2], 'Nursing - ₹1000 per month');
    });

    test('formatFacilityItem handles Dart toString format', () {
      expect(
        CareCenterModel.formatFacilityItem('{name: AC room, rate: 500, unit: DAY}'),
        'AC room - ₹500 per day',
      );
    });
  });

  group('BUG-046 LiveFix isMocked', () {
    test('sends is_mocked value from position', () {
      const fixFalse = LiveFix(18.5, 73.8, 10.0, isMocked: false);
      expect(fixFalse.fields('check_in')['is_mocked'], 'false');

      const fixTrue = LiveFix(18.5, 73.8, 10.0, isMocked: true);
      expect(fixTrue.fields('check_in')['is_mocked'], 'true');
    });
  });
}
