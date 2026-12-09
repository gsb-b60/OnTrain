import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/calendarController.dart';
import 'package:ontrain/controller/notificationController.dart';
import 'package:ontrain/controller/paymentController.dart';
import 'package:ontrain/controller/ptEarningsController.dart';
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/object/dispute.dart';
import 'package:ontrain/data/object/notification.dart' as ontrain_notification;
import 'package:ontrain/data/object/payout.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/pt_earnings.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/PTDisplay/pt_earnings_page.dart';
import 'package:ontrain/feature/book/dispute_page.dart';
import 'package:ontrain/feature/book/notifications_page.dart';
import 'package:ontrain/feature/book/yoursessionpage.dart';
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
  _FakeAuthrepo() : super(supabaseClient: MockSupabaseClient());

  @override
  Future<Result<UserData>> getCurrentUser() async {
    return Result.success(
      UserData(
        id: 'client-1',
        email: 'client@test.com',
        fullName: 'Test Client',
        role: UserRole.client,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      ),
    );
  }
}

class _FakeNotificationRepository extends NotificationRepository {
  _FakeNotificationRepository(this.items)
    : super(supabaseClient: MockSupabaseClient());

  final List<ontrain_notification.Notification> items;

  @override
  Stream<ontrain_notification.Notification> watchNotifications({
    required String userId,
  }) => const Stream.empty();

  @override
  Future<Result<List<ontrain_notification.Notification>>> fetchNotifications({
    required String userId,
    int limit = 20,
    int offset = 0,
  }) async {
    return Result.success(List.of(items));
  }

  @override
  Future<Result<int>> fetchUnreadCount(String userId) async {
    return Result.success(items.where((n) => !n.isRead).length);
  }

  @override
  Future<Result<void>> markAsRead(String notificationId) async {
    final index = items.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      items[index] = items[index].copyWith(isRead: true);
    }
    return Result.success(null);
  }
}

class _FakeBookingRepository extends BookingRepository {
  _FakeBookingRepository({
    required this.clientBookings,
    required this.bookingsById,
  }) : super(supabaseClient: MockSupabaseClient());

  final List<Booking> clientBookings;
  final Map<String, Booking> bookingsById;
  int fetchByIdCalls = 0;

  @override
  Future<Result<List<Booking>>> fetchBookingsByClientId(String clientId) async {
    return Result.success(List.of(clientBookings));
  }

