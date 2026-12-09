// Renders the real PT list + filter page with seeded data and writes PNGs to
// docs/screenshots/. Run manually from the repository root:
//
//   flutter test tool/screenshots/pt_filter_screenshots_test.dart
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
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/pt_filter.dart';
import 'package:ontrain/feature/PTDisplay/ptlistpage.dart';
import 'package:ontrain/feature/book/filterpage.dart';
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

PT _trainer({
  required String id,
  required String name,
  required String phone,
  required String gender,
  required int yearsExperience,
  required double rating,
  required DateTime dateOfBirth,
}) {
  final createdAt = DateTime(2026, 1, 1);
  return PT(
    id: id,
    headline: '$name - personal trainer',
    bio: 'Personal training with $name',
    yearsExperience: yearsExperience,
    serviceRadiusKm: 20,
    status: PTStatus.active,
    totalSessionsCompleted: 0,
    autoAcceptBookings: true,
    bookingLeadTimeHours: 2,
    cancellationPolicyHours: 24,
    slug: id,
    createdAt: createdAt,
    updatedAt: createdAt,
    email: '$id@ontrain.test',
    fullName: name,
    phone: phone,
    isVerified: true,
    gender: gender,
    dateOfBirth: dateOfBirth,
    ratingAvg: rating,
    ratingCount: 20,
  );
}

final _trainers = [
  _trainer(
    id: 'hung',
    name: 'Nguyễn Văn Hưng',
    phone: '0901 234 567',
    gender: PTFilter.genderMale,
    yearsExperience: 10,
    rating: 4.95,
    dateOfBirth: DateTime(1988, 3, 12),
  ),
  _trainer(
    id: 'mai',
    name: 'Trần Thị Mai',
    phone: '0902 345 678',
    gender: PTFilter.genderFemale,
    yearsExperience: 4,
    rating: 4.8,
    dateOfBirth: DateTime(1996, 8, 20),
  ),
  _trainer(
    id: 'bao',
    name: 'Lê Quốc Bảo',
    phone: '0903 456 789',
    gender: PTFilter.genderMale,
    yearsExperience: 7,
    rating: 4.6,
    dateOfBirth: DateTime(1992, 11, 2),
  ),
  _trainer(
    id: 'ha',
    name: 'Phạm Thu Hà',
    phone: '0904 567 890',
    gender: PTFilter.genderFemale,
    yearsExperience: 2,
    rating: 4.9,
    dateOfBirth: DateTime(1999, 1, 15),
  ),
  _trainer(
    id: 'khang',
    name: 'Đỗ Minh Khang',
    phone: '0905 678 901',
    gender: PTFilter.genderMale,
    yearsExperience: 15,
    rating: 4.3,
    dateOfBirth: DateTime(1981, 6, 30),
  ),
  _trainer(
    id: 'anh',
    name: 'Vũ Ngọc Anh',
    phone: '0906 789 012',
    gender: PTFilter.genderFemale,
    yearsExperience: 6,
    rating: 4.7,
    dateOfBirth: DateTime(1994, 4, 8),
  ),
];

/// Matches the controls shown in `pt-filter-sheet.png`.
const _femaleJuniorsTopRated = PTFilter(
  genders: {PTFilter.genderFemale},
  experienceRanges: {PTExperienceRange.junior},
  topRatedOnly: true,
);

/// Matches nobody in [_trainers], for the empty-state screenshot.
const _femaleSeniorsTopRated = PTFilter(
  genders: {PTFilter.genderFemale},
  experienceRanges: {PTExperienceRange.senior},
  topRatedOnly: true,
);

class _FakePTRepository extends Ptrepository {
  _FakePTRepository(this.trainers)
    : super(supabaseClient: MockSupabaseClient());

  final List<PT> trainers;

  @override
  Future<Result<List<PT>>> getPTsWithLimit(int limit) async =>
      Result.success(List.of(trainers));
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

PTController _buildController() {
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
    repo: _FakePTRepository(_trainers),
    favoriteRepository: FavoriteRepository(supabaseClient: client),
    authController: authController,
    bookingController: bookingController,
  );
}

/// Pumps [home] at app size inside a repaint boundary the test can rasterise.
Future<void> _pumpApp(
  WidgetTester tester,
  Widget home, {
  PTController? controller,
}) async {
  await tester.binding.setSurfaceSize(
    const Size(_screenshotWidth, _screenshotHeight),
  );

  Widget app = MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'Roboto'),
    home: home,
  );
  if (controller != null) {
    app = ChangeNotifierProvider<PTController>.value(
      value: controller,
      child: app,
    );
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

  testWidgets('PT list before filtering', (tester) async {
    final controller = _buildController();
    await _pumpApp(tester, const PTListpage(), controller: controller);

    expect(find.text('Nguyễn Văn Hưng'), findsOneWidget);
    expect(find.text('Trần Thị Mai'), findsOneWidget);
    expect(find.text('Female · 1-5 years · Top rated'), findsNothing);
    await _capture(tester, 'pt-filter-list-before.png');
  });

  testWidgets('filter page with selections', (tester) async {
    await _pumpApp(
      tester,
      const Filterpage(initialFilter: _femaleJuniorsTopRated),
    );

    final femaleChip = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, 'Female'),
    );
    final juniorChip = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, '1-5 years'),
    );
    expect(femaleChip.selected, isTrue);
    expect(juniorChip.selected, isTrue);
    await _capture(tester, 'pt-filter-sheet.png');
  });

  testWidgets('PT list after filtering', (tester) async {
    final controller = _buildController();
    await _pumpApp(tester, const PTListpage(), controller: controller);
    controller.applyFilter(_femaleJuniorsTopRated);
    await tester.pump();

    expect(find.text('Trần Thị Mai'), findsOneWidget);
    expect(find.text('Phạm Thu Hà'), findsOneWidget);
    expect(find.text('Nguyễn Văn Hưng'), findsNothing);
    expect(find.text('Female · 1-5 years · Top rated'), findsOneWidget);
    await _capture(tester, 'pt-filter-list-after.png');
  });

  testWidgets('PT list empty state', (tester) async {
    final controller = _buildController();
    await _pumpApp(tester, const PTListpage(), controller: controller);
    controller.applyFilter(_femaleSeniorsTopRated);
    await tester.pump();

    expect(find.text('No trainers match these filters'), findsOneWidget);
    expect(find.text('Clear filters'), findsOneWidget);
    await _capture(tester, 'pt-filter-empty-state.png');
  });
}
