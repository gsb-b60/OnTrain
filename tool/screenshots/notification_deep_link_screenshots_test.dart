// Renders the real NotificationsPage with a seeded booking notification and
// taps it, writing a PNG of the result to docs/screenshots/. Run manually from
// the repository root:
//
//   flutter test tool/screenshots/notification_deep_link_screenshots_test.dart
//
// Against the unfixed build the tap throws "no route named /session-detail";
// pass --dart-define=CAPTURE_PHASE=before to record that state without failing
// on the missing navigation.
//
// This file lives outside test/ on purpose: it needs the Flutter SDK's Roboto
// and MaterialIcons fonts to produce readable screenshots, so it is a local
// documentation tool rather than part of the CI test suite.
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
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/object/notification.dart' as ontrain_notification;
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/book/notifications_page.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/notificationRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';
import 'package:provider/provider.dart';

import '../../test/test_utils/mock_supabase.mocks.dart';

const _screenshotWidth = 430.0;
const _screenshotHeight = 932.0;
const _capturePhase = String.fromEnvironment(
  'CAPTURE_PHASE',
  defaultValue: 'after',
);

final GlobalKey _captureKey = GlobalKey();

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
  _FakeBookingRepository(this.bookings)
    : super(supabaseClient: MockSupabaseClient());

  final List<Booking> bookings;

  @override
  Future<Result<List<Booking>>> fetchBookingsByClientId(String clientId) async {
    return Result.success(List.of(bookings));
  }
}

PT _seedPT() {
  final createdAt = DateTime(2026, 1, 1);
  return PT(
    id: 'pt-1',
    headline: 'Strength and conditioning',
    bio: 'Powerlifting coach with 8 years on the platform.',
    yearsExperience: 8,
    serviceRadiusKm: 20,
    status: PTStatus.active,
    ratingAvg: 4.8,
    ratingCount: 32,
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

Booking _seedBooking() {
  return Booking(
    id: 'booking-1',
    startAt: DateTime(2026, 12, 8, 18),
    endAt: DateTime(2026, 12, 8, 19, 30),
    clientId: 'client-1',
    ptId: 'pt-1',
    servicePackageId: 'package-1',
    priceCents: 500000,
    platformCommissionPercent: 15,
    platformCommissionFixedCents: 0,
    ptEarningsCents: 425000,
    clientNotes: 'Focus on deadlift technique.',
    pt: _seedPT(),
  );
}

ontrain_notification.Notification _seedNotification() {
  return ontrain_notification.Notification(
    id: 'notification-1',
    userId: 'client-1',
    type: 'booking_confirmed',
    title: 'Booking confirmed',
    body: 'Nguyễn Văn Hưng confirmed your session on 08/12 at 18:00.',
    data: const {'booking_id': 'booking-1'},
    isRead: false,
    createdAt: DateTime(2026, 12, 7, 9, 30),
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

Future<
  ({
    AuthController auth,
    NotificationController notifications,
    Bookingcontroller bookings,
  })
>
_buildControllers() async {
  final auth = AuthController(repo: _FakeAuthrepo());
  await auth.getCurrentUserData();

  final notifications = NotificationController(
    repository: _FakeNotificationRepository([_seedNotification()]),
    authController: auth,
  );
  await notifications.fetchNotifications();
  await notifications.fetchUnreadCount();

  final bookings = Bookingcontroller(
    repository: _FakeBookingRepository([_seedBooking()]),
    authController: auth,
    calendarController: Calendarcontroller(),
    paymentController: Paymentcontroller(
      repository: PaymentRepository(supabaseClient: MockSupabaseClient()),
      authController: auth,
    ),
  );
  // The lookup in the fixed build resolves notifications to already-loaded
  // bookings, so seed the cache the same way the Sessions tab does.
  await bookings.fetchBookingsForClient('client-1');

  return (auth: auth, notifications: notifications, bookings: bookings);
}

Future<void> _pumpApp(
  WidgetTester tester,
  ({
    AuthController auth,
    NotificationController notifications,
    Bookingcontroller bookings,
  })
  controllers,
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
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Roboto'),
          home: const NotificationsPage(),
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

  testWidgets('tapping a booking notification opens the booking details', (
    tester,
  ) async {
    final controllers = await _buildControllers();
    await _pumpApp(tester, controllers);

    expect(find.text('Booking confirmed'), findsOneWidget);

    await tester.tap(find.text('Booking confirmed'));
    await tester.pumpAndSettle();

    await _capture(tester, 'notification-deep-link-$_capturePhase.png');

    // On the unfixed build the tap throws "no route named /session-detail" and
    // the screenshot above still shows the notification list. The before image
    // is recorded with --dart-define=CAPTURE_PHASE=before, which skips this
    // assertion so the harness itself does not fail while documenting the bug.
    if (_capturePhase != 'before') {
      expect(
        find.text('Booking Details'),
        findsOneWidget,
        reason: 'the notification should push the booking details screen',
      );
    }
  });
}