  @override
  Future<Result<Booking?>> fetchBookingById(String bookingId) async {
    fetchByIdCalls++;
    return Result.success(bookingsById[bookingId]);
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
  Future<Result<int>> fetchMinPayoutAmount() async {
    return Result.success(50000);
  }
}

PT _seedPT() {
  final createdAt = DateTime(2026, 1, 1);
  return PT(
    id: 'pt-1',
    headline: 'Strength and conditioning',
    bio: 'Powerlifting coach.',
    yearsExperience: 8,
    serviceRadiusKm: 20,
    status: PTStatus.active,
    totalSessionsCompleted: 210,
    autoAcceptBookings: true,
    bookingLeadTimeHours: 2,
    cancellationPolicyHours: 24,
    slug: 'nguyen-van-hung',
    createdAt: createdAt,
    updatedAt: createdAt,
    email: 'hung.pt@test.com',
    fullName: 'Nguyễn Văn Hưng',
    isVerified: true,
  );
}

Booking _seedBooking({String id = 'booking-1'}) {
  return Booking(
    id: id,
    startAt: DateTime(2026, 12, 8, 18),
    endAt: DateTime(2026, 12, 8, 19, 30),
    clientId: 'client-1',
    ptId: 'pt-1',
    servicePackageId: 'package-1',
    priceCents: 500000,
    platformCommissionPercent: 15,
    platformCommissionFixedCents: 0,
    ptEarningsCents: 425000,
    pt: _seedPT(),
  );
}

ontrain_notification.Notification _notification({
  required String type,
  Map<String, dynamic>? data,
}) {
  return ontrain_notification.Notification(
    id: 'notification-1',
    userId: 'client-1',
    type: type,
    title: 'Notification',
    body: 'Body',
    data: data,
    isRead: false,
    createdAt: DateTime(2026, 12, 7, 9, 30),
  );
}

typedef _Controllers = ({
  AuthController auth,
  Bookingcontroller bookings,
  NotificationController notifications,
  PTEarningsController earnings,
});

Future<_Controllers> _buildControllers({
  List<Booking> clientBookings = const [],
  Map<String, Booking> bookingsById = const {},
  _FakeBookingRepository? repository,
  required ontrain_notification.Notification notification,
}) async {
  final auth = AuthController(repo: _FakeAuthrepo());
  await auth.getCurrentUserData();

  final bookingRepository =
      repository ??
      _FakeBookingRepository(
        clientBookings: clientBookings,
        bookingsById: bookingsById,
      );
  final bookings = Bookingcontroller(
    repository: bookingRepository,
    authController: auth,
    calendarController: Calendarcontroller(),
    paymentController: Paymentcontroller(
      repository: PaymentRepository(supabaseClient: MockSupabaseClient()),
      authController: auth,
    ),
  );
  await bookings.fetchBookingsForClient('client-1');

  final notifications = NotificationController(
    repository: _FakeNotificationRepository([notification]),
    authController: auth,
  );

  final earnings = PTEarningsController(
    earningsRepository: _FakeEarningsRepository(),
    payoutRepository: _FakePayoutRepository(),
    authController: auth,
  );

  return (
    auth: auth,
    bookings: bookings,
    notifications: notifications,
    earnings: earnings,
  );
}

Future<void> _pumpNotifications(
  WidgetTester tester,
  _Controllers controllers,
) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: controllers.auth),
        ChangeNotifierProvider<Bookingcontroller>.value(
          value: controllers.bookings,
        ),
        ChangeNotifierProvider<NotificationController>.value(
          value: controllers.notifications,
        ),
        ChangeNotifierProvider<PTEarningsController>.value(
          value: controllers.earnings,
        ),
      ],
      child: const MaterialApp(home: NotificationsPage()),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapNotification(WidgetTester tester) async {
  await tester.tap(find.text('Notification'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a booking notification opens the cached booking details', (
    tester,
  ) async {
    final booking = _seedBooking();
    final controllers = await _buildControllers(
      clientBookings: [booking],
      notification: _notification(
        type: 'booking_confirmed',
        data: const {'booking_id': 'booking-1'},
      ),
    );

    await _pumpNotifications(tester, controllers);
    await _tapNotification(tester);

    expect(find.byType(YourSessionPage), findsOneWidget);
    expect(find.text('Booking Details'), findsOneWidget);
  });

  testWidgets('a booking notification loads a booking missing from the cache', (
    tester,
  ) async {
    final booking = _seedBooking();
    final repository = _FakeBookingRepository(
      clientBookings: const [],
      bookingsById: {'booking-1': booking},
    );

    final controllers = await _buildControllers(
      repository: repository,
      notification: _notification(
        type: 'booking_confirmed',
        data: const {'booking_id': 'booking-1'},
      ),
    );

    await _pumpNotifications(tester, controllers);
    await _tapNotification(tester);

    expect(repository.fetchByIdCalls, 1);
    expect(find.byType(YourSessionPage), findsOneWidget);
    expect(find.text('Booking Details'), findsOneWidget);
  });

  testWidgets('a deleted booking shows a snackbar and stays put', (
    tester,
  ) async {
    final controllers = await _buildControllers(
      notification: _notification(
        type: 'booking_cancelled',
        data: const {'booking_id': 'booking-404'},
      ),
    );

    await _pumpNotifications(tester, controllers);
    await _tapNotification(tester);

    expect(find.text('This booking is no longer available.'), findsOneWidget);
    expect(find.byType(YourSessionPage), findsNothing);
    expect(find.byType(NotificationsPage), findsOneWidget);
  });

  testWidgets('a dispute notification opens the disputes page', (tester) async {
    final controllers = await _buildControllers(
      notification: _notification(
        type: 'dispute_opened',
        data: const {'booking_id': 'booking-1'},
      ),
    );

    await _pumpNotifications(tester, controllers);
    await _tapNotification(tester);

    expect(find.byType(DisputePage), findsOneWidget);
  });

  testWidgets('a payout notification opens the earnings page', (tester) async {
    final controllers = await _buildControllers(
      notification: _notification(type: 'payout_completed'),
    );

    await _pumpNotifications(tester, controllers);
    await _tapNotification(tester);

    expect(find.byType(PTEarningsPage), findsOneWidget);
  });
}
