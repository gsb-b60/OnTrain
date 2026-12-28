import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/calendarController.dart';
import 'package:ontrain/controller/notificationController.dart';
import 'package:ontrain/controller/paymentController.dart';
import 'package:ontrain/data/enum/bookingStatus.dart';
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/object/notification.dart' as ontrain_notification;
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/book/home/homeTab.dart';
import 'package:ontrain/feature/book/yoursessionpage.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/notificationRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../test_utils/mock_supabase.mocks.dart';

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo(this.user) : super(supabaseClient: MockSupabaseClient());

  final UserData user;

  @override
  Future<Result<UserData>> getCurrentUser() async => Result.success(user);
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
}

class _GatedBookingRepository extends _FakeBookingRepository {
  _GatedBookingRepository({super.clientBookings});

  final Completer<void> gate = Completer<void>();

  @override
  Future<Result<List<Booking>>> fetchBookingsByClientId(String clientId) async {
    clientFetchIds.add(clientId);
    await gate.future;
    return Result.success(List.of(clientBookings));
  }
}

class _FailingBookingRepository extends _FakeBookingRepository {
  @override
  Future<Result<List<Booking>>> fetchBookingsByClientId(String clientId) async {
    clientFetchIds.add(clientId);
    return Result.failure(RepoError(message: 'offline', code: 503));
  }
}

class _FakeNotificationRepository extends NotificationRepository {
  _FakeNotificationRepository()
    : _events = StreamController<ontrain_notification.Notification>.broadcast(),
      super(supabaseClient: MockSupabaseClient());

  final StreamController<ontrain_notification.Notification> _events;

  @override
  Stream<ontrain_notification.Notification> watchNotifications({
    required String userId,
  }) => _events.stream;

  @override
  Future<Result<List<ontrain_notification.Notification>>> fetchNotifications({
    required String userId,
    int limit = 20,
    int offset = 0,
  }) async {
    return Result.success(const []);
  }

  @override
  Future<Result<int>> fetchUnreadCount(String userId) async {
    return Result.success(0);
  }
}

UserData _user(UserRole role) {
  return UserData(
    id: role == UserRole.pt ? 'pt-1' : 'client-1',
    email: '${role.dbValue}@test.com',
    fullName: role == UserRole.pt ? 'Test PT' : 'Client Name',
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

DateTime _todayAt(int hour, int minute) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, hour, minute);
}

