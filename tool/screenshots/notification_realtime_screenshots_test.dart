// Renders the home bell and notifications page before/after a simulated
// Realtime INSERT, and writes PNGs to docs/screenshots/. Run manually:
//
//   flutter test tool/screenshots/notification_realtime_screenshots_test.dart
//
// This file lives outside test/ on purpose: it needs the Flutter SDK's Roboto
// and MaterialIcons fonts to produce readable screenshots, so it is a local
// documentation tool rather than part of the CI test suite.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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
import 'package:ontrain/feature/book/home/homeTab.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/earningsRepository.dart';
import 'package:ontrain/repo/notificationRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';
import 'package:ontrain/repo/payoutRepository.dart';
import 'package:provider/provider.dart';

import '../../test/test_utils/mock_supabase.mocks.dart';

const _screenshotWidth = 430.0;
const _screenshotHeight = 932.0;

final GlobalKey _captureKey = GlobalKey();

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
  Future<Result<int>> fetchAvailableEarnings(String ptId) async =>
      Result.success(0);

  @override
  Future<Result<int>> fetchPendingEarnings(String ptId) async =>
      Result.success(0);

  @override
  Future<Result<int>> fetchPaidOutEarnings(String ptId) async =>
      Result.success(0);

  @override
  Future<Result<List<PTEarnings>>> fetchEarningsHistory(String ptId) async =>
      Result.success(const []);
}

class _FakePayoutRepository extends PayoutRepository {
  _FakePayoutRepository() : super(supabaseClient: MockSupabaseClient());

  @override
  Future<Result<List<Payout>>> fetchPayoutsByPT(String ptId) async =>
      Result.success(const []);

  @override
  Future<Result<int>> fetchMinPayoutAmount() async => Result.success(50000);
}

UserData _user() {
  return UserData(
    id: 'client-1',
    email: 'client@test.com',
    fullName: 'Test Client',
    role: UserRole.client,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );
}

ontrain_notification.Notification _notification({
  required String id,
  required String title,
  required String body,
  required bool isRead,
  required DateTime createdAt,
}) {
  return ontrain_notification.Notification(
    id: id,
    userId: 'client-1',
    type: 'booking_confirmed',
    title: title,
    body: body,
    isRead: isRead,
    createdAt: createdAt,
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

Future<_Controllers> _buildControllers() async {
  final user = _user();
  final auth = AuthController(repo: _FakeAuthrepo(user));
  await auth.getCurrentUserData();

  final notificationRepository = _FakeNotificationRepository([
    _notification(
      id: 'notification-1',
      title: 'Booking confirmed',
      body: 'Your session on 10/12 at 18:00 is confirmed.',
      isRead: false,
      createdAt: DateTime(2026, 12, 9, 8),
    ),
    _notification(
      id: 'notification-2',
      title: 'Payout completed',
      body: 'Your 250,000 VND payout was sent to your bank account.',
      isRead: false,
      createdAt: DateTime(2026, 12, 8, 16),
    ),
    _notification(
      id: 'notification-3',
      title: 'Session completed',
      body: 'How did your last session go? Leave a review.',
      isRead: true,
      createdAt: DateTime(2026, 12, 7, 19),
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

Future<void> _loadFonts() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot == null) {
    throw StateError('FLUTTER_ROOT is not set; run with `flutter test`.');
  }
  final fontsDir = Directory('$flutterRoot/bin/cache/artifacts/material_fonts');
  if (!fontsDir.existsSync()) {
    throw StateError('Flutter fonts not found at ${fontsDir.path}');
  }

  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(
        Future.value(
          File('${fontsDir.path}/$file').readAsBytesSync().buffer.asByteData(),
        ),
      );
    }
    await loader.load();
  }

  await load('Roboto', [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
  ]);
  await load('MaterialIcons', ['materialicons-regular.otf']);
}

Future<void> _pump(
  WidgetTester tester,
  _Controllers controllers,
  Widget screen,
) async {
  await tester.binding.setSurfaceSize(
    const Size(_screenshotWidth, _screenshotHeight),
  );

  await tester.pumpWidget(
    RepaintBoundary(
      key: _captureKey,
      child: MultiProvider(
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
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Roboto'),
          home: Scaffold(body: screen),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String fileName) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_captureKey),
  );
  // toImage() must run in the real async zone: outside it the raster thread
  // leaves a task pending and the test binding hangs while tearing down.
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('docs/screenshots/$fileName')
      ..createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('a realtime notification raises the badge and updates the list', (
    tester,
  ) async {
    final controllers = await _buildControllers();
    await _pump(tester, controllers, const HomeTab());

    expect(controllers.notifications.unreadCount, 2);
    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('2')),
      findsOneWidget,
    );
    await _capture(tester, 'notification-realtime-badge-before.png');

    // This is the event the Supabase channel forwards; no fetch is involved.
    controllers.notificationRepository.emit(
      _notification(
        id: 'notification-4',
        title: 'Booking reminder',
        body: 'Your session with Nguyen Van Hung starts in 1 hour.',
        isRead: false,
        createdAt: DateTime(2026, 12, 9, 9, 30),
      ),
    );
    await tester.pumpAndSettle();

    expect(controllers.notifications.unreadCount, 3);
    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('3')),
      findsOneWidget,
    );
    await _capture(tester, 'notification-realtime-badge-after.png');

    await tester.tap(find.byIcon(Icons.notifications_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Booking reminder'), findsOneWidget);
    await _capture(tester, 'notification-realtime-list-after.png');
  });
}
