// Renders the two calendars touched by the dead-code cleanup and writes PNGs
// to docs/screenshots/. Run manually from the repository root:
//
//   flutter test tool/screenshots/dead_code_screenshots_test.dart
//
// "Before" images are recorded against the parent commit with:
//
//   flutter test tool/screenshots/dead_code_screenshots_test.dart \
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
import 'package:ontrain/controller/notificationController.dart';
import 'package:ontrain/data/enum/bookingStatus.dart';
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/object/notification.dart' as ontrain_notification;
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/service_package.dart';
import 'package:ontrain/data/object/time_slot.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/book/bookingScreen.dart';
import 'package:ontrain/feature/book/home/homeTab.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/notificationRepository.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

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

ontrain_notification.Notification _notification(int index, bool isRead) {
  return ontrain_notification.Notification(
    id: 'notification-$index',
    userId: 'client-1',
    type: 'booking_confirmed',
    title: index == 0 ? 'Booking confirmed' : 'Session completed',
    body: index == 0
        ? 'Nguyễn Văn Hưng confirmed your session on 09/12 at 09:00.'
        : 'How did it go? Leave a review.',
    isRead: isRead,
    createdAt: DateTime(2026, 12, 7, 9, 30).subtract(Duration(days: index)),
  );
}

PT _pt() {
  return PT(
    id: 'pt-1',
    headline: 'Strength & mobility coach',
    bio: 'Certified personal trainer.',
    yearsExperience: 6,
    serviceRadiusKm: 20,
    status: PTStatus.active,
    totalSessionsCompleted: 240,
    autoAcceptBookings: true,
    bookingLeadTimeHours: 12,
    cancellationPolicyHours: 24,
    slug: 'nguyen-van-hung',
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
    email: 'pt@test.com',
    fullName: 'Nguyễn Văn Hưng',
    isVerified: true,
  );
}

ServicePackage _package(String id, String name, int priceCents) {
  return ServicePackage(
    id: id,
    ptId: 'pt-1',
    name: name,
    priceCents: priceCents,
    durationMinutes: 60,
    isActive: true,
  );
}

TimeSlot _slot({
  required String id,
  required DateTime start,
  required ServicePackage package,
}) {
  return TimeSlot(
    id: id,
    ptId: 'pt-1',
    servicePackageId: package.id,
    startAt: start,
    endAt: start.add(const Duration(hours: 1)),
    timezone: 'Asia/Ho_Chi_Minh',
    isAvailable: true,
    isBooked: false,
    servicePackage: package,
  );
}

Booking _booking(DateTime start) {
  return Booking(
    id: 'booking-1',
    startAt: start,
    endAt: start.add(const Duration(hours: 1)),
    clientId: 'client-1',
    ptId: 'pt-1',
    status: BookingStatus.confirmed,
    priceCents: 450000,
    platformCommissionPercent: 0.15,
    platformCommissionFixedCents: 0,
    ptEarningsCents: 382500,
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

Future<void> _pumpWidget(
  WidgetTester tester,
  Widget screen, {
  List<SingleChildWidget> providers = const [],
}) async {
  await tester.binding.setSurfaceSize(
    const Size(_screenshotWidth, _screenshotHeight),
  );

  Widget app = MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'Roboto'),
    home: Scaffold(body: screen),
  );
  if (providers.isNotEmpty) {
    app = MultiProvider(providers: providers, child: app);
  }

  await tester.pumpWidget(RepaintBoundary(key: _captureKey, child: app));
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

  testWidgets('the home calendar keeps its shared styling', (tester) async {
    final auth = AuthController(repo: _FakeAuthrepo(_user()));
    await auth.getCurrentUserData();
    final notifications = NotificationController(
      repository: _FakeNotificationRepository([
        _notification(0, false),
        _notification(1, true),
      ]),
      authController: auth,
    );
    await notifications.fetchUnreadCount();

    await _pumpWidget(
      tester,
      const HomeTab(),
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<NotificationController>.value(
          value: notifications,
        ),
      ],
    );

    await _capture(tester, 'dead-code-home-calendar-$_capturePhase.png');
  });

  testWidgets('the booking calendar keeps its slots and booked state', (
    tester,
  ) async {
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    final strength = _package('pkg-strength', 'Strength', 350000);
    final mobility = _package('pkg-mobility', 'Mobility', 250000);
    final slots = [
      _slot(
        id: 'slot-1',
        start: day.add(const Duration(hours: 8)),
        package: strength,
      ),
      _slot(
        id: 'slot-2',
        start: day.add(const Duration(hours: 9)),
        package: strength,
      ),
      _slot(
        id: 'slot-3',
        start: day.add(const Duration(hours: 10)),
        package: strength,
      ),
      _slot(
        id: 'slot-4',
        start: day.add(const Duration(hours: 14)),
        package: mobility,
      ),
    ];

    await _pumpWidget(
      tester,
      TableCalendarBooking(
        pt: _pt(),
        ptBookings: [_booking(day.add(const Duration(hours: 9)))],
        slotsForDate: slots,
        onDateSelected: (_) {},
        onSlotTap: (_) {},
      ),
    );

    await _capture(tester, 'dead-code-booking-calendar-$_capturePhase.png');
  });
}
