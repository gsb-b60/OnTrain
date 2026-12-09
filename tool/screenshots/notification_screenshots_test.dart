// Renders the real NotificationsPage with seeded notifications and writes PNGs
// to docs/screenshots/. Run manually from the repository root:
//
//   flutter test tool/screenshots/notification_screenshots_test.dart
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
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/notification.dart' as ontrain_notification;
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/book/notifications_page.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/notificationRepository.dart';
import 'package:provider/provider.dart';

import '../../test/test_utils/mock_supabase.mocks.dart';

const _screenshotWidth = 430.0;
const _screenshotHeight = 932.0;

final GlobalKey _captureKey = GlobalKey();

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo() : super(supabaseClient: MockSupabaseClient());

  @override
  Future<Result<UserData>> getCurrentUser() async {
    return Result.success(
      UserData(
        id: 'user-1',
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

  @override
  Future<Result<void>> markAllAsRead(String userId) async {
    for (var i = 0; i < items.length; i++) {
      items[i] = items[i].copyWith(isRead: true);
    }
    return Result.success(null);
  }
}

List<ontrain_notification.Notification> _seedNotifications() => [
  ontrain_notification.Notification(
    id: 'notification-1',
    userId: 'user-1',
    type: 'booking_confirmed',
    title: 'Booking confirmed',
    body: 'Trần Thị Mai confirmed your session on 08/12 at 18:00.',
    isRead: false,
    createdAt: DateTime(2026, 12, 7, 9, 30),
  ),
  ontrain_notification.Notification(
    id: 'notification-2',
    userId: 'user-1',
    type: 'payout_completed',
    title: 'Payout completed',
    body: 'Your 250,000 VND payout was sent to your bank account.',
    isRead: false,
    createdAt: DateTime(2026, 12, 6, 16, 10),
  ),
  ontrain_notification.Notification(
    id: 'notification-3',
    userId: 'user-1',
    type: 'booking_completed',
    title: 'Session completed',
    body: 'How did your session with Nguyễn Văn Hưng go? Leave a review.',
    isRead: true,
    createdAt: DateTime(2026, 12, 4, 19, 45),
  ),
];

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

Future<NotificationController> _buildController() async {
  final auth = AuthController(repo: _FakeAuthrepo());
  await auth.getCurrentUserData();

  return NotificationController(
    repository: _FakeNotificationRepository(_seedNotifications()),
    authController: auth,
  );
}

Future<void> _pumpApp(
  WidgetTester tester,
  Widget home, {
  required NotificationController controller,
}) async {
  await tester.binding.setSurfaceSize(
    const Size(_screenshotWidth, _screenshotHeight),
  );

  await tester.pumpWidget(
    RepaintBoundary(
      key: _captureKey,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(
            value: controller.authController,
          ),
          ChangeNotifierProvider<NotificationController>.value(
            value: controller,
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Roboto'),
          home: home,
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

  testWidgets('notifications with unread items', (tester) async {
    final controller = await _buildController();
    await _pumpApp(tester, const NotificationsPage(), controller: controller);

    expect(controller.unreadCount, 2);
    expect(find.text('Mark all read'), findsOneWidget);
    expect(find.text('Booking confirmed'), findsOneWidget);
    expect(find.text('Payout completed'), findsOneWidget);
    await _capture(tester, 'notifications-unread.png');
  });

  testWidgets('notifications after marking all as read', (tester) async {
    final controller = await _buildController();
    await _pumpApp(tester, const NotificationsPage(), controller: controller);

    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();

    // Capture first: on a build where void successes are reported as failures
    // this PNG still shows the unchanged unread screen, which is the "before"
    // evidence for the issue.
    await _capture(tester, 'notifications-all-read.png');

    expect(controller.unreadCount, 0);
    expect(controller.notifications.every((n) => n.isRead), isTrue);
    expect(find.text('Mark all read'), findsNothing);
  });
}
