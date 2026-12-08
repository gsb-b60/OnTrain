import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../test_utils/fake_supabase.dart';
import '../test_utils/mock_supabase.mocks.dart';

Map<String, dynamic> _bookingRow() => {
  'id': 'booking-1',
  'start_at': '2026-12-08T11:00:00Z',
  'end_at': '2026-12-08T12:30:00Z',
  'client_id': 'client-1',
  'pt_id': 'pt-1',
  'status': 'confirmed',
  'price_cents': 500000,
  'platform_commission_percent': 15,
  'platform_commission_fixed_cents': 0,
  'pt_earnings_cents': 425000,
  'profiles': {
    'id': 'client-1',
    'email': 'client@test.com',
    'full_name': 'Test Client',
    'role': 'client',
    'is_verified': true,
    'created_at': '2026-01-01T00:00:00Z',
    'updated_at': '2026-01-01T00:00:00Z',
  },
  'pt_profiles': {
    'id': 'pt-1',
    'headline': 'Strength coach',
    'slug': 'hung-pt',
    'status': 'active',
    'created_at': '2026-01-01T00:00:00Z',
    'updated_at': '2026-01-01T00:00:00Z',
    'profiles': {
      'id': 'pt-1',
      'email': 'hung.pt@test.com',
      'full_name': 'Nguyễn Văn Hưng',
      'is_verified': true,
    },
  },
};

({
  BookingRepository repository,
  MockSupabaseClient client,
  FakeSupabaseQueryBuilder query,
  FakePostgrestFilterBuilder<PostgrestList> filter,
})
_buildRepository(List<Map<String, dynamic>> rows) {
  final client = MockSupabaseClient();
  final filter = FakePostgrestFilterBuilder<PostgrestList>(rows);
  final query = FakeSupabaseQueryBuilder(filter);
  when(client.from('bookings')).thenAnswer((_) => query);

  return (
    repository: BookingRepository(supabaseClient: client),
    client: client,
    query: query,
    filter: filter,
  );
}

void main() {
  test('fetchBookingById maps the joined PT and client profiles', () async {
    final built = _buildRepository([_bookingRow()]);

    final result = await built.repository.fetchBookingById('booking-1');

    expect(result.isSuccess, isTrue);
    final booking = result.data!;
    expect(booking.id, 'booking-1');
    expect(booking.pt?.fullName, 'Nguyễn Văn Hưng');
    expect(booking.client?.fullName, 'Test Client');
    expect(built.filter.callsTo(#eq), [
      ['id', 'booking-1'],
    ]);
    expect(built.filter.callsTo(#maybeSingle), hasLength(1));
    verify(built.client.from('bookings')).called(1);
  });

  test(
    'fetchBookingById returns a null success for a deleted booking',
    () async {
      final built = _buildRepository([]);

      final result = await built.repository.fetchBookingById('booking-404');

      expect(result.isSuccess, isTrue);
      expect(result.data, isNull);
    },
  );

  test('fetchBookingById surfaces query failures', () async {
    final client = MockSupabaseClient();
    final filter = FakePostgrestFilterBuilder<PostgrestList>.error(
      Exception('network down'),
    );
    final query = FakeSupabaseQueryBuilder(filter);
    when(client.from('bookings')).thenAnswer((_) => query);
    final repository = BookingRepository(supabaseClient: client);

    final result = await repository.fetchBookingById('booking-1');

    expect(result.isError, isTrue);
    expect(result.error!.message, contains('network down'));
  });
}
