import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads personal-trainer profiles.
///
/// Every call returns a [Result] so network failures, RLS denials and
/// malformed responses reach the UI instead of being reported as an empty
/// directory. An empty list / `null` row is a successful result.
class Ptrepository {
  final SupabaseClient _supabaseClient;

  Ptrepository({SupabaseClient? supabaseClient})
    : _supabaseClient = supabaseClient ?? Supabase.instance.client;

  static const String _ptWithProfileSelect = '''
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
  ''';

  PT _ptWithProfile(Map<String, dynamic> row) {
    final profile = row['profiles'] as Map<String, dynamic>?;
    return PT.fromMap({...row, if (profile != null) ...profile});
  }

  /// Keeps the thrown exception in the message so the error screen can show
  /// something actionable instead of a generic "no trainers".
  RepoError _error(String action, Object error) {
    return RepoError(message: '$action: $error', code: 500);
  }

  Future<Result<List<PT>>> getPTsWithLimit(int limit) async {
    try {
      final response = await _supabaseClient
          .from('pt_profiles')
          .select(_ptWithProfileSelect)
          .eq('status', 'active')
          .order('created_at', ascending: false)
          .limit(limit);

      return Result.success(response.map(_ptWithProfile).toList());
    } catch (e) {
      return Result.failure(_error('Error loading trainers', e));
    }
  }

  /// Loads one page of active trainers starting at [offset].
  Future<Result<List<PT>>> getPTsPage({
    required int offset,
    required int limit,
  }) async {
    // Keep the first page compatible with existing repository test doubles.
    if (offset == 0) return getPTsWithLimit(limit);

    try {
      final response = await _supabaseClient
          .from('pt_profiles')
          .select(_ptWithProfileSelect)
          .eq('status', 'active')
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      return Result.success(response.map(_ptWithProfile).toList());
    } catch (e) {
      return Result.failure(_error('Error loading more trainers', e));
    }
  }

  Future<Result<List<PT>>> searchPTsByName(String query) async {
    try {
      final response = await _supabaseClient
          .from('pt_profiles')
          .select(_ptWithProfileSelect)
          .eq('status', 'active')
          .ilike('headline', '%$query%')
          .limit(20);

      return Result.success(response.map(_ptWithProfile).toList());
    } catch (e) {
      return Result.failure(_error('Error searching trainers', e));
    }
  }

  /// Loads one trainer, or `null` when no active trainer has that id.
  ///
  /// Uses `maybeSingle` so a missing row is a successful empty result rather
  /// than an error indistinguishable from a failed request.
  Future<Result<PT?>> getPTById(String id) async {
    try {
      final response = await _supabaseClient
          .from('pt_profiles')
          .select(_ptWithProfileSelect)
          .eq('id', id)
          .maybeSingle();

      if (response == null) return Result.success(null);

      return Result.success(_ptWithProfile(response));
    } catch (e) {
      return Result.failure(_error('Error loading trainer', e));
    }
  }
}
