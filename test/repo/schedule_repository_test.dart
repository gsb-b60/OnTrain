import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/scheduleRepository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../test_utils/fake_supabase.dart';
import '../test_utils/mock_supabase.mocks.dart';

Map<String, dynamic> _packageRow({
  String id = 'pkg-1',
  String ptId = 'pt-1',
  bool isActive = true,
}) => {
  'id': id,
  'pt_id': ptId,
  'name': 'Strength',
  'price_cents': 350000,
  'duration_minutes': 60,
  'is_active': isActive,
};

Map<String, dynamic> _slotRow() => {
  'id': 'slot-1',
  'pt_id': 'pt-1',
  'service_package_id': 'pkg-1',
  'start_at': '2026-12-08T09:00:00Z',
  'end_at': '2026-12-08T10:00:00Z',
  'timezone': 'Asia/Ho_Chi_Minh',
  'is_available': true,
  'is_booked': false,
  'service_packages': _packageRow(),
};

void main() {
  test('fetchServicePackages keeps the PT and active filters', () async {
    final rows = <Map<String, dynamic>>[
      _packageRow(),
      _packageRow(id: 'pkg-other', ptId: 'pt-2'),
      _packageRow(id: 'pkg-inactive', isActive: false),
    ];
    final filter = FakePostgrestFilterBuilder<PostgrestList>(rows);
    final query = FakeSupabaseQueryBuilder(filter);
    final client = MockSupabaseClient();
    when(client.from('service_packages')).thenAnswer((_) => query);

    final repository = ScheduleRepository(supabaseClient: client);
    final result = await repository.fetchServicePackages('pt-1');

    expect(result.isSuccess, isTrue);
    expect(result.data!.map((package) => package.id), ['pkg-1']);
    expect(query.selectedColumns, ['*']);
    expect(filter.callsTo(#eq), [
      ['pt_id', 'pt-1'],
      ['is_active', true],
    ]);
  });

  test('fetchSlotsForDate bounds the query to the selected day', () async {
    final filter = FakePostgrestFilterBuilder<PostgrestList>([_slotRow()]);
    final query = FakeSupabaseQueryBuilder(filter);
    final client = MockSupabaseClient();
    when(client.from('time_slots')).thenAnswer((_) => query);

    final repository = ScheduleRepository(supabaseClient: client);
    final date = DateTime(2026, 12, 8);
    final result = await repository.fetchSlotsForDate(ptId: 'pt-1', date: date);

    expect(result.isSuccess, isTrue, reason: result.error?.message);
    expect(result.data!.single.id, 'slot-1');
    expect(result.data!.single.servicePackage?.name, 'Strength');
    expect(query.selectedColumns, ['*, service_packages(*)']);
    expect(filter.callsTo(#eq), [
      ['pt_id', 'pt-1'],
      ['is_available', true],
      ['is_booked', false],
    ]);
    expect(filter.callsTo(#gte), [
      ['start_at', DateTime(2026, 12, 8).toIso8601String()],
    ]);
    expect(filter.callsTo(#lte), [
      ['start_at', DateTime(2026, 12, 9).toIso8601String()],
    ]);
    expect(filter.callsTo(#order), [
      ['start_at'],
    ]);
  });

  test('BookingRepository keeps forwarding schedule queries', () async {
    final filter = FakePostgrestFilterBuilder<PostgrestList>([_slotRow()]);
    final query = FakeSupabaseQueryBuilder(filter);
    final client = MockSupabaseClient();
    when(client.from('time_slots')).thenAnswer((_) => query);

    final repository = BookingRepository(supabaseClient: client);
    final result = await repository.fetchSlotsForDate(
      ptId: 'pt-1',
      date: DateTime(2026, 12, 8),
    );

    expect(result.isSuccess, isTrue, reason: result.error?.message);
    expect(result.data!.single.id, 'slot-1');
  });

  test('fetchAvailableSlots surfaces query failures', () async {
    final filter = FakePostgrestFilterBuilder<PostgrestList>.error(
      Exception('network down'),
    );
    final query = FakeSupabaseQueryBuilder(filter);
    final client = MockSupabaseClient();
    when(client.from('time_slots')).thenAnswer((_) => query);

    final repository = ScheduleRepository(supabaseClient: client);
    final result = await repository.fetchSlotsForDate(
      ptId: 'pt-1',
      date: DateTime(2026, 12, 8),
    );

    expect(result.isError, isTrue);
    expect(result.error!.message, contains('network down'));
  });
}
