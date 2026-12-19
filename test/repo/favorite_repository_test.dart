import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:ontrain/repo/favoriteRepository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../test_utils/fake_supabase.dart';
import '../test_utils/mock_supabase.mocks.dart';

({
  FavoriteRepository repository,
  MockSupabaseClient client,
  FakeSupabaseQueryBuilder query,
  FakePostgrestFilterBuilder<PostgrestList> filter,
})
_buildRepository(List<Map<String, dynamic>> rows, {Object? error}) {
  final client = MockSupabaseClient();
  final filter = error == null
      ? FakePostgrestFilterBuilder<PostgrestList>(rows)
      : FakePostgrestFilterBuilder<PostgrestList>.error(error);
  final query = FakeSupabaseQueryBuilder(filter);
  when(client.from('favorites')).thenAnswer((_) => query);

  return (
    repository: FavoriteRepository(supabaseClient: client),
    client: client,
    query: query,
    filter: filter,
  );
}

void main() {
  group('fetchFavoritePtIds', () {
    test('returns the ids scoped to the signed-in client', () async {
      final built = _buildRepository([
        {'client_id': 'client-1', 'pt_id': 'pt-1'},
        {'client_id': 'client-1', 'pt_id': 'pt-2'},
      ]);

      final result = await built.repository.fetchFavoritePtIds('client-1');

      expect(result.isSuccess, isTrue);
      expect(result.data, {'pt-1', 'pt-2'});
      expect(built.query.selectedColumns, ['pt_id']);
      expect(built.filter.callsTo(#eq), [
        ['client_id', 'client-1'],
      ]);
    });

    test('returns an empty set when the client has no favourites', () async {
      final built = _buildRepository([]);

      final result = await built.repository.fetchFavoritePtIds('client-1');

      expect(result.isSuccess, isTrue);
      expect(result.data, isEmpty);
    });

    test('maps a PostgREST failure to a RepoError', () async {
      final built = _buildRepository([], error: Exception('permission denied'));

      final result = await built.repository.fetchFavoritePtIds('client-1');

      expect(result.isError, isTrue);
      expect(result.error!.message, contains('permission denied'));
    });
  });

  group('fetchFavoritePTs', () {
    Map<String, dynamic> favoriteRow({
      required String ptId,
      required String fullName,
      String headline = 'Strength coach',
      String? phone = '0901 234 567',
    }) {
      return {
        'client_id': 'client-1',
        'created_at': '2026-01-02T00:00:00Z',
        'pt_profiles': {
          'id': ptId,
          'headline': headline,
          'bio': 'Training with $fullName',
          'status': 'active',
          'avg_rating': 4.8,
          'total_reviews': 12,
          'created_at': '2026-01-01T00:00:00Z',
          'updated_at': '2026-01-01T00:00:00Z',
          'profiles': {
            'id': ptId,
            'email': '$ptId@ontrain.test',
            'full_name': fullName,
            'phone': phone,
            'is_verified': true,
          },
        },
      };
    }

    test(
      'returns joined trainer profiles scoped to the signed-in client',
      () async {
        final built = _buildRepository([
          favoriteRow(ptId: 'pt-1', fullName: 'Mai'),
          favoriteRow(ptId: 'pt-2', fullName: 'Hung', headline: 'Mobility'),
        ]);

        final result = await built.repository.fetchFavoritePTs('client-1');

        expect(result.isSuccess, isTrue);
        expect(result.data!.map((pt) => pt.id), ['pt-1', 'pt-2']);
        final mai = result.data!.first;
        expect(mai.fullName, 'Mai');
        expect(mai.headline, 'Strength coach');
        expect(mai.phone, '0901 234 567');
        expect(mai.avgRating, 4.8);
        expect(mai.totalReviews, 12);
        expect(mai.isFavorite, isTrue);
        expect(result.data!.last.headline, 'Mobility');

        final columns = built.query.selectedColumns.single;
        expect(columns, contains('pt_profiles!inner'));
        expect(columns, contains('profiles!pt_profiles_id_fkey'));
        expect(built.filter.callsTo(#eq), [
          ['client_id', 'client-1'],
        ]);
        final order = built.filter.invocations.singleWhere(
          (invocation) => invocation.memberName == #order,
        );
        expect(order.positionalArguments, ['created_at']);
        expect(order.namedArguments[#ascending], isFalse);
      },
    );

    test('skips rows whose trainer profile is missing', () async {
      final built = _buildRepository([
        {
          'client_id': 'client-1',
          'created_at': '2026-01-03T00:00:00Z',
          'pt_profiles': null,
        },
        favoriteRow(ptId: 'pt-1', fullName: 'Mai'),
      ]);

      final result = await built.repository.fetchFavoritePTs('client-1');

      expect(result.isSuccess, isTrue);
      expect(result.data!.map((pt) => pt.id), ['pt-1']);
    });

    test('returns an empty list when the client has no favourites', () async {
      final built = _buildRepository([]);

      final result = await built.repository.fetchFavoritePTs('client-1');

      expect(result.isSuccess, isTrue);
      expect(result.data, isEmpty);
    });

    test('maps a PostgREST failure to a RepoError', () async {
      final built = _buildRepository([], error: Exception('permission denied'));

      final result = await built.repository.fetchFavoritePTs('client-1');

      expect(result.isError, isTrue);
      expect(result.error!.message, contains('permission denied'));
    });
  });

  group('addFavorite', () {
    test('upserts idempotently on the client/pt pair', () async {
      final built = _buildRepository([]);

      final result = await built.repository.addFavorite(
        clientId: 'client-1',
        ptId: 'pt-1',
      );

      expect(result.isSuccess, isTrue);
      expect(built.query.upsertedRows, [
        {'client_id': 'client-1', 'pt_id': 'pt-1'},
      ]);
      expect(built.query.upsertOptions.single.onConflict, 'client_id,pt_id');
      expect(built.query.upsertOptions.single.ignoreDuplicates, isTrue);
    });

    test('reports a failed write instead of claiming success', () async {
      final built = _buildRepository([], error: Exception('network down'));

      final result = await built.repository.addFavorite(
        clientId: 'client-1',
        ptId: 'pt-1',
      );

      expect(result.isError, isTrue);
      expect(result.error!.message, contains('network down'));
    });
  });

  group('removeFavorite', () {
    test('deletes only the matching client/pt row', () async {
      final built = _buildRepository([]);

      final result = await built.repository.removeFavorite(
        clientId: 'client-1',
        ptId: 'pt-1',
      );

      expect(result.isSuccess, isTrue);
      expect(built.query.deleteCalls, hasLength(1));
      expect(built.filter.callsTo(#eq), [
        ['client_id', 'client-1'],
        ['pt_id', 'pt-1'],
      ]);
    });

    test('reports a failed delete instead of claiming success', () async {
      final built = _buildRepository([], error: Exception('offline'));

      final result = await built.repository.removeFavorite(
        clientId: 'client-1',
        ptId: 'pt-1',
      );

      expect(result.isError, isTrue);
      expect(result.error!.message, contains('offline'));
    });
  });
}
