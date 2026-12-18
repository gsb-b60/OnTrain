// Captures the trainer Sessions tabs before and after role-scoped loading
// and card rendering. Run manually from the repository root:
//
//   flutter test tool/screenshots/pt_sessions_screenshots_test.dart
//
// The "before" images are recorded against the parent commit with:
//
//   flutter test tool/screenshots/pt_sessions_screenshots_test.dart \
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
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/calendarController.dart';
import 'package:ontrain/controller/paymentController.dart';
import 'package:ontrain/data/enum/bookingStatus.dart';
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/book/sessiondisplay/sessionpage.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/bookingRepository.dart';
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

UserData _clientUser() {
  return UserData(
    id: 'client-1',
    email: 'minh.anh@ontrain.vn',
    fullName: 'Trần Minh Anh',
    phone: '+84 987 654 321',
    role: UserRole.client,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );
}

PT _pt() {
  return PT(
    id: 'pt-1',
    headline: 'Strength & mobility coach',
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
    email: 'hung.nguyen@ontrain.vn',
    fullName: 'Nguyễn Văn Hưng',
    isVerified: true,
  );
}

Booking _booking({
  required String id,
  required BookingStatus status,
  required DateTime startAt,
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
    pt: _pt(),
    client: _clientUser(),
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
  _FakeBookingRepository repository,
) async {
  await tester.binding.setSurfaceSize(
    const Size(_screenshotWidth, _screenshotHeight),
  );

  final client = MockSupabaseClient();
  final auth = AuthController(repo: _FakeAuthrepo(_ptUser()));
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

  await tester.pumpWidget(
    RepaintBoundary(
      key: _captureKey,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(value: auth),
          ChangeNotifierProvider<Bookingcontroller>.value(value: bookings),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(fontFamily: 'Roboto'),
          home: const SessionPage(),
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

  testWidgets('trainer upcoming tab loads the PT session list', (tester) async {
    final now = DateTime.now();
    final repository = _FakeBookingRepository(
      clientBookings: const [],
      ptBookings: [
        _booking(
          id: 'booking-upcoming',
          status: BookingStatus.confirmed,
          startAt: now.add(const Duration(days: 3)),
        ),
      ],
    );
    await _pump(tester, repository);

    await _capture(tester, 'pt-sessions-upcoming-$_capturePhase.png');

    if (_capturePhase == 'before') {
      expect(find.text('No upcoming sessions'), findsOneWidget);
      expect(find.text('Client: Trần Minh Anh'), findsNothing);
      return;
    }

    expect(find.text('No upcoming sessions'), findsNothing);
    expect(find.text('Client: Trần Minh Anh'), findsOneWidget);
    expect(find.text('minh.anh@ontrain.vn'), findsOneWidget);
    expect(find.text('PT. Nguyễn Văn Hưng'), findsNothing);
  });

  testWidgets('trainer completed and cancelled cards hide client actions', (
    tester,
  ) async {
    final now = DateTime.now();
    final bookings = [
      _booking(
        id: 'booking-completed',
        status: BookingStatus.completed,
        startAt: now.subtract(const Duration(days: 2)),
      ),
      _booking(
        id: 'booking-cancelled',
        status: BookingStatus.cancelledByClient,
        startAt: now.subtract(const Duration(days: 5)),
      ),
    ];
    // Both fetch paths return the same rows so the card itself can be compared
    // across phases even though old builds only queried the client list.
    final repository = _FakeBookingRepository(
      clientBookings: bookings,
      ptBookings: bookings,
    );
    await _pump(tester, repository);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Completed'));
    await tester.pumpAndSettle();

    await _capture(tester, 'pt-sessions-completed-$_capturePhase.png');

    if (_capturePhase == 'before') {
      expect(find.text('PT. Nguyễn Văn Hưng'), findsOneWidget);
      expect(find.text('ReBook'), findsOneWidget);
      expect(find.text('Review'), findsOneWidget);
    } else {
      expect(find.text('PT. Nguyễn Văn Hưng'), findsNothing);
      expect(find.text('Client: Trần Minh Anh'), findsOneWidget);
      expect(find.text('minh.anh@ontrain.vn'), findsOneWidget);
      expect(find.text('ReBook'), findsNothing);
      expect(find.text('Review'), findsNothing);
    }

    await tester.tap(find.widgetWithText(ElevatedButton, 'Cancelled'));
    await tester.pumpAndSettle();

    await _capture(tester, 'pt-sessions-cancelled-$_capturePhase.png');

    if (_capturePhase == 'before') {
      expect(find.text('PT. Nguyễn Văn Hưng'), findsOneWidget);
      expect(find.text('Add Review'), findsOneWidget);
    } else {
      expect(find.text('Client: Trần Minh Anh'), findsOneWidget);
      expect(find.text('minh.anh@ontrain.vn'), findsOneWidget);
      expect(find.text('Add Review'), findsNothing);
    }
  });
}