Booking _booking({
  String id = 'booking-1',
  BookingStatus status = BookingStatus.confirmed,
  DateTime? startAt,
  PT? pt,
  UserData? client,
}) {
  final start = startAt ?? _todayAt(9, 0);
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

bool _sameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

Future<({AuthController auth, Bookingcontroller bookings})> _pumpHomeTab(
  WidgetTester tester, {
  required _FakeBookingRepository repository,
  UserData? user,
  Authrepo? authRepo,
  bool loadUser = true,
  bool settle = true,
  Size surfaceSize = const Size(800, 1400),
}) async {
  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final client = MockSupabaseClient();
  final auth = AuthController(
    repo: authRepo ?? _FakeAuthrepo(user ?? _user(UserRole.client)),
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
  final notifications = NotificationController(
    repository: _FakeNotificationRepository(),
    authController: auth,
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<Bookingcontroller>.value(value: bookings),
        ChangeNotifierProvider<NotificationController>.value(
          value: notifications,
        ),
      ],
      child: const MaterialApp(home: Scaffold(body: HomeTab())),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump();
  }
  return (auth: auth, bookings: bookings);
}

void main() {
  testWidgets('client calendar lists today\'s bookings sorted and opens one', (
    tester,
  ) async {
    final repository = _FakeBookingRepository(
      clientBookings: [
        _booking(
          id: 'evening',
          status: BookingStatus.pending,
          startAt: _todayAt(14, 30),
        ),
        _booking(
          id: 'morning',
          status: BookingStatus.confirmed,
          startAt: _todayAt(9, 0),
        ),
      ],
    );

    await _pumpHomeTab(tester, repository: repository);

    expect(repository.clientFetchIds, ['client-1']);
    expect(repository.ptFetchIds, isEmpty);
    expect(find.text('PT. Trainer Name'), findsNWidgets(2));
    expect(find.text('09:00 - 10:00'), findsOneWidget);
    expect(find.text('14:30 - 15:30'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);

    final morningY = tester.getTopLeft(find.text('09:00 - 10:00')).dy;
    final eveningY = tester.getTopLeft(find.text('14:30 - 15:30')).dy;
    expect(morningY, lessThan(eveningY));

    final calendar = tester.widget<TableCalendar<Object?>>(
      find.byType(TableCalendar<Object?>),
    );
    expect(calendar.eventLoader!(_todayAt(12, 0)), hasLength(2));

    await tester.tap(find.text('09:00 - 10:00'));
    await tester.pumpAndSettle();
    expect(find.byType(YourSessionPage), findsOneWidget);
  });

  testWidgets('trainer calendar shows clients and hides client-only data', (
    tester,
  ) async {
    final repository = _FakeBookingRepository(
      clientBookings: [_booking(id: 'client-only', startAt: _todayAt(8, 0))],
      ptBookings: [
        _booking(
          id: 'pt-booking',
          startAt: _todayAt(8, 0),
          client: _user(UserRole.client),
        ),
      ],
    );

    await _pumpHomeTab(
      tester,
      repository: repository,
      user: _user(UserRole.pt),
    );

    expect(repository.ptFetchIds, ['pt-1']);
    expect(repository.clientFetchIds, isEmpty);
    expect(find.text('Client: Client Name'), findsOneWidget);
    expect(find.text('client@test.com'), findsOneWidget);
    expect(find.text('08:00 - 09:00'), findsOneWidget);
    expect(find.text('PT. Trainer Name'), findsNothing);
  });

  testWidgets(
    'selecting another day shows that day\'s sessions and empty state',
    (tester) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final monday = DateTime(
        today.year,
        today.month,
        today.day - (today.weekday - 1),
      );
      final weekDays = List.generate(
        7,
        (index) => DateTime(monday.year, monday.month, monday.day + index),
      );
      final otherDay = weekDays.firstWhere((day) => !_sameDay(day, today));
      final emptyDay = weekDays.firstWhere(
        (day) => !_sameDay(day, today) && !_sameDay(day, otherDay),
      );

      final repository = _FakeBookingRepository(
        clientBookings: [
          _booking(id: 'today-booking', startAt: _todayAt(9, 0)),
          _booking(
            id: 'other-booking',
            status: BookingStatus.pending,
            startAt: DateTime(
              otherDay.year,
              otherDay.month,
              otherDay.day,
              10,
              30,
            ),
          ),
        ],
      );

      await _pumpHomeTab(tester, repository: repository);

      expect(find.text('09:00 - 10:00'), findsOneWidget);
      expect(find.text('10:30 - 11:30'), findsNothing);

      await tester.tap(find.text('${otherDay.day}').last);
      await tester.pumpAndSettle();

      expect(find.text('09:00 - 10:00'), findsNothing);
      expect(find.text('10:30 - 11:30'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);

      await tester.tap(find.text('${emptyDay.day}').last);
      await tester.pumpAndSettle();

      expect(find.text('10:30 - 11:30'), findsNothing);
      expect(find.text('No sessions on this day'), findsOneWidget);
    },
  );

  testWidgets('calendar loads after a cold start resolves the profile', (
    tester,
  ) async {
    final authRepo = _DeferredAuthrepo();
    final repository = _FakeBookingRepository(
      clientBookings: [_booking(startAt: _todayAt(9, 0))],
    );

    final controllers = await _pumpHomeTab(
      tester,
      repository: repository,
      authRepo: authRepo,
      loadUser: false,
    );

    expect(repository.clientFetchIds, isEmpty);

    final pending = controllers.auth.getCurrentUserData();
    await tester.pump();
    expect(repository.clientFetchIds, isEmpty);

    authRepo.completer.complete(_user(UserRole.client));
    await pending;
    await tester.pumpAndSettle();

    expect(repository.clientFetchIds, ['client-1']);
    expect(find.text('PT. Trainer Name'), findsOneWidget);
  });

  testWidgets('shows a spinner while bookings load and then the sessions', (
    tester,
  ) async {
    final repository = _GatedBookingRepository(
      clientBookings: [_booking(startAt: _todayAt(9, 0))],
    );

    await _pumpHomeTab(tester, repository: repository, settle: false);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('PT. Trainer Name'), findsNothing);

    repository.gate.complete();
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('PT. Trainer Name'), findsOneWidget);
  });

  testWidgets('shows a localized error when bookings fail to load', (
    tester,
  ) async {
    final repository = _FailingBookingRepository();

    await _pumpHomeTab(tester, repository: repository);

    expect(repository.clientFetchIds, ['client-1']);
    expect(find.text('Could not load sessions'), findsOneWidget);
    expect(find.text('PT. Trainer Name'), findsNothing);
  });

  testWidgets('glass home layout fits a narrow phone without overflowing', (
    tester,
  ) async {
    final repository = _FakeBookingRepository();

    await _pumpHomeTab(
      tester,
      repository: repository,
      surfaceSize: const Size(320, 640),
    );

    expect(find.text('Favorite'), findsOneWidget);
    expect(find.text('Specialties'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    expect(find.text('No sessions on this day'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home categories wrap on phones and sit in one row when wide', (
    tester,
  ) async {
    final repository = _FakeBookingRepository();

    await _pumpHomeTab(
      tester,
      repository: repository,
      surfaceSize: const Size(360, 640),
    );

    final narrowTiles = find.byType(CateBtn);
    expect(narrowTiles, findsNWidgets(5));
    final narrowRects = [
      for (var i = 0; i < 5; i++) tester.getRect(narrowTiles.at(i)),
    ];
    // Three tiles on the first row, two centered on the second row.
    expect(narrowRects[0].top, narrowRects[2].top);
    expect(narrowRects[3].top, greaterThan(narrowRects[0].top));
    expect(narrowRects[3].top, narrowRects[4].top);
    expect(narrowRects[3].left, greaterThan(narrowRects[0].left));
    expect(narrowRects[3].right, lessThan(narrowRects[2].right));
    expect(tester.takeException(), isNull);

    await _pumpHomeTab(
      tester,
      repository: repository,
      surfaceSize: const Size(800, 932),
    );

    final wideTiles = find.byType(CateBtn);
    expect(wideTiles, findsNWidgets(5));
    final firstTop = tester.getTopLeft(wideTiles.first).dy;
    for (var i = 0; i < 5; i++) {
      expect(tester.getTopLeft(wideTiles.at(i)).dy, firstTop);
    }
    expect(tester.takeException(), isNull);
  });
}
