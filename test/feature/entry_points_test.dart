import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/calendarController.dart';
import 'package:ontrain/controller/notificationController.dart';
import 'package:ontrain/controller/paymentController.dart';
import 'package:ontrain/controller/ptEarningsController.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/object/dispute.dart';
import 'package:ontrain/data/object/notification.dart' as ontrain_notification;
import 'package:ontrain/data/object/payout.dart';
import 'package:ontrain/data/object/pt_earnings.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/PTDisplay/pt_earnings_page.dart';
import 'package:ontrain/feature/book/dispute_page.dart';
import 'package:ontrain/feature/book/home/homeTab.dart';
import 'package:ontrain/feature/book/notifications_page.dart';
import 'package:ontrain/feature/book/sessiondisplay/sessionpage.dart';
import 'package:ontrain/feature/profile/profilepage.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/earningsRepository.dart';
import 'package:ontrain/repo/notificationRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';
import 'package:ontrain/repo/payoutRepository.dart';
import 'package:provider/provider.dart';

import '../test_utils/mock_supabase.mocks.dart';

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo(this.user) : super(supabaseClient: MockSupabaseClient());

  final UserData user;

  @override
  Future<Result<UserData>> getCurrentUser() async => Result.success(user);
}

class _FakeNotificationRepository extends NotificationRepository {
  _FakeNotificationRepository(this.items)
    : super(supabaseClient: MockSupabaseClient()) {
    _events = StreamController<ontrain_notification.Notification>.broadcast();
  }

  final List<ontrain_notification.Notification> items;
  late final StreamController<ontrain_notification.Notification> _events;

  @override
  Stream<ontrain_notification.Notification> watchNotifications({
    required String userId,
  }) => _events.stream;

  void emit(ontrain_notification.Notification notification) {
    items.insert(0, notification);
    _events.add(notification);
  }

  @override
  Future<Result<List<ontrain_notification.Notification>>> fetchNotifications({
    required String userId,
    int limit = 20,
    int offset = 0,
  }) async => Result.success(List.of(items));

  @override
  Future<Result<int>> fetchUnreadCount(String userId) async {
    return Result.success(
      items.where((notification) => !notification.isRead).length,
    );
  }
}

class _FakeBookingRepository extends BookingRepository {
  _FakeBookingRepository() : super(supabaseClient: MockSupabaseClient());

  @override
  Future<Result<List<Booking>>> fetchBookingsByClientId(String clientId) async {
    return Result.success(const []);
  }

  @override
  Future<Result<List<Dispute>>> fetchDisputesByUser(String userId) async {
    return Result.success(const []);
  }
}

class _FakeEarningsRepository extends EarningsRepository {
  _FakeEarningsRepository() : super(supabaseClient: MockSupabaseClient());

  @override
  Future<Result<int>> fetchAvailableEarnings(String ptId) async {
    return Result.success(0);
  }

  @override
  Future<Result<int>> fetchPendingEarnings(String ptId) async {
    return Result.success(0);
  }

  @override
  Future<Result<int>> fetchPaidOutEarnings(String ptId) async {
    return Result.success(0);
  }

  @override
  Future<Result<List<PTEarnings>>> fetchEarningsHistory(String ptId) async {
    return Result.success(const []);
  }
}

class _FakePayoutRepository extends PayoutRepository {
  _FakePayoutRepository() : super(supabaseClient: MockSupabaseClient());

  @override
  Future<Result<List<Payout>>> fetchPayoutsByPT(String ptId) async {
    return Result.success(const []);
  }

  @override
  Future<Result<int>> fetchMinPayoutAmount() async => Result.success(50000);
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

class _Controllers {
  _Controllers({
    required this.auth,
    required this.notifications,
    required this.notificationRepository,
    required this.bookings,
    required this.earnings,
  });

