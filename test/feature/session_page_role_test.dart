import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/calendarController.dart';
import 'package:ontrain/controller/paymentController.dart';
import 'package:ontrain/data/enum/bookingStatus.dart';
import 'package:ontrain/data/enum/cancelReason.dart';
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/book/cancelsess.dart';
import 'package:ontrain/feature/book/sessiondisplay/sessionpage.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';
import 'package:provider/provider.dart';

import '../test_utils/mock_supabase.mocks.dart';

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo(this.user) : super(supabaseClient: MockSupabaseClient());

  UserData? user;

  @override
  Future<Result<UserData>> getCurrentUser() async {
    return Result.success(user!);
  }
}

class _DeferredAuthrepo extends Authrepo {
  _DeferredAuthrepo() : super(supabaseClient: MockSupabaseClient());

  final Completer<UserData> completer = Completer<UserData>();

  @override
  Future<Result<UserData>> getCurrentUser() async {
    return Result.success(await completer.future);
  }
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
    final cancelled = _booking(
      id: bookingId,
      status: cancelledBy == 'pt'
          ? BookingStatus.cancelledByPt
          : BookingStatus.cancelledByClient,
      startAt: DateTime.now().add(const Duration(days: 1)),
    );
    return Result.success(cancelled);
  }
}

UserData _user(UserRole role) {
  return UserData(
    id: role == UserRole.pt ? 'pt-1' : 'client-1',
    email: role == UserRole.pt ? 'pt@test.com' : 'client@test.com',
    fullName: role == UserRole.pt ? 'Trainer Name' : 'Client Name',
    role: role,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );
}

PT _pt() {
  return PT(
    id: 'pt-1',
    headline: 'Strength coach',
    bio: '',
    yearsExperience: 5,
    serviceRadiusKm: 20,
    status: PTStatus.active,
    totalSessionsCompleted: 0,
    autoAcceptBookings: false,
    bookingLeadTimeHours: 2,
    cancellationPolicyHours: 24,
    slug: 'trainer',
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
    email: 'pt@test.com',
    fullName: 'Trainer Name',
    isVerified: true,
  );
}

Booking _booking({
  String id = 'booking-1',
  BookingStatus status = BookingStatus.confirmed,
  DateTime? startAt,
  PT? pt,
  UserData? client,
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
    pt: pt ?? _pt(),
    client: client ?? _user(UserRole.client),
  );
}

Future<({AuthController auth, Bookingcontroller bookings})> _pumpSessionPage(
  WidgetTester tester, {
  required _FakeBookingRepository repository,
  UserData? user,
  Authrepo? authRepo,
  bool loadUser = true,
  Size surfaceSize = const Size(800, 1400),
}) async {
  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final client = MockSupabaseClient();
  final auth = AuthController(
    repo: authRepo ?? _FakeAuthrepo(user),
    supabaseClient: client,
  );
  if (loadUser) {
    await auth.getCurrentUserData();
  }
  final bookings = Bookingcontroller(
    repository: repository,
    authController: auth,
    calendarController: Calendarcontroller(),
    paymentController: Paymentcontroller(
      repository: PaymentRepository(supabaseClient: client),
      authController: auth,
    ),
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<Bookingcontroller>.value(value: bookings),
      ],
      child: const MaterialApp(home: SessionPage()),
    ),
  );
  await tester.pumpAndSettle();
  return (auth: auth, bookings: bookings);
}

