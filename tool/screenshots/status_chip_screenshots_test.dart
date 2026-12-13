// Renders the three screens that share the new StatusChip widget and writes
// PNGs to docs/screenshots/. Run manually from the repository root:
//
//   flutter test tool/screenshots/status_chip_screenshots_test.dart
//
// "Before" images are recorded against the parent commit with:
//
//   flutter test tool/screenshots/status_chip_screenshots_test.dart \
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
import 'package:ontrain/controller/paymentController.dart';
import 'package:ontrain/controller/ptEarningsController.dart';
import 'package:ontrain/data/enum/bookingStatus.dart';
import 'package:ontrain/data/enum/disputeStatus.dart';
import 'package:ontrain/data/enum/earningsStatus.dart';
import 'package:ontrain/data/enum/payoutStatus.dart';
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/object/dispute.dart';
import 'package:ontrain/data/object/payout.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/pt_earnings.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/PTDisplay/pt_earnings_page.dart';
import 'package:ontrain/feature/book/dispute_page.dart';
import 'package:ontrain/feature/book/sessiondisplay/sessionpage.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/earningsRepository.dart';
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

class _FakeBookingRepository extends BookingRepository {
  _FakeBookingRepository({required this.bookings, required this.disputes})
    : super(supabaseClient: MockSupabaseClient());

  final List<Booking> bookings;
  final List<Dispute> disputes;

  @override
  Future<Result<List<Booking>>> fetchBookingsByClientId(String clientId) async {
    return Result.success(List.of(bookings));
  }

  @override
  Future<Result<List<Dispute>>> fetchDisputesByUser(String userId) async {
    return Result.success(List.of(disputes));
  }
}

class _FakeEarningsRepository extends EarningsRepository {
  _FakeEarningsRepository(this.history)
    : super(supabaseClient: MockSupabaseClient());

  final List<PTEarnings> history;

  @override
  Future<Result<int>> fetchAvailableEarnings(String ptId) async {
    return Result.success(750000);
  }

  @override
  Future<Result<int>> fetchPendingEarnings(String ptId) async {
    return Result.success(150000);
  }

  @override
  Future<Result<int>> fetchPaidOutEarnings(String ptId) async {
    return Result.success(300000);
  }

  @override
  Future<Result<List<PTEarnings>>> fetchEarningsHistory(String ptId) async {
    return Result.success(List.of(history));
  }
}

class _FakePayoutRepository extends PayoutRepository {
  _FakePayoutRepository(this.payouts)
    : super(supabaseClient: MockSupabaseClient());

  final List<Payout> payouts;

  @override
  Future<Result<List<Payout>>> fetchPayoutsByPT(String ptId) async {
    return Result.success(List.of(payouts));
  }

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

PT _trainer() {
  final createdAt = DateTime(2026, 1, 1);
  return PT(
    id: 'pt-1',
    headline: 'Strength coach',
    bio: 'Ten years of powerlifting',
    yearsExperience: 10,
    serviceRadiusKm: 20,
    status: PTStatus.active,
    totalSessionsCompleted: 120,
    autoAcceptBookings: true,
    bookingLeadTimeHours: 2,
    cancellationPolicyHours: 24,
    slug: 'nguyen-van-hung',
    createdAt: createdAt,
    updatedAt: createdAt,
    email: 'hung@test.com',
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
    createdAt: startAt.subtract(const Duration(days: 3)),
    startAt: startAt,
    endAt: startAt.add(const Duration(hours: 1)),
    clientId: 'client-1',
    ptId: 'pt-1',
    status: status,
    priceCents: 500000,
    platformCommissionPercent: 15,
    platformCommissionFixedCents: 0,
    ptEarningsCents: 425000,
    pt: _trainer(),
  );
}

List<Booking> _bookings() {
  final soon = DateTime.now().add(const Duration(days: 2));
  return [
    _booking(
      id: 'booking-confirmed',
      status: BookingStatus.confirmed,
      startAt: soon,
    ),
    _booking(
      id: 'booking-progress',
      status: BookingStatus.inProgress,
      startAt: soon.add(const Duration(hours: 3)),
    ),
    _booking(
      id: 'booking-completed',
      status: BookingStatus.completed,
      startAt: DateTime.now().subtract(const Duration(days: 5)),
    ),
    _booking(
      id: 'booking-cancelled-client',
      status: BookingStatus.cancelledByClient,
      startAt: DateTime.now().subtract(const Duration(days: 8)),
    ),
    _booking(
      id: 'booking-cancelled-pt',
      status: BookingStatus.cancelledByPt,
      startAt: DateTime.now().subtract(const Duration(days: 11)),
    ),
  ];
}

Dispute _dispute(String id, DisputeStatus status, String reason) {
  return Dispute(
    id: id,
    bookingId: '$id-booking-ref',
    raisedBy: 'client-1',
    againstUserId: 'pt-1',
    reason: reason,
    status: status,
    createdAt: DateTime(2026, 12, 7, 9),
  );
}

List<Dispute> _disputes() {
  return [
    _dispute('dispute-open', DisputeStatus.open, 'Trainer cancelled late.'),
    _dispute(
      'dispute-client',
      DisputeStatus.resolvedClient,
      'Session never happened.',
    ),
    _dispute('dispute-pt', DisputeStatus.resolvedPt, 'Client did not attend.'),
    _dispute('dispute-split', DisputeStatus.resolvedSplit, 'Partial session.'),
    _dispute(
      'dispute-refunded',
      DisputeStatus.refunded,
      'Charged for a cancelled session.',
    ),
  ];
}

PTEarnings _earning(
  String id,
  EarningsStatus status,
  int amount, {
  DateTime? createdAt,
}) {
  return PTEarnings(
    id: id,
    ptId: 'pt-1',
    bookingId: '$id-booking-ref',
    amountCents: amount,
    platformCommissionPercent: 15,
    platformCommissionFixedCents: 0,
    platformCommissionCents: (amount * 0.15).round(),
    netAmountCents: amount - (amount * 0.15).round(),
    isReleased: status != EarningsStatus.pending,
    payoutId: status == EarningsStatus.paidOut ? 'payout-1' : null,
    createdAt: createdAt ?? DateTime(2026, 12, 5, 18),
  );
}

Payout _payout(
  String id,
  PayoutStatus status,
  int amount, {
  DateTime? requestedAt,
  String? failureReason,
}) {
  return Payout(
    id: id,
    ptId: 'pt-1',
    amountCents: amount,
    status: status,
    requestedAt: requestedAt ?? DateTime(2026, 12, 4, 10),
    processedAt: status == PayoutStatus.completed
        ? DateTime(2026, 12, 6, 10)
        : null,
    bankAccountName: 'NGUYEN VAN HUNG',
    bankAccountNumber: '0123456789',
    bankName: 'Vietcombank',
    failureReason: failureReason,
  );
}

class _Controllers {
  _Controllers({
    required this.auth,
    required this.bookings,
    required this.earnings,
  });

