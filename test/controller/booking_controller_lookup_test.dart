import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/calendarController.dart';
import 'package:ontrain/controller/paymentController.dart';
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

Booking _booking({String id = 'booking-1'}) {
  return Booking(
    id: id,
    startAt: DateTime(2026, 12, 8, 18),
    endAt: DateTime(2026, 12, 8, 19, 30),
    clientId: 'client-1',
    ptId: 'pt-1',
    priceCents: 500000,
    platformCommissionPercent: 15,
    platformCommissionFixedCents: 0,
    ptEarningsCents: 425000,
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
}
