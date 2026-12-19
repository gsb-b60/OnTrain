import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/calendarController.dart';
import 'package:ontrain/controller/paymentController.dart';
import 'package:ontrain/core/cancellation_policy.dart';
import 'package:ontrain/data/enum/bookingStatus.dart';
import 'package:ontrain/data/enum/cancelReason.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/object/dispute.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';

import '../test_utils/mock_supabase.mocks.dart';

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo(this.user) : super(supabaseClient: MockSupabaseClient());

  final UserData user;

  @override
  Future<Result<UserData>> getCurrentUser() async => Result.success(user);
}

class _FakeBookingRepository extends BookingRepository {
  _FakeBookingRepository({
    this.clientBookings = const [],
    this.ptBookings = const [],
  }) : super(supabaseClient: MockSupabaseClient());

  final List<Booking> clientBookings;
  final List<Booking> ptBookings;
  final List<String> clientFetchIds = [];
  final List<String> ptFetchIds = [];
  final List<({String bookingId, String cancelledBy})> cancelCalls = [];
  final List<String> noShowCalls = [];
  final List<({String raisedBy, String againstUserId})> disputeCalls = [];

  @override
  Future<Result<List<Booking>>> fetchBookingsByClientId(String clientId) async {
    clientFetchIds.add(clientId);
    return Result.success(List.of(clientBookings));
  }

  @override
  Future<Result<List<Booking>>> fetchBookingByPTID(String ptId) async {
    ptFetchIds.add(ptId);
    return Result.success(List.of(ptBookings));
  }

  @override
  Future<Result<Booking>> cancelBookingWithFee({
    required String bookingId,
    required String cancelledBy,
    String? reason,
  }) async {
    cancelCalls.add((bookingId: bookingId, cancelledBy: cancelledBy));
    return Result.success(_booking(id: bookingId));
  }

  @override
  Future<Result<void>> markNoShowWithFee({
    required String bookingId,
    required String noShowBy,
    required CancellationPolicy policy,
  }) async {
    noShowCalls.add(noShowBy);
    return Result.success(null);
  }

  @override
  Future<Result<Dispute>> createDispute({
    required String bookingId,
    required String raisedBy,
    required String againstUserId,
    required String reason,
  }) async {
    disputeCalls.add((raisedBy: raisedBy, againstUserId: againstUserId));
    return Result.success(
      Dispute(
        bookingId: bookingId,
        raisedBy: raisedBy,
        againstUserId: againstUserId,
        reason: reason,
      ),
    );
  }
}

class _FailOnceBookingRepository extends _FakeBookingRepository {
  _FailOnceBookingRepository({super.clientBookings});

  bool _failed = false;

  @override
  Future<Result<List<Booking>>> fetchBookingsByClientId(String clientId) async {
    if (!_failed) {
      _failed = true;
      clientFetchIds.add(clientId);
      return Result.failure(RepoError(message: 'offline', code: 503));
    }
    return super.fetchBookingsByClientId(clientId);
  }
}

UserData _user(UserRole role) {
  return UserData(
    id: role == UserRole.pt ? 'pt-1' : 'client-1',
    email: '${role.dbValue}@test.com',
    fullName: role == UserRole.pt ? 'Test PT' : 'Test Client',
    role: role,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );
}

Booking _booking({
  String id = 'booking-1',
  BookingStatus status = BookingStatus.confirmed,
  DateTime? startAt,
}) {
  final start = startAt ?? DateTime.now().add(const Duration(days: 1));
  return Booking(
    id: id,
    startAt: start,
    endAt: start.add(const Duration(hours: 1)),
    clientId: 'client-1',
    ptId: 'pt-1',
    priceCents: 500000,
    platformCommissionPercent: 15,
    platformCommissionFixedCents: 0,
    ptEarningsCents: 425000,
    status: status,
  );
}

