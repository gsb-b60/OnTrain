import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:ontrain/data/enum/bookingStatus.dart';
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

    final select = built.query.selectedColumns.single;
    expect(select, contains('profiles!pt_profiles_id_fkey'));
    expect(select, contains('profiles!bookings_client_id_fkey'));
  });

  test(
    'fetchBookingByPTID filters by trainer and maps client and PT',
    () async {
      final built = _buildRepository([_bookingRow()]);

      final result = await built.repository.fetchBookingByPTID('pt-1');

      expect(result.isSuccess, isTrue);
      expect(result.data, hasLength(1));
      expect(result.data!.single.pt?.fullName, 'Nguyễn Văn Hưng');
      expect(result.data!.single.client?.fullName, 'Test Client');
      expect(built.filter.callsTo(#eq), [
        ['pt_id', 'pt-1'],
      ]);
      expect(
        built.query.selectedColumns.single,
        contains('profiles!bookings_client_id_fkey'),
      );
    },
  );

  test('fetchBookingsByClientId filters by client and maps profiles', () async {
    final built = _buildRepository([_bookingRow()]);

    final result = await built.repository.fetchBookingsByClientId('client-1');

    expect(result.isSuccess, isTrue);
    expect(result.data!.single.client?.fullName, 'Test Client');
    expect(built.filter.callsTo(#eq), [
      ['client_id', 'client-1'],
    ]);
    expect(
      built.query.selectedColumns.single,
      contains('profiles!pt_profiles_id_fkey'),
    );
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

  test('cancelBookingWithFee calls the atomic cancellation RPC', () async {
    final client = MockSupabaseClient();
    when(
      client.rpc<Map<String, dynamic>>(
        'cancel_booking_with_fee',
        params: anyNamed('params'),
      ),
    ).thenAnswer(
      (_) => FakePostgrestFilterBuilder<Map<String, dynamic>>({
        ..._bookingRow(),
        'status': 'cancelled_by_client',
        'payment_status': 'refunded',
        'cancelled_by': 'client-1',
        'cancelled_at': '2026-12-08T10:00:00Z',
        'cancellation_reason': 'free_cancel',
        'cancellation_fee_cents': 0,
      }),
    );
    final repository = BookingRepository(supabaseClient: client);

    final result = await repository.cancelBookingWithFee(
      bookingId: 'booking-1',
      cancelledBy: 'client',
      reason: 'free_cancel',
    );

    expect(result.isSuccess, isTrue);
    expect(result.data!.status, BookingStatus.cancelledByClient);
    expect(result.data!.paymentStatus, 'refunded');
    expect(result.data!.cancelledBy, 'client-1');
    expect(result.data!.cancellationFeeCents, 0);

    final captured =
        verify(
              client.rpc<Map<String, dynamic>>(
                'cancel_booking_with_fee',
                params: captureAnyNamed('params'),
              ),
            ).captured.single
            as Map<String, dynamic>;
    expect(captured, {
      'p_booking_id': 'booking-1',
      'p_cancelled_by': 'client',
      'p_reason': 'free_cancel',
    });

    // The whole flow is one RPC call: no direct booking or payment writes.
    verifyNever(client.from('bookings'));
    verifyNever(client.from('payments'));
  });

  test('cancelBookingWithFee maps the RPC state guard', () async {
    final client = MockSupabaseClient();
    when(
      client.rpc<Map<String, dynamic>>(
        'cancel_booking_with_fee',
        params: anyNamed('params'),
      ),
    ).thenAnswer(
      (_) => FakePostgrestFilterBuilder<Map<String, dynamic>>.error(
        PostgrestException(
          message: 'booking cannot be cancelled from status completed',
        ),
      ),
    );
    final repository = BookingRepository(supabaseClient: client);

    final result = await repository.cancelBookingWithFee(
      bookingId: 'booking-1',
      cancelledBy: 'client',
    );

    expect(result.isError, isTrue);
    expect(result.error!.message, 'This booking can no longer be cancelled');
  });

  test('cancelBookingWithFee maps an authorization failure', () async {
    final client = MockSupabaseClient();
    when(
      client.rpc<Map<String, dynamic>>(
        'cancel_booking_with_fee',
        params: anyNamed('params'),
      ),
    ).thenAnswer(
      (_) => FakePostgrestFilterBuilder<Map<String, dynamic>>.error(
        PostgrestException(message: 'not allowed'),
      ),
    );
    final repository = BookingRepository(supabaseClient: client);

    final result = await repository.cancelBookingWithFee(
      bookingId: 'booking-1',
      cancelledBy: 'client',
    );

    expect(result.isError, isTrue);
    expect(result.error!.message, 'You are not allowed to cancel this booking');
  });
}
