import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Persists the trainers a client has favourited.
///
/// Favourites live in the `favorites` table (`client_id`, `pt_id`) and are
/// protected by the "Clients can manage own favorites" RLS policy, so every
/// call is scoped to the signed-in user.
class FavoriteRepository {
  final SupabaseClient _supabaseClient;

  FavoriteRepository({SupabaseClient? supabaseClient})
    : _supabaseClient = supabaseClient ?? Supabase.instance.client;

  static const String _favoritePTSelect = '''
    created_at,
    pt_profiles!inner (
      *,
      profiles!pt_profiles_id_fkey (
        id,
        email,
        full_name,
        avatar_url,
        phone,
        is_verified,
        gender,
        date_of_birth
      )
    )
  ''';

  /// The trainers [clientId] has favourited, newest favourite first.
  ///
  /// Joined with `pt_profiles` (inner join, so favorites of removed or
  /// non-active trainers are dropped by RLS) and the trainer's `profiles` row
  /// so a favourites screen can render trainers that are not on the first
  /// page of the PT list. Each returned [PT] is marked as favorited.
  Future<Result<List<PT>>> fetchFavoritePTs(String clientId) async {
    try {
      final response = await _supabaseClient
          .from('favorites')
          .select(_favoritePTSelect)
          .eq('client_id', clientId)
          .order('created_at', ascending: false);

      final trainers = <PT>[];
      for (final row in response) {
        final ptProfile = row['pt_profiles'] as Map<String, dynamic>?;
        if (ptProfile == null) continue;
        final profile = ptProfile['profiles'] as Map<String, dynamic>?;
        trainers.add(
          PT.fromMap({
            ...ptProfile,
            if (profile != null) ...profile,
            'isFavorite': true,
          }),
        );
      }
      return Result.success(trainers);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error loading favorites: $e', code: 500),
      );
    }
  }

  /// The ids of every trainer [clientId] has favourited.
  Future<Result<Set<String>>> fetchFavoritePtIds(String clientId) async {
    try {
      final response = await _supabaseClient
          .from('favorites')
          .select('pt_id')
          .eq('client_id', clientId);

      final ids = <String>{
        for (final row in response)
          if (row['pt_id'] is String) row['pt_id'] as String,
      };
      return Result.success(ids);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error loading favorites: $e', code: 500),
      );
    }
  }

  /// Saves a favourite.
  ///
  /// Uses an upsert so a duplicate tap (or a favourite created on another
  /// device) is a no-op instead of a unique-constraint error.
  Future<Result<void>> addFavorite({
    required String clientId,
    required String ptId,
  }) async {
    try {
      await _supabaseClient
          .from('favorites')
          .upsert(
            {'client_id': clientId, 'pt_id': ptId},
            onConflict: 'client_id,pt_id',
            ignoreDuplicates: true,
          );
      return Result.success(null);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error saving favorite: $e', code: 500),
      );
    }
  }

  /// Removes a favourite. Deleting a row that does not exist is a success.
  Future<Result<void>> removeFavorite({
    required String clientId,
    required String ptId,
  }) async {
    try {
      await _supabaseClient
          .from('favorites')
          .delete()
          .eq('client_id', clientId)
          .eq('pt_id', ptId);
      return Result.success(null);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error removing favorite: $e', code: 500),
      );
    }
  }
}