Bookingcontroller _buildController(
  _FakeBookingRepository repository, {
  UserRole? role,
}) {
  final client = MockSupabaseClient();
  final auth = AuthController(
    repo: _FakeAuthrepo(_user(role ?? UserRole.client)),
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

Future<Bookingcontroller> _signedInController(
  _FakeBookingRepository repository,
  UserRole role,
) async {
  final controller = _buildController(repository, role: role);
  await controller.authController.getCurrentUserData();
  return controller;
}

void main() {
  group('role-scoped session loading', () {
    test('a trainer loads bookings by PT id and reads the PT list', () async {
      final now = DateTime.now();
      final repository = _FakeBookingRepository(
        clientBookings: [_booking(id: 'client-booking')],
        ptBookings: [
          _booking(id: 'pt-booking', startAt: now.add(const Duration(days: 1))),
          _booking(
            id: 'pt-completed',
            status: BookingStatus.completed,
            startAt: now.subtract(const Duration(days: 1)),
          ),
        ],
      );
      final controller = await _signedInController(repository, UserRole.pt);

      final loaded = await controller.fetchBookingsForCurrentUser();

      expect(loaded.map((b) => b.id), ['pt-booking', 'pt-completed']);
      expect(repository.ptFetchIds, ['pt-1']);
      expect(repository.clientFetchIds, isEmpty);
      expect(controller.ptBookings.map((b) => b.id), [
        'pt-booking',
        'pt-completed',
      ]);
      expect(controller.sessionBookings.map((b) => b.id), [
        'pt-booking',
        'pt-completed',
      ]);
      expect(controller.upcoming.map((b) => b.id), ['pt-booking']);
      expect(controller.completed.map((b) => b.id), ['pt-completed']);
    });

    test(
      'a client loads bookings by client id and reads the client list',
      () async {
        final repository = _FakeBookingRepository(
          clientBookings: [_booking(id: 'client-booking')],
          ptBookings: [_booking(id: 'pt-booking')],
        );
        final controller = await _signedInController(
          repository,
          UserRole.client,
        );

        final loaded = await controller.fetchBookingsForCurrentUser();

        expect(loaded.map((b) => b.id), ['client-booking']);
        expect(repository.clientFetchIds, ['client-1']);
        expect(repository.ptFetchIds, isEmpty);
        expect(controller.sessionBookings.map((b) => b.id), ['client-booking']);
        expect(controller.upcoming.map((b) => b.id), ['client-booking']);
      },
    );

    test('does not query when no user is signed in', () async {
      final repository = _FakeBookingRepository(
        clientBookings: [_booking()],
        ptBookings: [_booking()],
      );
      final controller = _buildController(repository);

      final loaded = await controller.fetchBookingsForCurrentUser();

      expect(loaded, isEmpty);
      expect(repository.clientFetchIds, isEmpty);
      expect(repository.ptFetchIds, isEmpty);
    });

    test('ensureSessionsLoaded fetches once for the same account', () async {
      final repository = _FakeBookingRepository(
        clientBookings: [_booking(id: 'client-booking')],
      );
      final controller = await _signedInController(repository, UserRole.client);

      final first = await controller.ensureSessionsLoaded();
      final second = await controller.ensureSessionsLoaded();

      expect(first.map((b) => b.id), ['client-booking']);
      expect(second.map((b) => b.id), ['client-booking']);
      expect(repository.clientFetchIds, ['client-1']);
      expect(controller.sessionBookings.map((b) => b.id), ['client-booking']);
    });

    test('ensureSessionsLoaded retries after a failed load', () async {
      final repository = _FailOnceBookingRepository(
        clientBookings: [_booking(id: 'client-booking')],
      );
      final controller = await _signedInController(repository, UserRole.client);

      final first = await controller.ensureSessionsLoaded();
      expect(first, isEmpty);
      expect(controller.state, ViewState.error);

      final retry = await controller.ensureSessionsLoaded();
      expect(retry.map((b) => b.id), ['client-booking']);
      expect(controller.state, ViewState.success);
      expect(repository.clientFetchIds, ['client-1', 'client-1']);
    });

    test(
      'trainer tab getters filter disputed and no-show PT bookings',
      () async {
        final repository = _FakeBookingRepository(
          ptBookings: [
            _booking(id: 'disputed', status: BookingStatus.disputed),
            _booking(id: 'no-show', status: BookingStatus.noShowClient),
            _booking(id: 'cancelled', status: BookingStatus.cancelledByPt),
          ],
        );
        final controller = await _signedInController(repository, UserRole.pt);
        await controller.fetchBookingsForCurrentUser();

        expect(controller.disputed.map((b) => b.id), ['disputed']);
        expect(controller.noShow.map((b) => b.id), ['no-show']);
        expect(controller.cancelled.map((b) => b.id), ['cancelled']);
      },
    );
  });

  group('role-scoped mutations', () {
    test(
      'a PT cancellation uses the pt party and reloads PT bookings',
      () async {
        final repository = _FakeBookingRepository(
          ptBookings: [_booking(id: 'pt-booking')],
        );
        final controller = await _signedInController(repository, UserRole.pt);

        final (success, feeCents, refundCents) = await controller.cancelBooking(
          bookingId: 'booking-1',
          uiReason: CancelReason.weather,
        );

        expect(success, isTrue);
        expect(feeCents, 0);
        expect(refundCents, 500000);
        expect(repository.cancelCalls.single.cancelledBy, 'pt');
        expect(repository.ptFetchIds, ['pt-1']);
        expect(repository.clientFetchIds, isEmpty);
      },
    );

    test(
      'a client cancellation uses the client party and reloads client bookings',
      () async {
        final repository = _FakeBookingRepository(
          clientBookings: [_booking(id: 'client-booking')],
        );
        final controller = await _signedInController(
          repository,
          UserRole.client,
        );

        final (success, _, _) = await controller.cancelBooking(
          bookingId: 'booking-1',
          uiReason: CancelReason.weather,
        );

        expect(success, isTrue);
        expect(repository.cancelCalls.single.cancelledBy, 'client');
        expect(repository.clientFetchIds, ['client-1']);
        expect(repository.ptFetchIds, isEmpty);
      },
    );

    test('markNoShow and createDispute reload the trainer list', () async {
      final repository = _FakeBookingRepository(
        ptBookings: [_booking(id: 'pt-booking')],
      );
      final controller = await _signedInController(repository, UserRole.pt);

      expect(await controller.markNoShow('booking-1', 'client'), isTrue);
      expect(
        await controller.createDispute(
          bookingId: 'booking-1',
          againstUserId: 'client-1',
          reason: 'No show',
        ),
        isTrue,
      );

      expect(repository.noShowCalls, ['client']);
      expect(repository.disputeCalls.single.raisedBy, 'pt-1');
      expect(repository.ptFetchIds, ['pt-1', 'pt-1']);
      expect(repository.clientFetchIds, isEmpty);
    });
  });
}