void main() {
  testWidgets('resolves the profile after mount and loads trainer sessions', (
    tester,
  ) async {
    final authRepo = _DeferredAuthrepo();
    final repository = _FakeBookingRepository(
      ptBookings: [_booking(status: BookingStatus.confirmed)],
    );
    final auth = await _pumpSessionPage(
      tester,
      repository: repository,
      authRepo: authRepo,
      loadUser: false,
    );

    expect(repository.ptFetchIds, isEmpty);
    expect(repository.clientFetchIds, isEmpty);

    final pending = auth.auth.getCurrentUserData();
    await tester.pump();
    expect(repository.ptFetchIds, isEmpty);

    authRepo.completer.complete(_user(UserRole.pt));
    await pending;
    await tester.pumpAndSettle();

    expect(repository.ptFetchIds, ['pt-1']);
    expect(repository.clientFetchIds, isEmpty);
    expect(find.text('Client: Client Name'), findsOneWidget);
    expect(find.text('client@test.com'), findsOneWidget);
    expect(find.text('PT. Trainer Name'), findsNothing);
    expect(find.text('IFBBQ'), findsNothing);
  });

  testWidgets('trainer cards show the client and hide client-only actions', (
    tester,
  ) async {
    final repository = _FakeBookingRepository(
      ptBookings: [
        _booking(status: BookingStatus.confirmed),
        _booking(
          id: 'completed-1',
          status: BookingStatus.completed,
          startAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
        _booking(
          id: 'cancelled-1',
          status: BookingStatus.cancelledByPt,
          startAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
      ],
    );

    await _pumpSessionPage(
      tester,
      repository: repository,
      user: _user(UserRole.pt),
    );

    expect(find.text('Details'), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsOneWidget);
    expect(find.text('ReBook'), findsNothing);
    expect(find.text('Review'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('session-tab-0')));
    await tester.pumpAndSettle();
    expect(find.text('Client: Client Name'), findsOneWidget);
    expect(find.text('ReBook'), findsNothing);
    expect(find.text('Review'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('session-tab-2')));
    await tester.pumpAndSettle();
    expect(find.text('Add Review'), findsNothing);
  });

  testWidgets('client cards show the trainer and keep review actions', (
    tester,
  ) async {
    final repository = _FakeBookingRepository(
      clientBookings: [
        _booking(
          status: BookingStatus.completed,
          startAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
        _booking(
          id: 'cancelled-1',
          status: BookingStatus.cancelledByClient,
          startAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
      ],
    );

    await _pumpSessionPage(
      tester,
      repository: repository,
      user: _user(UserRole.client),
    );

    expect(repository.clientFetchIds, ['client-1']);
    expect(repository.ptFetchIds, isEmpty);

    await tester.tap(find.byKey(const ValueKey('session-tab-0')));
    await tester.pumpAndSettle();
    expect(find.text('PT. Trainer Name'), findsOneWidget);
    expect(find.text('Strength coach'), findsOneWidget);
    expect(find.text('ReBook'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('session-tab-2')));
    await tester.pumpAndSettle();
    expect(find.text('Add Review'), findsOneWidget);
  });

  testWidgets('trainer cancellation submits the pt party and reloads PT rows', (
    tester,
  ) async {
    final repository = _FakeBookingRepository(
      ptBookings: [_booking(status: BookingStatus.confirmed)],
    );
    await _pumpSessionPage(
      tester,
      repository: repository,
      user: _user(UserRole.pt),
    );

    await tester.tap(find.byIcon(Icons.cancel));
    await tester.pumpAndSettle();
    expect(find.byType(CancelAppoint), findsOneWidget);

    await tester.tap(find.byType(RadioListTile<CancelReason>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel Appointment'));
    await tester.pumpAndSettle();

    expect(repository.cancelCalls.single.cancelledBy, 'pt');
    expect(repository.ptFetchIds, ['pt-1', 'pt-1']);
    expect(repository.clientFetchIds, isEmpty);
  });

  testWidgets('glass tabs fit a narrow phone without overflowing', (
    tester,
  ) async {
    final repository = _FakeBookingRepository();
    await _pumpSessionPage(
      tester,
      repository: repository,
      user: _user(UserRole.client),
      surfaceSize: const Size(320, 640),
    );

    expect(find.byKey(const ValueKey('session-tab-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('session-tab-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('session-tab-2')), findsOneWidget);
    expect(find.text('No upcoming sessions'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('session-tab-0')));
    await tester.pumpAndSettle();
    expect(find.text('No completed sessions yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('glass session cards fit a narrow phone with every action', (
    tester,
  ) async {
    final repository = _FakeBookingRepository(
      clientBookings: [
        _booking(status: BookingStatus.confirmed),
        _booking(
          id: 'completed-1',
          status: BookingStatus.completed,
          startAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
        _booking(
          id: 'cancelled-1',
          status: BookingStatus.cancelledByClient,
          startAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
      ],
    );
    await _pumpSessionPage(
      tester,
      repository: repository,
      user: _user(UserRole.client),
      surfaceSize: const Size(320, 1000),
    );

    expect(find.text('Details'), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('session-tab-0')));
    await tester.pumpAndSettle();
    expect(find.text('ReBook'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('session-tab-2')));
    await tester.pumpAndSettle();
    expect(find.text('Add Review'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
