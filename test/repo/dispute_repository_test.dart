import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/disputeRepository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../test_utils/fake_supabase.dart';
import '../test_utils/mock_supabase.mocks.dart';

Map<String, dynamic> _disputeRow() => {
  'id': 'dispute-1',
  'booking_id': 'booking-1',
  'initiated_by': 'client-1',
  'against_user_id': 'pt-1',
  'reason': 'Session was cancelled without notice',
  'status': 'open',
  'created_at': '2026-12-08T09:00:00Z',
};

void main() {
  test('fetchDisputesByUser queries the live initiated_by column', () async {
    final rows = <Map<String, dynamic>>[_disputeRow()];
    final filter = FakePostgrestFilterBuilder<PostgrestList>(rows);
    final query = FakeSupabaseQueryBuilder(filter);
    final client = MockSupabaseClient();
    when(client.from('disputes')).thenAnswer((_) => query);

    final repository = DisputeRepository(supabaseClient: client);
    final result = await repository.fetchDisputesByUser('client-1');

    expect(result.isSuccess, isTrue);
    expect(result.data!.single.id, 'dispute-1');
    expect(result.data!.single.raisedBy, 'client-1');
    expect(query.selectedColumns, ['*, bookings(*)']);
    expect(filter.callsTo(#or), [
      ['initiated_by.eq.client-1,against_user_id.eq.client-1'],
    ]);
  });

  test('fetchDisputesByUser surfaces query failures', () async {
    final filter = FakePostgrestFilterBuilder<PostgrestList>.error(
      Exception('column disputes.raised_by does not exist'),
    );
    final query = FakeSupabaseQueryBuilder(filter);
    final client = MockSupabaseClient();
    when(client.from('disputes')).thenAnswer((_) => query);

    final repository = DisputeRepository(supabaseClient: client);
    final result = await repository.fetchDisputesByUser('client-1');

    expect(result.isError, isTrue);
    expect(result.error!.message, contains('raised_by'));
  });

  test('BookingRepository keeps forwarding dispute queries', () async {
    final rows = <Map<String, dynamic>>[_disputeRow()];
    final filter = FakePostgrestFilterBuilder<PostgrestList>(rows);
    final query = FakeSupabaseQueryBuilder(filter);
    final client = MockSupabaseClient();
    when(client.from('disputes')).thenAnswer((_) => query);

    final repository = BookingRepository(supabaseClient: client);
    final result = await repository.fetchDisputesByUser('client-1');

    expect(result.isSuccess, isTrue);
    expect(result.data!.single.id, 'dispute-1');
  });
}
