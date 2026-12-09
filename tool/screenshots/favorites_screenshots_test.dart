// Renders the real PT list in the three states this change compares:
//
//   * before: a saved favourite is lost after a restart (the old in-memory
//     only behaviour), so every heart is empty;
//   * after: the same favourite is loaded from the `favorites` table, so the
//     heart for Mai is filled;
//   * write failure: tapping a heart when the write fails rolls the optimistic
//     heart back and surfaces the error in a snackbar.
//
// Run manually from the repository root:
//
//   flutter test tool/screenshots/favorites_screenshots_test.dart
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
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/PTDisplay/ptlistpage.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/favoriteRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';
import 'package:ontrain/repo/ptRepository.dart';
import 'package:provider/provider.dart';

import '../../test/test_utils/mock_supabase.mocks.dart';

const _screenshotWidth = 430.0;
const _screenshotHeight = 932.0;

final GlobalKey _captureKey = GlobalKey();

final _user = UserData(
  id: 'client-1',
  email: 'client@ontrain.test',
  fullName: 'Test Client',
  role: UserRole.client,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

PT _trainer({
  required String id,
  required String name,
  required String phone,
  required double rating,
}) {
  final createdAt = DateTime(2026, 1, 1);
  return PT(
    id: id,
    headline: '$name - personal trainer',
    bio: 'Personal training with $name',
    yearsExperience: 6,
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
    ratingAvg: rating,
    ratingCount: 20,
  );
}

final _trainers = [
  _trainer(
    id: 'hung',
    name: 'Nguyễn Văn Hưng',
    phone: '0901 234 567',
    rating: 4.95,
  ),
  _trainer(id: 'mai', name: 'Trần Thị Mai', phone: '0902 345 678', rating: 4.8),
  _trainer(id: 'bao', name: 'Lê Quốc Bảo', phone: '0903 456 789', rating: 4.6),
  _trainer(id: 'ha', name: 'Phạm Thu Hà', phone: '0904 567 890', rating: 4.9),
];

class _FakePTRepository extends Ptrepository {
  _FakePTRepository(this.trainers)
    : super(supabaseClient: MockSupabaseClient());

  final List<PT> trainers;

  @override
  Future<Result<List<PT>>> getPTsWithLimit(int limit) async =>
      Result.success(List.of(trainers));
}

class _FakeAuthRepository extends Authrepo {
  _FakeAuthRepository(this.user) : super(supabaseClient: MockSupabaseClient());

  final UserData user;

  @override
  Future<Result<UserData>> getCurrentUser() async => Result.success(user);
}

/// Stands in for the `favorites` table: [ids] survives across controllers,
/// which is what makes the "after restart" screenshot meaningful.
class _SeededFavoriteRepository extends FavoriteRepository {
  _SeededFavoriteRepository({Set<String>? ids, this.failWrites = false})
    : ids = ids ?? <String>{},
      super(supabaseClient: MockSupabaseClient());

  final Set<String> ids;
  final bool failWrites;

  @override
  Future<Result<Set<String>>> fetchFavoritePtIds(String clientId) async =>
      Result.success(Set.of(ids));

  @override
  Future<Result<void>> addFavorite({
    required String clientId,
    required String ptId,
  }) async {
    if (failWrites) {
      return Result.failure(
        RepoError(
          message: 'Error saving favorite: network unavailable',
          code: 500,
        ),
      );
    }
    ids.add(ptId);
    return Result.success(null);
  }

  @override
  Future<Result<void>> removeFavorite({
    required String clientId,
    required String ptId,
  }) async {
    if (failWrites) {
      return Result.failure(
        RepoError(
          message: 'Error removing favorite: network unavailable',
          code: 500,
        ),
      );
    }
    ids.remove(ptId);
    return Result.success(null);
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

Future<PTController> _buildController({
  Set<String> favorites = const {},
  bool failWrites = false,
}) async {
  final client = MockSupabaseClient();
  final authController = AuthController(repo: _FakeAuthRepository(_user));
  await authController.getCurrentUserData();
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
    favoriteRepository: _SeededFavoriteRepository(
      ids: Set.of(favorites),
      failWrites: failWrites,
    ),
    authController: authController,
    bookingController: bookingController,
  );
}

/// Pumps [home] at app size inside a repaint boundary the test can rasterise.
Future<void> _pumpApp(
  WidgetTester tester,
  Widget home, {
  required PTController controller,
}) async {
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

  testWidgets('favourites are lost after a restart (before)', (tester) async {
    final controller = await _buildController(favorites: {'mai'});
    await _pumpApp(tester, const PTListpage(), controller: controller);

    // The old code never read the favorites table, so the saved heart is gone.
    expect(find.byIcon(Icons.favorite), findsNothing);
    expect(find.byIcon(Icons.favorite_border), findsNWidgets(_trainers.length));
    await _capture(tester, 'favorites-list-before.png');
  });

  testWidgets('favourites are restored after a restart (after)', (
    tester,
  ) async {
    final controller = await _buildController(favorites: {'mai'});
    await _pumpApp(tester, const PTListpage(), controller: controller);

    await controller.loadFavorites();
    await tester.pump();

    expect(controller.isFavorite('mai'), isTrue);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    await _capture(tester, 'favorites-list-after.png');
  });

  testWidgets('a failed write rolls the heart back and shows an error', (
    tester,
  ) async {
    final controller = await _buildController(failWrites: true);
    await _pumpApp(tester, const PTListpage(), controller: controller);

    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await tester.pumpAndSettle();

    expect(controller.isFavorite('hung'), isFalse);
    expect(find.byIcon(Icons.favorite), findsNothing);
    expect(find.textContaining('Error saving favorite'), findsOneWidget);
    await _capture(tester, 'favorites-write-failure.png');
  });
}
