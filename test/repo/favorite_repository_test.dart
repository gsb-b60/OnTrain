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
