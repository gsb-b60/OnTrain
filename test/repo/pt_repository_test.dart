import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:ontrain/repo/ptRepository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../test_utils/fake_supabase.dart';
import '../test_utils/mock_supabase.mocks.dart';

Map<String, dynamic> _ptRow() => {
  'id': 'pt-1',
  'headline': 'Strength coach',
  'bio': 'Strength and conditioning',
  'years_experience': 8,
  'status': 'active',
  'slug': 'hung-pt',
  'created_at': '2026-01-01T00:00:00Z',
  'updated_at': '2026-01-01T00:00:00Z',
  'profiles': {
    'id': 'pt-1',
    'email': 'hung.pt@test.com',
    'full_name': 'Nguyen Van Hung',
    'phone': '0901 234 567',
    'is_verified': true,
    'gender': 'male',
    'date_of_birth': '1990-03-12',
  },
};

({
  Ptrepository repository,
  MockSupabaseClient client,
  FakeSupabaseQueryBuilder query,
  FakePostgrestFilterBuilder<PostgrestList> filter,
})
_buildRepository(List<Map<String, dynamic>> rows) {
  final client = MockSupabaseClient();
  final filter = FakePostgrestFilterBuilder<PostgrestList>(rows);
  final query = FakeSupabaseQueryBuilder(filter);
  when(client.from('pt_profiles')).thenAnswer((_) => query);

  return (
    repository: Ptrepository(supabaseClient: client),
    client: client,
    query: query,
    filter: filter,
  );
}

void main() {
  group('getPTsWithLimit', () {
    test('maps the joined profile fields', () async {
      final built = _buildRepository([_ptRow()]);

      final result = await built.repository.getPTsWithLimit(20);

      expect(result.isSuccess, isTrue);
      final trainer = result.data!.single;
      expect(trainer.id, 'pt-1');
      expect(trainer.fullName, 'Nguyen Van Hung');
      expect(trainer.email, 'hung.pt@test.com');
      expect(trainer.phone, '0901 234 567');
      expect(trainer.gender, 'male');
      expect(trainer.yearsExperience, 8);
      expect(built.filter.callsTo(#eq), [
        ['status', 'active'],
      ]);
      expect(built.filter.callsTo(#limit), [
        [20],
      ]);
    });

    test('returns an empty success when there are no trainers', () async {
      final built = _buildRepository([]);

      final result = await built.repository.getPTsWithLimit(20);

      expect(result.isSuccess, isTrue);
      expect(result.data, isEmpty);
    });

    test(
      'surfaces query failures instead of returning an empty list',
      () async {
        final client = MockSupabaseClient();
        final filter = FakePostgrestFilterBuilder<PostgrestList>.error(
          Exception('network down'),
        );
        final query = FakeSupabaseQueryBuilder(filter);
        when(client.from('pt_profiles')).thenAnswer((_) => query);
        final repository = Ptrepository(supabaseClient: client);

        final result = await repository.getPTsWithLimit(20);

        expect(result.isError, isTrue);
        expect(result.data, isNull);
        expect(result.error!.message, contains('Error loading trainers'));
        expect(result.error!.message, contains('network down'));
      },
    );
  });

  group('searchPTsByName', () {
    test('matches headlines and keeps the active-status filter', () async {
      final built = _buildRepository([_ptRow()]);

      final result = await built.repository.searchPTsByName('strength');

      expect(result.isSuccess, isTrue);
      expect(result.data!.single.fullName, 'Nguyen Van Hung');
      expect(built.filter.callsTo(#eq), [
        ['status', 'active'],
      ]);
      expect(built.filter.callsTo(#ilike), [
        ['headline', '%strength%'],
      ]);
    });

    test('surfaces query failures', () async {
      final client = MockSupabaseClient();
      final filter = FakePostgrestFilterBuilder<PostgrestList>.error(
        Exception('permission denied'),
      );
      final query = FakeSupabaseQueryBuilder(filter);
      when(client.from('pt_profiles')).thenAnswer((_) => query);
      final repository = Ptrepository(supabaseClient: client);

      final result = await repository.searchPTsByName('strength');

      expect(result.isError, isTrue);
      expect(result.error!.message, contains('Error searching trainers'));
      expect(result.error!.message, contains('permission denied'));
    });
  });

  group('getPTById', () {
    test('maps the trainer and uses maybeSingle', () async {
      final built = _buildRepository([_ptRow()]);

      final result = await built.repository.getPTById('pt-1');

      expect(result.isSuccess, isTrue);
      expect(result.data!.fullName, 'Nguyen Van Hung');
      expect(built.filter.callsTo(#eq), [
        ['id', 'pt-1'],
      ]);
      expect(built.filter.callsTo(#maybeSingle), hasLength(1));
    });

    test('treats a missing trainer as a null success', () async {
      final built = _buildRepository([]);

      final result = await built.repository.getPTById('pt-404');

      expect(result.isSuccess, isTrue);
      expect(result.data, isNull);
    });

    test('surfaces query failures instead of returning null', () async {
      final client = MockSupabaseClient();
      final filter = FakePostgrestFilterBuilder<PostgrestList>.error(
        Exception('timeout'),
      );
      final query = FakeSupabaseQueryBuilder(filter);
      when(client.from('pt_profiles')).thenAnswer((_) => query);
      final repository = Ptrepository(supabaseClient: client);

      final result = await repository.getPTById('pt-1');

      expect(result.isError, isTrue);
      expect(result.data, isNull);
      expect(result.error!.message, contains('Error loading trainer'));
      expect(result.error!.message, contains('timeout'));
    });
  });
}
