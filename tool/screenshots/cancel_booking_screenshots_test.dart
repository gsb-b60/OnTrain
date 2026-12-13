// Renders the real cancellation screen with a fake booking controller and
// writes PNGs to docs/screenshots/. Run manually from the repository root:
//
//   flutter test tool/screenshots/cancel_booking_screenshots_test.dart
//
// This file lives outside test/ on purpose: it loads the Flutter SDK's Roboto
// and MaterialIcons fonts, so it is a local documentation tool rather than part
// of the CI test suite.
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
import 'package:ontrain/data/enum/cancelReason.dart';
import 'package:ontrain/feature/book/cancelsess.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';
import 'package:provider/provider.dart';

import '../../test/test_utils/mock_supabase.mocks.dart';

const _screenshotWidth = 430.0;
const _screenshotHeight = 932.0;

final GlobalKey _captureKey = GlobalKey();

/// A controller whose cancellation already succeeded server-side.
///
/// The fee/refund tuple mirrors what `Bookingcontroller.cancelBooking` returns
/// after the `cancel_booking_with_fee` RPC commits.
class _FakeBookingcontroller extends Bookingcontroller {
  _FakeBookingcontroller({
    required super.repository,
    required super.authController,
    required super.calendarController,
    required super.paymentController,
  });

  @override
  Future<(bool, int, int)> cancelBooking({
    required String bookingId,
    required CancelReason uiReason,
    String? customReason,
  }) async {
    return (true, 250000, 250000);
  }
}

_FakeBookingcontroller _buildController() {
  final authController = AuthController(
    repo: Authrepo(supabaseClient: MockSupabaseClient()),
  );
  return _FakeBookingcontroller(
    repository: BookingRepository(supabaseClient: MockSupabaseClient()),
    authController: authController,
    calendarController: Calendarcontroller(),
    paymentController: Paymentcontroller(
      repository: PaymentRepository(supabaseClient: MockSupabaseClient()),
      authController: authController,
    ),
  );
}

class _LauncherPage extends StatelessWidget {
  const _LauncherPage();

  @override
  Widget build(BuildContext context) {
    void openCancellation() {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const CancelAppoint(bookingId: 'booking-1'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Your sessions')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Strength training',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text('with Nguyễn Văn Hưng'),
                const SizedBox(height: 4),
                const Text('Tue, 8 Dec · 18:00–19:30'),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: openCancellation,
                    child: const Text('Cancel appointment'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(
    const Size(_screenshotWidth, _screenshotHeight),
  );

  await tester.pumpWidget(
    RepaintBoundary(
      key: _captureKey,
      child: ChangeNotifierProvider<Bookingcontroller>.value(
        value: _buildController(),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            fontFamily: 'Roboto',
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF50C9C3),
            ),
          ),
          home: const _LauncherPage(),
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

  testWidgets('cancellation form and the fee/refund confirmation', (
    tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel appointment'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(CancelReason.rescheduling.displayName));
    await tester.pump();

    final cancelButton = find.widgetWithText(
      ElevatedButton,
      'Cancel Appointment',
    );
    await tester.ensureVisible(cancelButton);
    await tester.pumpAndSettle();
    await _capture(tester, 'cancel-booking-form.png');

    await tester.tap(cancelButton);
    await tester.pumpAndSettle();

    expect(find.textContaining('Booking cancelled.'), findsOneWidget);
    expect(
      find.textContaining('Fee: 2500.00 VND'),
      findsOneWidget,
      reason: 'the 50% late-cancellation fee comes back from the RPC',
    );
    expect(
      find.textContaining('Refund: 2500.00 VND'),
      findsOneWidget,
      reason: 'the remaining 50% is refunded',
    );
    await _capture(tester, 'cancel-booking-success.png');
  });
}
