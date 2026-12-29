import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/UI/glass_bottom_nav.dart';
import 'package:ontrain/UI/glass_side_nav.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/calendarController.dart';
import 'package:ontrain/controller/notificationController.dart';
import 'package:ontrain/controller/paymentController.dart';
import 'package:ontrain/controller/ptController.dart';
import 'package:ontrain/core/responsive.dart';
import 'package:ontrain/data/enum/bookingStatus.dart';
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/object/notification.dart' as ontrain_notification;
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/PTDisplay/ptlistpage.dart';
import 'package:ontrain/feature/book/home/homeTab.dart';
import 'package:ontrain/feature/book/home/homepage.dart';
import 'package:ontrain/feature/book/sessiondisplay/sessionpage.dart';
import 'package:ontrain/feature/profile/profilepage.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/favoriteRepository.dart';
import 'package:ontrain/repo/notificationRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';
import 'package:ontrain/repo/ptRepository.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../test_utils/mock_supabase.mocks.dart';

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo(this.user) : super(supabaseClient: MockSupabaseClient());

  final UserData user;

  @override
  Future<Result<UserData>> getCurrentUser() async => Result.success(user);
}

class _FakeBookingRepository extends BookingRepository {
  _FakeBookingRepository({this.clientBookings = const []})
    : super(supabaseClient: MockSupabaseClient());

  final List<Booking> clientBookings;

  @override
  Future<Result<List<Booking>>> fetchBookingsByClientId(String clientId) async {
    return Result.success(List.of(clientBookings));
  }

  @override
  Future<Result<List<Booking>>> fetchBookingByPTID(String ptId) async {
    return Result.success(const []);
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

class _FakePTRepository extends Ptrepository {
  _FakePTRepository(this.trainers)
    : super(supabaseClient: MockSupabaseClient());

  final List<PT> trainers;

  @override
  Future<Result<List<PT>>> getPTsWithLimit(int limit) async =>
      Result.success(List.of(trainers));
}

UserData _user(UserRole role) {
  return UserData(
    id: role == UserRole.pt ? 'pt-1' : 'client-1',
    email: '${role.dbValue}@test.com',
    fullName: role == UserRole.pt ? 'Trainer Name' : 'Client Name',
    role: role,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );
}

PT _pt(String id, String name) {
  final createdAt = DateTime(2026, 1, 1);
  return PT(
    id: id,
    headline: '$name headline',
    bio: '',
    yearsExperience: 5,
    serviceRadiusKm: 20,
    status: PTStatus.active,
    totalSessionsCompleted: 0,
    autoAcceptBookings: false,
    bookingLeadTimeHours: 2,
    cancellationPolicyHours: 24,
    slug: id,
    createdAt: createdAt,
    updatedAt: createdAt,
    email: '$id@test.com',
    fullName: name,
    isVerified: true,
  );
}

Booking _booking({
  String id = 'booking-1',
  BookingStatus status = BookingStatus.confirmed,
  required DateTime startAt,
}) {
  return Booking(
    id: id,
    startAt: startAt,
    endAt: startAt.add(const Duration(hours: 1)),
    clientId: 'client-1',
    ptId: 'pt-1',
    priceCents: 500000,
    platformCommissionPercent: 15,
    platformCommissionFixedCents: 0,
    ptEarningsCents: 425000,
    status: status,
    pt: _pt('pt-1', 'Trainer Name'),
    client: _user(UserRole.client),
  );
}

DateTime _todayAt(int hour) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, hour);
}

DateTime _tomorrowAt(int hour) {
  final now = DateTime.now().add(const Duration(days: 1));
  return DateTime(now.year, now.month, now.day, hour);
}

class _Harness {
  _Harness({
    required this.auth,
    required this.bookings,
    required this.notifications,
    required this.pts,
  });

  final AuthController auth;
  final Bookingcontroller bookings;
  final NotificationController notifications;
  final PTController pts;

  Widget wrap(Widget home) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<Bookingcontroller>.value(value: bookings),
        ChangeNotifierProvider<NotificationController>.value(
          value: notifications,
        ),
        ChangeNotifierProvider<PTController>.value(value: pts),
      ],
      child: MaterialApp(home: home),
    );
  }
}

