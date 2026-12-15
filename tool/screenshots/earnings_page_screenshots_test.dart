// Renders every state of the PT earnings page that the split widgets cover
// and writes PNGs to docs/screenshots/. Run manually from the repository root:
//
//   flutter test tool/screenshots/earnings_page_screenshots_test.dart
//
// "Before" images are recorded against the parent commit with:
//
//   flutter test tool/screenshots/earnings_page_screenshots_test.dart \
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
import 'package:ontrain/controller/ptEarningsController.dart';
import 'package:ontrain/data/enum/earningsStatus.dart';
import 'package:ontrain/data/enum/payoutStatus.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/payout.dart';
import 'package:ontrain/data/object/pt_earnings.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/PTDisplay/pt_earnings_page.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/earningsRepository.dart';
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

class _FakeEarningsRepository extends EarningsRepository {
  _FakeEarningsRepository({
    required this.available,
    required this.pending,
    required this.paidOut,
    required this.history,
  }) : super(supabaseClient: MockSupabaseClient());

  final int available;
  final int pending;
  final int paidOut;
  final List<PTEarnings> history;

  @override
  Future<Result<int>> fetchAvailableEarnings(String ptId) async {
    return Result.success(available);
  }

  @override
  Future<Result<int>> fetchPendingEarnings(String ptId) async {
    return Result.success(pending);
  }

  @override
  Future<Result<int>> fetchPaidOutEarnings(String ptId) async {
    return Result.success(paidOut);
  }

  @override
  Future<Result<List<PTEarnings>>> fetchEarningsHistory(String ptId) async {
    return Result.success(List.of(history));
  }
}

class _FakePayoutRepository extends PayoutRepository {
  _FakePayoutRepository({required this.payouts})
    : super(supabaseClient: MockSupabaseClient());

  final List<Payout> payouts;

  @override
  Future<Result<List<Payout>>> fetchPayoutsByPT(String ptId) async {
    return Result.success(List.of(payouts));
  }

  @override
  Future<Result<int>> fetchMinPayoutAmount() async {
    return Result.success(50000);
  }
}

UserData _user() {
  return UserData(
    id: 'pt-1',
    email: 'pt@test.com',
    fullName: 'Nguyễn Văn Hưng',
    role: UserRole.pt,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );
}

PTEarnings _earning(
  String id,
  String bookingId,
  EarningsStatus status,
  int amount, {
  required DateTime createdAt,
}) {
  return PTEarnings(
    id: id,
    ptId: 'pt-1',
    bookingId: bookingId,
    amountCents: amount,
    platformCommissionPercent: 15,
    platformCommissionFixedCents: 0,
    platformCommissionCents: (amount * 0.15).round(),
    netAmountCents: amount - (amount * 0.15).round(),
    isReleased: status != EarningsStatus.pending,
    payoutId: status == EarningsStatus.paidOut ? 'payout-1' : null,
    createdAt: createdAt,
  );
}

Payout _payout(
  String id,
  PayoutStatus status,
  int amount, {
  required DateTime requestedAt,
  DateTime? processedAt,
  String? failureReason,
}) {
  return Payout(
    id: id,
    ptId: 'pt-1',
    amountCents: amount,
    status: status,
    requestedAt: requestedAt,
    processedAt: processedAt,
    bankAccountName: 'NGUYEN VAN HUNG',
    bankAccountNumber: '0123456789',
    bankName: 'Vietcombank',
    failureReason: failureReason,
  );
}

