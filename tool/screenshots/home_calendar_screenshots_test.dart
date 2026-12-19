// Captures the home dashboard calendar before and after it is backed by the
// signed-in user's real bookings. Run manually from the repository root:
//
//   flutter test tool/screenshots/home_calendar_screenshots_test.dart
//
// The "before" images are recorded against the parent commit with:
//
//   flutter test tool/screenshots/home_calendar_screenshots_test.dart \
//     --dart-define=CAPTURE_PHASE=before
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
import 'package:ontrain/L10n/l10n.dart';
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
  _FakeAuthrepo(this.user) : super(supabaseClient: MockSupabaseClient());

  final UserData user;

  @override
  Future<Result<UserData>> getCurrentUser() async => Result.success(user);
}

class _FakeBookingRepository extends BookingRepository {
  _FakeBookingRepository({
    required this.clientBookings,
    required this.ptBookings,
  }) : super(supabaseClient: MockSupabaseClient());

  final List<Booking> clientBookings;
  final List<Booking> ptBookings;

  @override
  Future<Result<List<Booking>>> fetchBookingsByClientId(String clientId) async {
    return Result.success(List.of(clientBookings));
  }

  @override
  Future<Result<List<Booking>>> fetchBookingByPTID(String ptId) async {
    return Result.success(List.of(ptBookings));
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

UserData _ptUser() {
  return UserData(
    id: 'pt-1',
    email: 'hung.nguyen@ontrain.vn',
    fullName: 'Nguyễn Văn Hưng',
    phone: '+84 912 345 678',
    role: UserRole.pt,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );
}

UserData _clientUser({
  String id = 'client-1',
  String fullName = 'Trần Minh Anh',
  String email = 'minh.anh@ontrain.vn',
}) {
  return UserData(
    id: id,
    email: email,
    fullName: fullName,
    phone: '+84 987 654 321',
    role: UserRole.client,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );
}

PT _pt({
  String id = 'pt-1',
  String fullName = 'Nguyễn Văn Hưng',
  String email = 'hung.nguyen@ontrain.vn',
  String headline = 'Strength & mobility coach',
}) {
  return PT(
    id: id,
    headline: headline,
    bio: '',
    yearsExperience: 6,
    serviceRadiusKm: 20,
    status: PTStatus.active,
    totalSessionsCompleted: 48,
    autoAcceptBookings: true,
    bookingLeadTimeHours: 2,
    cancellationPolicyHours: 24,
    slug: 'hung-nguyen',
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
    email: email,
    fullName: fullName,
    isVerified: true,
  );
}

DateTime _todayAt(int hour, int minute) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, hour, minute);
}

Booking _booking({
  required String id,
  required BookingStatus status,
  required DateTime startAt,
  PT? pt,
  UserData? client,
}) {
  return Booking(
    id: id,
    startAt: startAt,
    endAt: startAt.add(const Duration(hours: 1, minutes: 30)),
    clientId: 'client-1',
    ptId: 'pt-1',
    priceCents: 500000,
    platformCommissionPercent: 15,
    platformCommissionFixedCents: 0,
    ptEarningsCents: 425000,
    status: status,
    pt: pt ?? _pt(),
    client: client ?? _clientUser(),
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

Future<void> _pumpHomeTab(
  WidgetTester tester, {
  required _FakeBookingRepository repository,
  required UserData user,
}) async {
  await tester.binding.setSurfaceSize(
    const Size(_screenshotWidth, _screenshotHeight),
  );
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final client = MockSupabaseClient();
  final auth = AuthController(
    repo: _FakeAuthrepo(user),
    supabaseClient: client,
  );
  await auth.getCurrentUserData();
  final bookings = Bookingcontroller(
    repository: repository,
    authController: auth,
    calendarController: Calendarcontroller(),
    paymentController: Paymentcontroller(
      repository: PaymentRepository(supabaseClient: client),
      authController: auth,
    ),
  );
  // The Sessions tab already loads this data; simulate a signed-in user whose
  // bookings are in the controller when the dashboard renders.
  await bookings.fetchBookingsForCurrentUser();
  final notifications = NotificationController(
    repository: _FakeNotificationRepository(),
    authController: auth,
  );

  await tester.pumpWidget(
    RepaintBoundary(
      key: _captureKey,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(value: auth),
          ChangeNotifierProvider<Bookingcontroller>.value(value: bookings),
          ChangeNotifierProvider<NotificationController>.value(
            value: notifications,
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(fontFamily: 'Roboto'),
          home: const Scaffold(body: HomeTab()),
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

  testWidgets('client dashboard shows today\'s bookings on the calendar', (
    tester,
  ) async {
    final hung = _pt();
    final ha = _pt(
      id: 'pt-2',
      fullName: 'Trần Thu Hà',
      email: 'ha.tran@ontrain.vn',
      headline: 'Yoga & recovery',
    );
    final repository = _FakeBookingRepository(
      clientBookings: [
        _booking(
          id: 'booking-morning',
          status: BookingStatus.confirmed,
          startAt: _todayAt(9, 0),
          pt: hung,
        ),
        _booking(
          id: 'booking-afternoon',
          status: BookingStatus.pending,
          startAt: _todayAt(14, 30),
          pt: ha,
        ),
      ],
      ptBookings: const [],
    );
    await _pumpHomeTab(tester, repository: repository, user: _clientUser());

    await _capture(tester, 'home-calendar-client-$_capturePhase.png');

    if (_capturePhase == 'before') {
      expect(find.text('PT. Nguyễn Văn Hưng'), findsNothing);
      expect(find.text('PT. Trần Thu Hà'), findsNothing);
      expect(find.text('09:00 - 10:30'), findsNothing);
      return;
    }

    expect(find.text('PT. Nguyễn Văn Hưng'), findsOneWidget);
    expect(find.text('PT. Trần Thu Hà'), findsOneWidget);
    expect(find.text('09:00 - 10:30'), findsOneWidget);
    expect(find.text('14:30 - 16:00'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
  });

  testWidgets('trainer dashboard shows the clients booked for today', (
    tester,
  ) async {
    final repository = _FakeBookingRepository(
      clientBookings: const [],
      ptBookings: [
        _booking(
          id: 'booking-morning',
          status: BookingStatus.confirmed,
          startAt: _todayAt(8, 0),
          pt: _pt(),
          client: _clientUser(),
        ),
        _booking(
          id: 'booking-evening',
          status: BookingStatus.confirmed,
          startAt: _todayAt(16, 0),
          pt: _pt(),
          client: _clientUser(
            id: 'client-2',
            fullName: 'Lê Quốc Bảo',
            email: 'quoc.bao@ontrain.vn',
          ),
        ),
      ],
    );
    await _pumpHomeTab(tester, repository: repository, user: _ptUser());

    await _capture(tester, 'home-calendar-pt-$_capturePhase.png');

    if (_capturePhase == 'before') {
      expect(find.text('Client: Trần Minh Anh'), findsNothing);
      expect(find.text('Client: Lê Quốc Bảo'), findsNothing);
      return;
    }

    expect(find.text('Client: Trần Minh Anh'), findsOneWidget);
    expect(find.text('Client: Lê Quốc Bảo'), findsOneWidget);
    expect(find.text('08:00 - 09:30'), findsOneWidget);
    expect(find.text('16:00 - 17:30'), findsOneWidget);
    expect(find.text('PT. Nguyễn Văn Hưng'), findsNothing);
  });
}
