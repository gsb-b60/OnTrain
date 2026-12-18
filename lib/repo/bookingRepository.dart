import 'package:ontrain/core/cancellation_policy.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/object/dispute.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/service_package.dart';
import 'package:ontrain/data/object/time_slot.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/data/enum/disputeStatus.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/disputeRepository.dart';
import 'package:ontrain/repo/scheduleRepository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Booking lifecycle data access.
///
/// Scheduling and dispute queries were split into [ScheduleRepository] and
/// [DisputeRepository]; the methods below stay as a thin facade so existing
/// callers and test doubles keep the same API.
class BookingRepository {
  BookingRepository({SupabaseClient? supabaseClient})
    : this._(supabaseClient ?? Supabase.instance.client);

  BookingRepository._(SupabaseClient supabaseClient)
    : _supabaseClient = supabaseClient,
      _scheduleRepository = ScheduleRepository(supabaseClient: supabaseClient),
      _disputeRepository = DisputeRepository(supabaseClient: supabaseClient);

  final SupabaseClient _supabaseClient;
  final ScheduleRepository _scheduleRepository;
  final DisputeRepository _disputeRepository;

  /// Columns needed to build a [Booking] with its PT and client profiles.
  ///
  /// Both `pt_profiles` and `bookings` reference `profiles` twice (`id` and
  /// `reviewed_by`; `client_id` and `cancelled_by`), so the embeds name their
  /// foreign keys. Without the hints PostgREST rejects the query as ambiguous.
  static const String _bookingWithProfilesSelect = '''
    *,
    pt_profiles!inner (
      *,
      profiles!pt_profiles_id_fkey (
        id,
        email,
        full_name,
        avatar_url,
        phone,
        is_verified
      )
    ),
    profiles!bookings_client_id_fkey (
      id,
      email,
      full_name,
      avatar_url,
      phone,
      is_verified
    )
  ''';

  Booking _bookingWithProfiles(Map<String, dynamic> row) {
    final ptProfile = row['pt_profiles'] as Map<String, dynamic>?;
    final clientProfile = row['profiles'] as Map<String, dynamic>?;
    final pt = ptProfile != null && ptProfile['profiles'] != null
        ? PT.fromMap({
            ...ptProfile,
            ...ptProfile['profiles'] as Map<String, dynamic>,
          })
        : null;
    final client = clientProfile != null
        ? UserData.fromMap(clientProfile)
        : null;
    return Booking.fromMap({
      ...row,
      if (pt != null) 'PT': pt.toMap(),
      if (client != null) 'client': client.toMap(),
    });
  }

