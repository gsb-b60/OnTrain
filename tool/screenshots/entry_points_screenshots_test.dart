// Renders the screens that gained navigation entry points in this change and
// writes PNGs to docs/screenshots/. Run manually from the repository root:
//
//   flutter test tool/screenshots/entry_points_screenshots_test.dart
//
// The "before" images are recorded against the parent commit with:
//
//   flutter test tool/screenshots/entry_points_screenshots_test.dart \
//     --dart-define=CAPTURE_PHASE=before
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
import 'package:ontrain/controller/ptEarningsController.dart';
import 'package:ontrain/data/enum/disputeStatus.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/object/dispute.dart';
import 'package:ontrain/data/object/notification.dart' as ontrain_notification;
import 'package:ontrain/data/object/payout.dart';
import 'package:ontrain/data/object/pt_earnings.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/book/home/homeTab.dart';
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

import '../../test/test_utils/mock_supabase.mocks.dart';

const _screenshotWidth = 430.0;
const _screenshotHeight = 932.0;
const _capturePhase = String.fromEnvironment(
  'CAPTURE_PHASE',
  defaultValue: 'after',
);

final GlobalKey _captureKey = GlobalKey();

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo(this.user) : super(supabaseClient: MockSupabaseClient());

  final UserData user;

  @override
  Future<Result<UserData>> getCurrentUser() async => Result.success(user);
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
  }) async => Result.success(List.of(items));

  @override
  Future<Result<int>> fetchUnreadCount(String userId) async {
    return Result.success(
      items.where((notification) => !notification.isRead).length,
    );
  }
}

class _FakeBookingRepository extends BookingRepository {
  _FakeBookingRepository(this.disputes)
    : super(supabaseClient: MockSupabaseClient());

  final List<Dispute> disputes;

  @override
  Future<Result<List<Booking>>> fetchBookingsByClientId(String clientId) async {
    return Result.success(const []);
  }

  @override
  Future<Result<List<Dispute>>> fetchDisputesByUser(String userId) async {
    return Result.success(List.of(disputes));
  }
}

class _FakeEarningsRepository extends EarningsRepository {
  _FakeEarningsRepository() : super(supabaseClient: MockSupabaseClient());

  @override
  Future<Result<int>> fetchAvailableEarnings(String ptId) async {
    return Result.success(250000);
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
    fullName: role == UserRole.pt ? 'Nguyễn Văn Hưng' : 'Test Client',
    role: role,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );
}

ontrain_notification.Notification _notification(int index, bool isRead) {
  return ontrain_notification.Notification(
    id: 'notification-$index',
    userId: 'client-1',
    type: 'booking_confirmed',
    title: index == 0 ? 'Booking confirmed' : 'Session completed',
    body: index == 0
        ? 'Nguyễn Văn Hưng confirmed your session on 08/12 at 18:00.'
        : 'How did it go? Leave a review.',
    isRead: isRead,
    createdAt: DateTime(2026, 12, 7, 9, 30).subtract(Duration(days: index)),
  );
}

Dispute _dispute() {
  return Dispute(
    id: 'dispute-1',
    bookingId: 'booking-12345678',
    raisedBy: 'client-1',
    againstUserId: 'pt-1',
    reason: 'The trainer cancelled without notice.',
    status: DisputeStatus.open,
    createdAt: DateTime(2026, 12, 7, 9),
  );
}

class _Controllers {
  _Controllers({
    required this.auth,
    required this.notifications,
    required this.bookings,
    required this.earnings,
  });

  final AuthController auth;
  final NotificationController notifications;
  final Bookingcontroller bookings;
  final PTEarningsController earnings;
}

Future<_Controllers> _buildControllers(UserRole role) async {
  final auth = AuthController(repo: _FakeAuthrepo(_user(role)));
  await auth.getCurrentUserData();

  final notifications = NotificationController(
    repository: _FakeNotificationRepository([
      _notification(0, false),
      _notification(1, false),
      _notification(2, true),
    ]),
    authController: auth,
  );
  await notifications.fetchNotifications();
  await notifications.fetchUnreadCount();

  final client = MockSupabaseClient();
  final bookings = Bookingcontroller(
    repository: _FakeBookingRepository([_dispute()]),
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

  testWidgets('the home bell opens notifications', (tester) async {
    final controllers = await _buildControllers(UserRole.client);
    await _pump(tester, controllers, const HomeTab());

    await _capture(tester, 'entry-points-home-$_capturePhase.png');

    if (_capturePhase == 'before') {
      expect(find.byIcon(Icons.notifications_outlined), findsNothing);
      return;
    }

    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.notifications_outlined));
    await tester.pumpAndSettle();
    await _capture(tester, 'entry-points-notifications-$_capturePhase.png');
  });

  testWidgets('the profile earnings tile opens earnings for a PT', (
    tester,
  ) async {
    final controllers = await _buildControllers(UserRole.pt);
    await _pump(tester, controllers, const ProfilePage(isMainScreen: true));

    await _capture(tester, 'entry-points-profile-$_capturePhase.png');

    if (_capturePhase == 'before') {
      expect(find.text('My Earnings'), findsNothing);
      return;
    }

    expect(find.text('My Earnings'), findsOneWidget);
    await tester.tap(find.text('My Earnings'));
    await tester.pumpAndSettle();
    await _capture(tester, 'entry-points-earnings-$_capturePhase.png');
  });

  testWidgets('the sessions header opens the disputes list', (tester) async {
    final controllers = await _buildControllers(UserRole.client);
    await _pump(tester, controllers, const SessionPage());

    await _capture(tester, 'entry-points-sessions-$_capturePhase.png');

    if (_capturePhase == 'before') {
      expect(find.byTooltip('Disputes'), findsNothing);
      return;
    }

    expect(find.byTooltip('Disputes'), findsOneWidget);
    await tester.tap(find.byTooltip('Disputes'));
    await tester.pumpAndSettle();
    await _capture(tester, 'entry-points-disputes-$_capturePhase.png');
  });
}