  final AuthController auth;
  final Bookingcontroller bookings;
  final PTEarningsController earnings;
}

Future<_Controllers> _buildControllers() async {
  final auth = AuthController(repo: _FakeAuthrepo(_user()));
  await auth.getCurrentUserData();

  final bookings = Bookingcontroller(
    repository: _FakeBookingRepository(
      bookings: _bookings(),
      disputes: _disputes(),
    ),
    authController: auth,
    calendarController: Calendarcontroller(),
    paymentController: Paymentcontroller(
      repository: PaymentRepository(supabaseClient: MockSupabaseClient()),
      authController: auth,
    ),
  );

  final earnings = PTEarningsController(
    earningsRepository: _FakeEarningsRepository([
      _earning('earning-pending', EarningsStatus.pending, 300000),
      _earning('earning-released', EarningsStatus.released, 450000),
      _earning('earning-paid', EarningsStatus.paidOut, 600000),
    ]),
    payoutRepository: _FakePayoutRepository([
      _payout('payout-pending', PayoutStatus.pending, 200000),
      _payout('payout-processing', PayoutStatus.processing, 250000),
      _payout('payout-completed', PayoutStatus.completed, 300000),
      _payout(
        'payout-failed',
        PayoutStatus.failed,
        120000,
        failureReason: 'Bank account rejected',
      ),
      _payout('payout-cancelled', PayoutStatus.cancelled, 90000),
    ]),
    authController: auth,
  );

  return _Controllers(auth: auth, bookings: bookings, earnings: earnings);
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
          home: screen,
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

  testWidgets('sessions render their chips through the shared widget', (
    tester,
  ) async {
    final controllers = await _buildControllers();
    await _pump(tester, controllers, const SessionPage());

    expect(find.byType(SessionPage), findsOneWidget);
    await _capture(tester, 'status-chips-sessions-$_capturePhase.png');

    await tester.tap(find.text('Cancelled'));
    await tester.pumpAndSettle();
    await _capture(
      tester,
      'status-chips-sessions-cancelled-$_capturePhase.png',
    );

    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();
    await _capture(
      tester,
      'status-chips-sessions-completed-$_capturePhase.png',
    );
  });

  testWidgets('disputes render every status through the shared widget', (
    tester,
  ) async {
    final controllers = await _buildControllers();
    await _pump(tester, controllers, const DisputePage());

    expect(find.byType(DisputePage), findsOneWidget);
    await _capture(tester, 'status-chips-disputes-$_capturePhase.png');
  });

  testWidgets('earnings and payouts render through the shared widget', (
    tester,
  ) async {
    final controllers = await _buildControllers();
    await _pump(tester, controllers, const PTEarningsPage());

    expect(find.byType(PTEarningsPage), findsOneWidget);
    await _capture(tester, 'status-chips-earnings-$_capturePhase.png');

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -420));
    await tester.pumpAndSettle();
    await _capture(tester, 'status-chips-payouts-$_capturePhase.png');
  });
}
