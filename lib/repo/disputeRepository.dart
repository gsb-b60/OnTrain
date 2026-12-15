import 'package:ontrain/data/enum/disputeStatus.dart';
import 'package:ontrain/data/object/dispute.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Persists booking disputes and their resolutions.
class DisputeRepository {
  final SupabaseClient _supabaseClient;

  DisputeRepository({SupabaseClient? supabaseClient})
    : _supabaseClient = supabaseClient ?? Supabase.instance.client;

  Future<Result<Dispute>> createDispute({
    required String bookingId,
    required String raisedBy,
    required String againstUserId,
    required String reason,
  }) async {
    try {
      final response = await _supabaseClient
          .from('disputes')
          .insert({
            'booking_id': bookingId,
            'initiated_by': raisedBy,
            'against_user_id': againstUserId,
            'reason': reason,
            'status': 'open',
          })
          .select()
          .single();

      // Also update booking status to disputed
      await _supabaseClient
          .from('bookings')
          .update({'status': 'disputed'})
          .eq('id', bookingId);

      return Result.success(Dispute.fromMap(response));
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error creating dispute: $e', code: 500),
      );
    }
  }

  Future<Result<List<Dispute>>> fetchDisputesByUser(String userId) async {
    try {
      final response = await _supabaseClient
          .from('disputes')
          .select('*, bookings(*)')
          .or('initiated_by.eq.$userId,against_user_id.eq.$userId')
          .order('created_at', ascending: false);

      final disputes = response.map((e) => Dispute.fromMap(e)).toList();
      return Result.success(disputes);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error fetching disputes: $e', code: 500),
      );
    }
  }

  Future<Result<void>> resolveDispute({
    required String disputeId,
    required DisputeStatus resolution,
    String? resolutionNotes,
    String? resolvedBy,
  }) async {
    try {
      final updateData = {
        'status': resolution.dbValue,
        'resolved_at': DateTime.now().toIso8601String(),
      };
      if (resolutionNotes != null) {
        updateData['resolution_notes'] = resolutionNotes;
      }
      if (resolvedBy != null) {
        updateData['resolved_by'] = resolvedBy;
      }

      await _supabaseClient
          .from('disputes')
          .update(updateData)
          .eq('id', disputeId);

      return Result.success(null);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error resolving dispute: $e', code: 500),
      );
    }
  }
}