Future<_Harness> _buildHarness({
  UserRole role = UserRole.client,
  List<Booking> clientBookings = const [],
  List<PT> trainers = const [],
}) async {
  final client = MockSupabaseClient();
  final auth = AuthController(
    repo: _FakeAuthrepo(_user(role)),
    supabaseClient: client,
  );
  await auth.getCurrentUserData();
  final bookings = Bookingcontroller(
    repository: _FakeBookingRepository(clientBookings: clientBookings),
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
  final pts = PTController(
    repo: _FakePTRepository(trainers),
    favoriteRepository: FavoriteRepository(supabaseClient: client),
    authController: auth,
    bookingController: bookings,
  );
  return _Harness(
    auth: auth,
    bookings: bookings,
    notifications: notifications,
    pts: pts,
  );
}

Future<void> _setSurface(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

void main() {
  testWidgets('laptop shell swaps the bottom bar for the desktop side nav', (
    tester,
  ) async {
    await _setSurface(tester, const Size(1280, 800));
    final harness = await _buildHarness();

    await tester.pumpWidget(harness.wrap(const HomePage()));
    await tester.pumpAndSettle();

    expect(find.byType(GlassSideNav), findsOneWidget);
    expect(find.byType(GlassBottomNav), findsNothing);
    expect(
      find.descendant(
        of: find.byType(GlassSideNav),
        matching: find.text('OnTrain'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(GlassSideNav),
        matching: find.text('Client Name'),
      ),
      findsOneWidget,
    );
    // The sidebar sits beside the content, not under it like the bottom bar.
    final sideNavRect = tester.getRect(find.byType(GlassSideNav));
    final homeRect = tester.getRect(find.byType(HomeTab));
    expect(sideNavRect.right, lessThanOrEqualTo(homeRect.left));
    expect(tester.takeException(), isNull);

    await tester.tap(
      find.descendant(
        of: find.byType(GlassSideNav),
        matching: find.text('Sessions'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No upcoming sessions'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Still fits the smallest laptop breakpoint (1024px wide).
    await tester.binding.setSurfaceSize(const Size(1024, 768));
    await tester.pumpAndSettle();
    expect(find.byType(GlassSideNav), findsOneWidget);
    expect(find.byType(GlassBottomNav), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop windows keep the side nav down to compact widths', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await _setSurface(tester, const Size(800, 700));
      final harness = await _buildHarness();

      await tester.pumpWidget(harness.wrap(const HomePage()));
      await tester.pumpAndSettle();

      expect(find.byType(GlassSideNav), findsOneWidget);
      expect(find.byType(GlassBottomNav), findsNothing);
      expect(tester.takeException(), isNull);

      // A phone-sized window on desktop still falls back to the bottom bar.
      await tester.binding.setSurfaceSize(const Size(600, 800));
      await tester.pumpAndSettle();

      expect(find.byType(GlassSideNav), findsNothing);
      expect(find.byType(GlassBottomNav), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('home shows calendar and day sessions side by side on laptops', (
    tester,
  ) async {
    await _setSurface(tester, const Size(1366, 768));
    final harness = await _buildHarness(
      clientBookings: [_booking(startAt: _todayAt(9))],
    );

    await tester.pumpWidget(harness.wrap(const Scaffold(body: HomeTab())));
    await tester.pumpAndSettle();

    expect(find.byType(TableCalendar<Object?>), findsOneWidget);
    expect(find.text('09:00 - 10:00'), findsOneWidget);

    final calendarRect = tester.getRect(find.byType(TableCalendar<Object?>));
    final sessionRect = tester.getRect(find.text('09:00 - 10:00'));
    expect(sessionRect.left, greaterThan(calendarRect.right));
    expect(tester.takeException(), isNull);
  });

  testWidgets('PT list flows cards into columns on laptops', (tester) async {
    await _setSurface(tester, const Size(1280, 900));
    final harness = await _buildHarness(
      trainers: [
        _pt('mai', 'Mai'),
        _pt('ha', 'Ha'),
        _pt('hung', 'Hung'),
        _pt('nam', 'Nam'),
      ],
    );

    await tester.pumpWidget(harness.wrap(const PTListpage()));
    await tester.pumpAndSettle();

    expect(find.text('Mai'), findsOneWidget);
    expect(find.text('Ha'), findsOneWidget);
    expect(find.text('Hung'), findsOneWidget);

    final mai = tester.getTopLeft(find.text('Mai'));
    final ha = tester.getTopLeft(find.text('Ha'));
    expect(mai.dy, ha.dy);
    expect(ha.dx, greaterThan(mai.dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('sessions flow booking cards into columns on laptops', (
    tester,
  ) async {
    await _setSurface(tester, const Size(1280, 800));
    final harness = await _buildHarness(
      clientBookings: [
        _booking(id: 'morning', startAt: _tomorrowAt(9)),
        _booking(id: 'late', startAt: _tomorrowAt(11)),
      ],
    );

    await tester.pumpWidget(harness.wrap(const SessionPage()));
    await tester.pumpAndSettle();

    expect(find.textContaining('09:00 - 10:00'), findsOneWidget);
    expect(find.textContaining('11:00 - 12:00'), findsOneWidget);

    final first = tester.getTopLeft(find.textContaining('09:00 - 10:00'));
    final second = tester.getTopLeft(find.textContaining('11:00 - 12:00'));
    expect(first.dy, second.dy);
    expect(second.dx, greaterThan(first.dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile places the menu beside the hero card on laptops', (
    tester,
  ) async {
    await _setSurface(tester, const Size(1280, 800));
    final harness = await _buildHarness();

    await tester.pumpWidget(
      harness.wrap(const ProfilePage(isMainScreen: true)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Client Name'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    final nameRect = tester.getRect(find.text('Client Name'));
    final settingsRect = tester.getRect(find.text('Settings'));
    expect(settingsRect.left, greaterThan(nameRect.right));
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail pages are capped and centered on laptops', (
    tester,
  ) async {
    await _setSurface(tester, const Size(1280, 800));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ResponsiveContent(
            child: SizedBox(key: ValueKey('detail'), height: 100),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final wide = tester.getRect(find.byKey(const ValueKey('detail')));
    expect(wide.width, AppLayout.detailMaxWidth);
    expect(wide.left, (1280 - AppLayout.detailMaxWidth) / 2);
    expect(tester.takeException(), isNull);

    // Phones keep the full width without extra side gutters.
    await tester.binding.setSurfaceSize(const Size(400, 800));
    await tester.pumpAndSettle();

    final compact = tester.getRect(find.byKey(const ValueKey('detail')));
    expect(compact.width, 400);
    expect(compact.left, 0);
    expect(tester.takeException(), isNull);
  });
}
