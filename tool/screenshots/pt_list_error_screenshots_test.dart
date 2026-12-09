// Renders the real PT list in the two states this change compares: the old
// silent "no trainers" screen and the new error screen with a retry action.
// Run manually from the repository root:
//
//   flutter test tool/screenshots/pt_list_error_screenshots_test.dart
//
// The "before" image feeds the controller a successful empty page, which is
// exactly what the old repository returned for every network / RLS failure.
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
import 'package:ontrain/controller/ptController.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/feature/PTDisplay/ptlistpage.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/favoriteRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';
import 'package:ontrain/repo/ptRepository.dart';
import 'package:provider/provider.dart';

import '../../test/test_utils/mock_supabase.mocks.dart';

const _screenshotWidth = 430.0;
const _screenshotHeight = 932.0;

final GlobalKey _captureKey = GlobalKey();

class _StubPTRepository extends Ptrepository {
  _StubPTRepository(this.result) : super(supabaseClient: MockSupabaseClient());

  final Result<List<PT>> result;

  @override
  Future<Result<List<PT>>> getPTsWithLimit(int limit) async => result;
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

PTController _buildController(Result<List<PT>> result) {
  final client = MockSupabaseClient();
  final authController = AuthController(supabaseClient: client);
  final paymentController = Paymentcontroller(
    repository: PaymentRepository(supabaseClient: client),
    authController: authController,
  );
  final bookingController = Bookingcontroller(
    repository: BookingRepository(supabaseClient: client),
    authController: authController,
    calendarController: Calendarcontroller(),
    paymentController: paymentController,
  );

  return PTController(
    repo: _StubPTRepository(result),
    favoriteRepository: FavoriteRepository(supabaseClient: client),
    authController: authController,
    bookingController: bookingController,
  );
}

Future<void> _pumpList(WidgetTester tester, PTController controller) async {
  await tester.binding.setSurfaceSize(
    const Size(_screenshotWidth, _screenshotHeight),
  );

  await tester.pumpWidget(
    RepaintBoundary(
      key: _captureKey,
      child: ChangeNotifierProvider<PTController>.value(
        value: controller,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Roboto'),
          home: const PTListpage(),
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

  testWidgets('before: a failed request looks like an empty directory', (
    tester,
  ) async {
    // Old Ptrepository swallowed every exception and returned [].
    final controller = _buildController(Result.success(const <PT>[]));
    await _pumpList(tester, controller);

    expect(find.text('No trainers available yet'), findsOneWidget);
    expect(find.text("Couldn't load trainers"), findsNothing);
    await _capture(tester, 'pt-list-error-before.png');
  });

  testWidgets('after: the failure is explained and can be retried', (
    tester,
  ) async {
    final controller = _buildController(
      Result.failure(
        RepoError(
          message:
              'Error loading trainers: SocketException: Failed host lookup',
          code: 500,
        ),
      ),
    );
    await _pumpList(tester, controller);

    expect(find.text("Couldn't load trainers"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await _capture(tester, 'pt-list-error-after.png');
  });
}
