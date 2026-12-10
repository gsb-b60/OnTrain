import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/calendarController.dart';
import 'package:ontrain/controller/paymentController.dart';
import 'package:ontrain/data/enum/bookingStatus.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';

import '../test_utils/mock_supabase.mocks.dart';

class _FakeBookingRepository extends BookingRepository {
  _FakeBookingRepository({
    this.cachedClientBookings = const [],
    this.fetchedBooking,
    this.failFetch = false,
  }) : super(supabaseClient: MockSupabaseClient());

  final List<Booking> cachedClientBookings;
  final Booking? fetchedBooking;
  final bool failFetch;
  int fetchByIdCalls = 0;
  String? lastRequestedId;

  @override
  Future<Result<List<Booking>>> fetchBookingsByClientId(String clientId) async {
    return Result.success(List.of(cachedClientBookings));
  }

  @override
  Future<Result<Booking?>> fetchBookingById(String bookingId) async {
    fetchByIdCalls++;
    lastRequestedId = bookingId;
    if (failFetch) {
      return Result.failure(RepoError(message: 'network down', code: 500));
    }
    return Result.success(fetchedBooking);
  }
}

Booking _booking({
  String id = 'booking-1',
  BookingStatus status = BookingStatus.confirmed,
  DateTime? startAt,
}) {
  final start = startAt ?? DateTime(2026, 12, 8, 18);
  return Booking(
    id: id,
    startAt: start,
    endAt: start.add(const Duration(hours: 1, minutes: 30)),
    clientId: 'client-1',
    ptId: 'pt-1',
    priceCents: 500000,
    platformCommissionPercent: 15,
    platformCommissionFixedCents: 0,
    ptEarningsCents: 425000,
    status: status,
  );
}

Bookingcontroller _buildController(_FakeBookingRepository repository) {
  final client = MockSupabaseClient();
  final auth = AuthController(
    repo: Authrepo(supabaseClient: client),
    supabaseClient: client,
  );
  return Bookingcontroller(
    repository: repository,
    authController: auth,
    calendarController: Calendarcontroller(),
    paymentController: Paymentcontroller(
      repository: PaymentRepository(supabaseClient: client),
      authController: auth,
    ),
  );
}

void main() {
  test(
    'findBookingById returns an already-loaded booking without a query',
    () async {
      final booking = _booking();
      final repository = _FakeBookingRepository(
        cachedClientBookings: [booking],
      );
      final controller = _buildController(repository);
      await controller.fetchBookingsForClient('client-1');

      final found = await controller.findBookingById('booking-1');

      expect(found?.id, 'booking-1');
      expect(repository.fetchByIdCalls, 0);
    },
  );

  test(
    'findBookingById falls back to the backend for an unloaded id',
    () async {
      final booking = _booking();
      final repository = _FakeBookingRepository(fetchedBooking: booking);
      final controller = _buildController(repository);

      final found = await controller.findBookingById('booking-1');

      expect(found?.id, 'booking-1');
      expect(repository.fetchByIdCalls, 1);
      expect(repository.lastRequestedId, 'booking-1');
    },
  );

  test('findBookingById returns null for a deleted booking', () async {
    final repository = _FakeBookingRepository();
    final controller = _buildController(repository);

    final found = await controller.findBookingById('booking-404');

    expect(found, isNull);
    expect(repository.fetchByIdCalls, 1);
  });

  test(
    'findBookingById does not put the controller into an error state',
    () async {
      final repository = _FakeBookingRepository(failFetch: true);
      final controller = _buildController(repository);
      await controller.fetchBookingsForClient('client-1');
      expect(controller.state, ViewState.success);

      final found = await controller.findBookingById('booking-1');

      expect(found, isNull);
      expect(controller.state, ViewState.success);
      expect(controller.error, isNull);
    },
  );

  group('session tab filters', () {
    Future<Bookingcontroller> load(List<Booking> bookings) async {
      final controller = _buildController(
        _FakeBookingRepository(cachedClientBookings: bookings),
      );
      await controller.fetchBookingsForClient('client-1');
      return controller;
    }

    test('upcoming keeps future confirmed and in-progress bookings', () async {
      final now = DateTime.now();
      final controller = await load([
        _booking(
          id: 'confirmed',
          status: BookingStatus.confirmed,
          startAt: now.add(const Duration(days: 1)),
        ),
        _booking(
          id: 'in-progress',
          status: BookingStatus.inProgress,
          startAt: now.add(const Duration(hours: 2)),
        ),
        _booking(
          id: 'completed',
          status: BookingStatus.completed,
          startAt: now.subtract(const Duration(days: 1)),
        ),
        _booking(
          id: 'past-confirmed',
          status: BookingStatus.confirmed,
          startAt: now.subtract(const Duration(hours: 1)),
        ),
      ]);

      expect(controller.upcoming.map((b) => b.id), [
        'confirmed',
        'in-progress',
      ]);
    });

    test('completed keeps only completed bookings', () async {
      final now = DateTime.now();
      final controller = await load([
        _booking(
          id: 'completed',
          status: BookingStatus.completed,
          startAt: now.subtract(const Duration(days: 1)),
        ),
        _booking(
          id: 'confirmed',
          status: BookingStatus.confirmed,
          startAt: now.add(const Duration(days: 1)),
        ),
      ]);

      expect(controller.completed.map((b) => b.id), ['completed']);
    });

    test('cancelled keeps both cancellation sides', () async {
      final controller = await load([
        _booking(id: 'by-client', status: BookingStatus.cancelledByClient),
        _booking(id: 'by-pt', status: BookingStatus.cancelledByPt),
        _booking(id: 'confirmed', status: BookingStatus.confirmed),
      ]);

      expect(controller.cancelled.map((b) => b.id), ['by-client', 'by-pt']);
    });

    test('noShow keeps both no-show sides', () async {
      final controller = await load([
        _booking(id: 'client', status: BookingStatus.noShowClient),
        _booking(id: 'pt', status: BookingStatus.noShowPt),
        _booking(id: 'confirmed', status: BookingStatus.confirmed),
      ]);

      expect(controller.noShow.map((b) => b.id), ['client', 'pt']);
    });

    test('disputed keeps only disputed bookings', () async {
      final controller = await load([
        _booking(id: 'disputed', status: BookingStatus.disputed),
        _booking(id: 'confirmed', status: BookingStatus.confirmed),
      ]);

      expect(controller.disputed.map((b) => b.id), ['disputed']);
    });
  });
}
