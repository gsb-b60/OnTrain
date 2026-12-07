import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/object/pt.dart';

Map<String, dynamic> _profileRow() {
  return {
    'id': 'pt-1',
    'headline': 'Strength coach',
    'bio': 'Strength and conditioning',
    'years_experience': 12,
    'service_radius_km': 20,
    'status': 'active',
    'total_sessions_completed': 120,
    'auto_accept_bookings': true,
    'booking_lead_time_hours': 2,
    'cancellation_policy_hours': 24,
    'slug': 'pt-1',
    'created_at': '2026-01-01T00:00:00.000Z',
    'updated_at': '2026-01-02T00:00:00.000Z',
    'email': 'pt1@test.com',
    'full_name': 'Test PT',
    'is_verified': true,
    'gender': 'female',
    'date_of_birth': '1990-05-15',
  };
}

void main() {
  group('PT profile fields', () {
    test('fromMap reads gender and date of birth from the profiles join', () {
      final pt = PT.fromMap(_profileRow());

      expect(pt.gender, 'female');
      expect(pt.dateOfBirth, DateTime(1990, 5, 15));
      expect(pt.status, PTStatus.active);
    });

    test('fromMap tolerates profiles without gender or date of birth', () {
      final row = _profileRow()
        ..remove('gender')
        ..remove('date_of_birth');

      final pt = PT.fromMap(row);

      expect(pt.gender, isNull);
      expect(pt.dateOfBirth, isNull);
      expect(pt.ageAt(DateTime(2026, 6, 1)), isNull);
    });

    test('toInsertMap never writes columns that live on profiles', () {
      final insert = PT.fromMap(_profileRow()).toInsertMap();

      expect(insert.containsKey('gender'), isFalse);
      expect(insert.containsKey('date_of_birth'), isFalse);
      expect(insert.containsKey('email'), isFalse);
      expect(insert.containsKey('full_name'), isFalse);
      expect(insert['years_experience'], 12);
    });
  });
}
