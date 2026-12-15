import 'package:ontrain/data/object/service_package.dart';
import 'package:ontrain/data/object/time_slot.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads the PT scheduling catalogue: active service packages and bookable
/// time slots.
class ScheduleRepository {
  final SupabaseClient _supabaseClient;

  ScheduleRepository({SupabaseClient? supabaseClient})
    : _supabaseClient = supabaseClient ?? Supabase.instance.client;

  Future<Result<List<ServicePackage>>> fetchServicePackages(String ptId) async {
    try {
      final response = await _supabaseClient
          .from('service_packages')
          .select()
          .eq('pt_id', ptId)
          .eq('is_active', true);

      final packages = response.map((e) => ServicePackage.fromMap(e)).toList();

      return Result.success(packages);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error fetching service packages: $e', code: 500),
      );
    }
  }

  Future<Result<List<TimeSlot>>> fetchAvailableSlots({
    required String ptId,
    DateTime? from,
    DateTime? to,
  }) async {
    try {
      dynamic query = _supabaseClient
          .from('time_slots')
          .select('*, service_packages(*)')
          .eq('pt_id', ptId)
          .eq('is_available', true)
          .eq('is_booked', false);

      if (from != null) {
        query = query.gte('start_at', from.toIso8601String());
      }
      if (to != null) {
        query = query.lte('start_at', to.toIso8601String());
      }

      query = query.order('start_at');

      final response = await query;

      final slots = (response as List<dynamic>)
          .map((e) => TimeSlot.fromMap(e as Map<String, dynamic>))
          .toList();

      return Result.success(slots);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error fetching available slots: $e', code: 500),
      );
    }
  }

  Future<Result<List<TimeSlot>>> fetchSlotsForDate({
    required String ptId,
    required DateTime date,
  }) async {
    final startOfDay = DateTime(date.year, date.month, date.day, 0, 0, 0);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return fetchAvailableSlots(ptId: ptId, from: startOfDay, to: endOfDay);
  }
}