  final AuthController auth;
  final NotificationController notifications;
  final _FakeNotificationRepository notificationRepository;
  final Bookingcontroller bookings;
  final PTEarningsController earnings;
}

Future<_Controllers> _buildControllers(UserRole role) async {
  final auth = AuthController(repo: _FakeAuthrepo(_user(role)));
  await auth.getCurrentUserData();

  final notificationRepository = _FakeNotificationRepository([
    ontrain_notification.Notification(
      id: 'notification-1',
      userId: auth.user!.id!,
      type: 'booking_confirmed',
      title: 'Booking confirmed',
      body: 'Your session is confirmed.',
      isRead: false,
      createdAt: DateTime(2026, 12, 7),
    ),
  ]);
  final notifications = NotificationController(
    repository: notificationRepository,
    authController: auth,
  );
  await notifications.fetchNotifications();
  await notifications.fetchUnreadCount();

  final client = MockSupabaseClient();
  final bookings = Bookingcontroller(
    repository: _FakeBookingRepository(),
    authController: auth,
    calendarController: Calendarcontroller(),
    paymentController: Paymentcontroller(
      repository: PaymentRepository(supabaseClient: client),
      authController: auth,
    ),
  );

  final earnings = PTEarningsController(
    earningsRepository: _FakeEarningsRepository(),
    payoutRepository: _FakePayoutRepository(),
    authController: auth,
  );

  return _Controllers(
    auth: auth,
    notifications: notifications,
    notificationRepository: notificationRepository,
    bookings: bookings,
    earnings: earnings,
  );
}

Future<void> _pumpScreen(
  WidgetTester tester,
  _Controllers controllers,
  Widget screen,
) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: controllers.auth),
        ChangeNotifierProvider<NotificationController>.value(
          value: controllers.notifications,
        ),
        ChangeNotifierProvider<Bookingcontroller>.value(
          value: controllers.bookings,
        ),
        ChangeNotifierProvider<PTEarningsController>.value(
          value: controllers.earnings,
        ),
      ],
      child: MaterialApp(home: Scaffold(body: screen)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the home bell shows the unread badge and opens notifications', (
    tester,
  ) async {
    final controllers = await _buildControllers(UserRole.client);
    await _pumpScreen(tester, controllers, const HomeTab());

    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('1')),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.notifications_outlined));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsPage), findsOneWidget);
    expect(find.text('Booking confirmed'), findsOneWidget);
  });

  testWidgets('a realtime insert raises the bell badge without a reload', (
    tester,
  ) async {
    final controllers = await _buildControllers(UserRole.client);
    await _pumpScreen(tester, controllers, const HomeTab());

    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('1')),
      findsOneWidget,
    );

    controllers.notificationRepository.emit(
      ontrain_notification.Notification(
        id: 'notification-realtime',
        userId: controllers.auth.user!.id!,
        type: 'booking_completed',
        title: 'Session completed',
        body: 'Leave a review for your last session.',
        isRead: false,
        createdAt: DateTime(2026, 12, 9),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('2')),
      findsOneWidget,
    );
    expect(controllers.notifications.unreadCount, 2);
  });

  testWidgets('the earnings entry is hidden from clients', (tester) async {
    final controllers = await _buildControllers(UserRole.client);
    await _pumpScreen(
      tester,
      controllers,
      const ProfilePage(isMainScreen: true),
    );

    expect(find.text('My Earnings'), findsNothing);
  });

  testWidgets('the earnings entry opens the earnings page for a PT', (
    tester,
  ) async {
    final controllers = await _buildControllers(UserRole.pt);
    await _pumpScreen(
      tester,
      controllers,
      const ProfilePage(isMainScreen: true),
    );

    expect(find.text('My Earnings'), findsOneWidget);

    await tester.tap(find.text('My Earnings'));
    await tester.pumpAndSettle();

    expect(find.byType(PTEarningsPage), findsOneWidget);
  });

  testWidgets('the sessions header opens the disputes list', (tester) async {
    final controllers = await _buildControllers(UserRole.client);
    await _pumpScreen(tester, controllers, const SessionPage());

    expect(find.byTooltip('Disputes'), findsOneWidget);

    await tester.tap(find.byTooltip('Disputes'));
    await tester.pumpAndSettle();

    expect(find.byType(DisputePage), findsOneWidget);
    expect(find.text('Disputes'), findsOneWidget);
    expect(find.text('No disputes yet'), findsOneWidget);
  });
}