Future<PTEarningsController> _buildController({
  required int available,
  required int pending,
  required int paidOut,
  required List<PTEarnings> earnings,
  required List<Payout> payouts,
}) async {
  final auth = AuthController(repo: _FakeAuthrepo(_user()));
  await auth.getCurrentUserData();

  return PTEarningsController(
    earningsRepository: _FakeEarningsRepository(
      available: available,
      pending: pending,
      paidOut: paidOut,
      history: earnings,
    ),
    payoutRepository: _FakePayoutRepository(payouts: payouts),
    authController: auth,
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

Future<void> _pump(WidgetTester tester, PTEarningsController controller) async {
  await tester.binding.setSurfaceSize(
    const Size(_screenshotWidth, _screenshotHeight),
  );

  await tester.pumpWidget(
    RepaintBoundary(
      key: _captureKey,
      child: ChangeNotifierProvider<PTEarningsController>.value(
        value: controller,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Roboto'),
          home: const PTEarningsPage(),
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

List<PTEarnings> _earningsHistory() {
  return [
    _earning(
      'earning-pending',
      'a1b2c3d4-booking-ref',
      EarningsStatus.pending,
      300000,
      createdAt: DateTime(2026, 12, 10, 9, 30),
    ),
    _earning(
      'earning-released',
      'b2c3d4e5-booking-ref',
      EarningsStatus.released,
      450000,
      createdAt: DateTime(2026, 12, 9, 18),
    ),
    _earning(
      'earning-paid',
      'c3d4e5f6-booking-ref',
      EarningsStatus.paidOut,
      600000,
      createdAt: DateTime(2026, 12, 8, 14, 15),
    ),
  ];
}

List<Payout> _payouts() {
  return [
    _payout(
      'payout-pending',
      PayoutStatus.pending,
      200000,
      requestedAt: DateTime(2026, 12, 11, 10),
    ),
    _payout(
      'payout-processing',
      PayoutStatus.processing,
      250000,
      requestedAt: DateTime(2026, 12, 10, 10),
    ),
    _payout(
      'payout-completed',
      PayoutStatus.completed,
      300000,
      requestedAt: DateTime(2026, 12, 4, 10),
      processedAt: DateTime(2026, 12, 6, 10),
    ),
    _payout(
      'payout-failed',
      PayoutStatus.failed,
      120000,
      requestedAt: DateTime(2026, 12, 2, 10),
      failureReason: 'Bank account rejected',
    ),
    _payout(
      'payout-cancelled',
      PayoutStatus.cancelled,
      90000,
      requestedAt: DateTime(2026, 12, 1, 10),
    ),
  ];
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('earnings summary and history', (tester) async {
    final controller = await _buildController(
      available: 750000,
      pending: 150000,
      paidOut: 300000,
      earnings: _earningsHistory(),
      payouts: _payouts(),
    );
    await _pump(tester, controller);

    expect(find.text('Earnings'), findsOneWidget);
    expect(find.text('Available Balance'), findsOneWidget);
    await _capture(tester, 'earnings-page-top-$_capturePhase.png');
  });

  testWidgets('payout history list', (tester) async {
    final controller = await _buildController(
      available: 750000,
      pending: 150000,
      paidOut: 300000,
      earnings: _earningsHistory(),
      payouts: _payouts(),
    );
    await _pump(tester, controller);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -420));
    await tester.pumpAndSettle();

    expect(find.text('Payout History'), findsOneWidget);
    await _capture(tester, 'earnings-page-payouts-$_capturePhase.png');
  });

  testWidgets('empty history below the minimum payout', (tester) async {
    final controller = await _buildController(
      available: 30000,
      pending: 0,
      paidOut: 0,
      earnings: const [],
      payouts: const [],
    );
    await _pump(tester, controller);

    expect(find.text('No earnings yet'), findsOneWidget);
    expect(find.text('No payouts requested yet'), findsOneWidget);
    expect(find.byTooltip('Request Payout'), findsNothing);
    await _capture(tester, 'earnings-page-below-minimum-$_capturePhase.png');
  });

  testWidgets('payout request dialog', (tester) async {
    final controller = await _buildController(
      available: 750000,
      pending: 150000,
      paidOut: 300000,
      earnings: _earningsHistory(),
      payouts: _payouts(),
    );
    await _pump(tester, controller);

    await tester.tap(find.byTooltip('Request Payout'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Request Payout'), findsOneWidget);
    await _capture(tester, 'earnings-page-payout-dialog-$_capturePhase.png');
  });
}