  Future<Result<List<Booking>>> fetchBookingByPTID(String ptId) async {
    try {
      final response = await _supabaseClient
          .from('bookings')
          .select(_bookingWithProfilesSelect)
          .eq('pt_id', ptId);

      return Result.success(response.map(_bookingWithProfiles).toList());
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error fetching bookings: $e', code: 500),
      );
    }
  }

  Future<Result<List<Booking>>> fetchBookingsByClientId(String clientId) async {
    try {
      final response = await _supabaseClient
          .from('bookings')
          .select(_bookingWithProfilesSelect)
          .eq('client_id', clientId);

      return Result.success(response.map(_bookingWithProfiles).toList());
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error fetching bookings: $e', code: 500),
      );
    }
  }

  /// Loads one booking by id, or `null` when it no longer exists.
  ///
  /// Used by notification deep links, which only carry a booking id and may
  /// arrive before the Sessions tab has populated the booking controller.
  Future<Result<Booking?>> fetchBookingById(String bookingId) async {
    try {
      final response = await _supabaseClient
          .from('bookings')
          .select(_bookingWithProfilesSelect)
          .eq('id', bookingId)
          .maybeSingle();

      if (response == null) {
        return Result.success(null);
      }

      return Result.success(_bookingWithProfiles(response));
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error fetching booking: $e', code: 500),
      );
    }
  }

  Future<Result<Booking>> createBooking(Booking booking) async {
    try {
      // Use the RPC for atomic booking creation
      final bookingId = await _supabaseClient.rpc(
        'create_booking',
        params: {
          'p_slot_id': booking
              .servicePackageId, // Note: servicePackageId is actually the time_slot id
          'p_price_cents': booking.priceCents,
          'p_platform_commission_percent': booking.platformCommissionPercent,
          'p_platform_commission_fixed_cents':
              booking.platformCommissionFixedCents,
          'p_pt_earnings_cents': booking.ptEarningsCents,
        },
      );

      final response = await _supabaseClient
          .from('bookings')
          .select(_bookingWithProfilesSelect)
          .eq('id', bookingId)
          .single();

      return Result.success(_bookingWithProfiles(response));
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error creating booking: $e', code: 500),
      );
    }
  }

  Future<Result<void>> updateBooking(Booking booking) async {
    try {
      await _supabaseClient
          .from('bookings')
          .update(booking.toMap())
          .eq('id', booking.id!);
      return Result.success(null);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error updating booking: $e', code: 500),
      );
    }
  }

  Future<Result<List<ServicePackage>>> fetchServicePackages(String ptId) {
    return _scheduleRepository.fetchServicePackages(ptId);
  }

  Future<Result<List<TimeSlot>>> fetchAvailableSlots({
    required String ptId,
    DateTime? from,
    DateTime? to,
  }) {
    return _scheduleRepository.fetchAvailableSlots(
      ptId: ptId,
      from: from,
      to: to,
    );
  }

  Future<Result<List<TimeSlot>>> fetchSlotsForDate({
    required String ptId,
    required DateTime date,
  }) {
    return _scheduleRepository.fetchSlotsForDate(ptId: ptId, date: date);
  }

  Future<Result<void>> updateBookingStatus(
    String bookingId,
    String status,
  ) async {
    try {
      await _supabaseClient
          .from('bookings')
          .update({'status': status})
          .eq('id', bookingId);
      return Result.success(null);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error updating booking status: $e', code: 500),
      );
    }
  }

  Future<Result<void>> cancelBooking({
    required String bookingId,
    required String cancelledBy,
    String? reason,
  }) async {
    try {
      final now = DateTime.now().toIso8601String();
      await _supabaseClient
          .from('bookings')
          .update({
            'status': 'cancelled_by_$cancelledBy',
            'cancelled_by': cancelledBy,
            'cancelled_at': now,
            'cancellation_reason': reason,
          })
          .eq('id', bookingId);
      return Result.success(null);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error cancelling booking: $e', code: 500),
      );
    }
  }

  Future<Result<void>> markNoShow({
    required String bookingId,
    required String noShowBy,
  }) async {
    try {
      final status = noShowBy == 'client' ? 'no_show_client' : 'no_show_pt';
      await _supabaseClient
          .from('bookings')
          .update({'status': status, 'no_show_by': noShowBy})
          .eq('id', bookingId);
      return Result.success(null);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error marking no-show: $e', code: 500),
      );
    }
  }

  /// Cancels a booking and writes the fee fields plus the refund ledger row in
  /// a single database transaction.
  ///
  /// Fee calculation lives in the `cancel_booking_with_fee` RPC so the client
  /// cannot drift from the server or leave a half-written refund behind.
  Future<Result<Booking>> cancelBookingWithFee({
    required String bookingId,
    required String cancelledBy, // 'client' | 'pt' | 'admin'
    String? reason,
  }) async {
    try {
      final response = await _supabaseClient.rpc<Map<String, dynamic>>(
        'cancel_booking_with_fee',
        params: {
          'p_booking_id': bookingId,
          'p_cancelled_by': cancelledBy,
          'p_reason': reason,
        },
      );

      return Result.success(Booking.fromMap(response));
    } catch (e) {
      return Result.failure(
        RepoError(message: _cancellationErrorMessage(e), code: 500),
      );
    }
  }

  String _cancellationErrorMessage(Object error) {
    final message = error.toString();
    if (message.contains('not authenticated')) {
      return 'Login required to cancel a booking';
    }
    if (message.contains('booking not found')) {
      return 'Booking not found';
    }
    if (message.contains('not allowed')) {
      return 'You are not allowed to cancel this booking';
    }
    if (message.contains('cannot be cancelled')) {
      return 'This booking can no longer be cancelled';
    }
    return 'Error cancelling booking: $error';
  }

  Future<Result<void>> markNoShowWithFee({
    required String bookingId,
    required String noShowBy, // 'client' | 'pt'
    required CancellationPolicy policy,
  }) async {
    try {
      final bookingResponse = await _supabaseClient
          .from('bookings')
          .select()
          .eq('id', bookingId)
          .single();

      final booking = Booking.fromMap(bookingResponse);
      final now = DateTime.now();

      // No-show fee = 100% of price
      final (feeCents, reasonCode) = policy.calculateFee(
        priceCents: booking.priceCents,
        sessionStart: booking.startAt,
        cancelledAt: now,
        cancelledBy: noShowBy,
        isNoShow: true,
      );

      final status = noShowBy == 'client' ? 'no_show_client' : 'no_show_pt';
      await _supabaseClient
          .from('bookings')
          .update({
            'status': status,
            'no_show_by': noShowBy,
            'cancellation_fee_cents': feeCents,
            'cancellation_reason': reasonCode,
            'payment_status': 'no_refund',
          })
          .eq('id', bookingId);

      return Result.success(null);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error marking no-show: $e', code: 500),
      );
    }
  }

  Future<Result<Dispute>> createDispute({
    required String bookingId,
    required String raisedBy,
    required String againstUserId,
    required String reason,
  }) {
    return _disputeRepository.createDispute(
      bookingId: bookingId,
      raisedBy: raisedBy,
      againstUserId: againstUserId,
      reason: reason,
    );
  }

  Future<Result<List<Dispute>>> fetchDisputesByUser(String userId) {
    return _disputeRepository.fetchDisputesByUser(userId);
  }

  Future<Result<void>> resolveDispute({
    required String disputeId,
    required DisputeStatus resolution,
    String? resolutionNotes,
    String? resolvedBy,
  }) {
    return _disputeRepository.resolveDispute(
      disputeId: disputeId,
      resolution: resolution,
      resolutionNotes: resolutionNotes,
      resolvedBy: resolvedBy,
    );
  }

  Future<Result<void>> fetchCancellationPolicy() async {
    // This can be used to fetch policy from platform_settings if needed
    // For now, the controller passes it directly
    return Result.success(null);
  }
}
