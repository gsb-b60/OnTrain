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
