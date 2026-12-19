// Captures the Favorite entry points on Home and Profile plus the states of
// the Favorites page. Run manually from the repository root:
//
//   flutter test tool/screenshots/favorites_page_screenshots_test.dart
//
// The "before" images are recorded against the parent commit with:
//
//   flutter test tool/screenshots/favorites_page_screenshots_test.dart \
//     --dart-define=CAPTURE_PHASE=before
//
// Before the fix, tapping Favorite on Home or Profile left the user on the
// same screen. This file lives outside test/ on purpose: it needs the Flutter
// SDK's Roboto and MaterialIcons fonts to produce readable screenshots, so it
// is a local documentation tool rather than part of the CI test suite.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:ontrain/L10n/app_localizations.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/calendarController.dart';
import 'package:ontrain/controller/notificationController.dart';
import 'package:ontrain/controller/paymentController.dart';
import 'package:ontrain/controller/ptController.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/object/notification.dart' as ontrain_notification;
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/book/home/homeTab.dart';
import 'package:ontrain/feature/profile/profilepage.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/favoriteRepository.dart';
import 'package:ontrain/repo/notificationRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';
import 'package:ontrain/repo/ptRepository.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../test/test_utils/fake_supabase.dart';
import '../../test/test_utils/mock_supabase.mocks.dart';

const _screenshotWidth = 430.0;
const _screenshotHeight = 932.0;
const _capturePhase = String.fromEnvironment(
  'CAPTURE_PHASE',
  defaultValue: 'after',
);

final GlobalKey _captureKey = GlobalKey();

final _user = UserData(
  id: 'client-1',
  email: 'client@ontrain.test',
  fullName: 'Test Client',
  role: UserRole.client,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo(this.user) : super(supabaseClient: MockSupabaseClient());

  final UserData user;

  @override
  Future<Result<UserData>> getCurrentUser() async => Result.success(user);
}

class _FakePTRepository extends Ptrepository {
  _FakePTRepository() : super(supabaseClient: MockSupabaseClient());

  @override
  Future<Result<List<PT>>> getPTsWithLimit(int limit) async =>
      Result.success(const []);
}

class _FakeBookingRepository extends BookingRepository {
  _FakeBookingRepository() : super(supabaseClient: MockSupabaseClient());

  @override
  Future<Result<List<Booking>>> fetchBookingsByClientId(String clientId) async {
    return Result.success(const []);
  }
}

class _FakeNotificationRepository extends NotificationRepository {
  _FakeNotificationRepository() : super(supabaseClient: MockSupabaseClient());

  @override
  Stream<ontrain_notification.Notification> watchNotifications({
    required String userId,
  }) => const Stream.empty();

  @override
  Future<Result<List<ontrain_notification.Notification>>> fetchNotifications({
    required String userId,
    int limit = 20,
    int offset = 0,
  }) async => Result.success(const []);

  @override
  Future<Result<int>> fetchUnreadCount(String userId) async {
    return Result.success(0);
  }
}

Map<String, dynamic> _favoriteRow({
  required String ptId,
  required String fullName,
  required String headline,
  required String phone,
  required double rating,
  required int reviews,
}) {
  return {
    'client_id': 'client-1',
    'pt_id': ptId,
    'created_at': '2026-01-02T00:00:00Z',
    'pt_profiles': {
      'id': ptId,
      'headline': headline,
      'bio': 'Personal training with $fullName',
      'status': 'active',
      'years_experience': 6,
      'avg_rating': rating,
      'total_reviews': reviews,
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
      'profiles': {
        'id': ptId,
        'email': '$ptId@ontrain.test',
        'full_name': fullName,
        'phone': phone,
        'is_verified': true,
      },
    },
  };
}

final _favoriteRows = [
  _favoriteRow(
    ptId: 'hung',
    fullName: 'Nguy\u1ec5n V\u0103n H\u00f9ng',
    headline: 'Strength & hypertrophy coach',
    phone: '0901 234 567',
    rating: 4.95,
    reviews: 28,
  ),
  _favoriteRow(
    ptId: 'mai',
    fullName: 'Tr\u1ea7n Th\u1ecb Mai',
    headline: 'Mobility and recovery',
    phone: '0902 345 678',
    rating: 4.8,
    reviews: 12,
  ),
  _favoriteRow(
    ptId: 'bao',
    fullName: 'L\u00ea Qu\u1ed1c B\u1ea3o',
    headline: 'Boxing fundamentals',
    phone: '0903 456 789',
    rating: 4.6,
    reviews: 7,
  ),
];

MockSupabaseClient _favoriteClient(
  List<Map<String, dynamic>> rows, {
  Object? error,
}) {
  final client = MockSupabaseClient();
  final filter = error == null
      ? FakePostgrestFilterBuilder<PostgrestList>(rows)
      : FakePostgrestFilterBuilder<PostgrestList>.error(error);
  final query = FakeSupabaseQueryBuilder(filter);
  when(client.from('favorites')).thenAnswer((_) => query);
  return client;
}

class _Controllers {
  _Controllers({
    required this.auth,
    required this.notifications,
    required this.bookings,
    required this.ptController,
  });

  final AuthController auth;
  final NotificationController notifications;
  final Bookingcontroller bookings;
  final PTController ptController;
}

Future<_Controllers> _buildControllers({
  required List<Map<String, dynamic>> favoriteRows,
  Object? favoritesError,
}) async {
  final auth = AuthController(repo: _FakeAuthrepo(_user));
  await auth.getCurrentUserData();

  final notifications = NotificationController(
    repository: _FakeNotificationRepository(),
    authController: auth,
  );

  final client = _favoriteClient(favoriteRows, error: favoritesError);
  final bookings = Bookingcontroller(
    repository: _FakeBookingRepository(),
    authController: auth,
    calendarController: Calendarcontroller(),
    paymentController: Paymentcontroller(
      repository: PaymentRepository(supabaseClient: client),
      authController: auth,
    ),
  );

  final ptController = PTController(
    repo: _FakePTRepository(),
    favoriteRepository: FavoriteRepository(supabaseClient: client),
    authController: auth,
    bookingController: bookings,
  );

  return _Controllers(
    auth: auth,
    notifications: notifications,
    bookings: bookings,
    ptController: ptController,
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
          ChangeNotifierProvider<NotificationController>.value(
            value: controllers.notifications,
          ),
          ChangeNotifierProvider<Bookingcontroller>.value(
            value: controllers.bookings,
          ),
          ChangeNotifierProvider<PTController>.value(
            value: controllers.ptController,
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(fontFamily: 'Roboto'),
          home: Scaffold(body: screen),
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

  testWidgets('Home Favorite opens the favorites list', (tester) async {
    final controllers = await _buildControllers(favoriteRows: _favoriteRows);
    await _pump(tester, controllers, const HomeTab());

    await tester.tap(find.text('Favorite'));
    await tester.pumpAndSettle();

    if (_capturePhase == 'before') {
      expect(find.text('Favorite Trainers'), findsNothing);
      // Tapping Favorite was a no-op, so the user stays on Home.
      await _capture(tester, 'favorites-home-before.png');
      return;
    }

    expect(find.text('Favorite Trainers'), findsOneWidget);
    expect(find.text('Nguy\u1ec5n V\u0103n H\u00f9ng'), findsOneWidget);
    expect(find.text('Tr\u1ea7n Th\u1ecb Mai'), findsOneWidget);
    expect(find.text('L\u00ea Qu\u1ed1c B\u1ea3o'), findsOneWidget);
    await _capture(tester, 'favorites-page-list-after.png');
  });

  testWidgets('Profile Favorite opens the empty favorites state', (
    tester,
  ) async {
    final controllers = await _buildControllers(favoriteRows: const []);
    await _pump(tester, controllers, const ProfilePage(isMainScreen: true));

    await tester.tap(find.text('Favorite'));
    await tester.pumpAndSettle();

    if (_capturePhase == 'before') {
      expect(find.text('Favorite Trainers'), findsNothing);
      // Tapping Favorite was a no-op, so the user stays on Profile.
      await _capture(tester, 'favorites-profile-before.png');
      return;
    }

    expect(find.text('Favorite Trainers'), findsOneWidget);
    expect(find.text('No favorite trainers yet'), findsOneWidget);
    expect(find.text('Browse trainers'), findsOneWidget);
    await _capture(tester, 'favorites-page-empty-after.png');
  });

  testWidgets('a failed favorites load shows the retry state', (tester) async {
    final controllers = await _buildControllers(
      favoriteRows: const [],
      favoritesError: Exception('offline'),
    );
    await _pump(tester, controllers, const ProfilePage(isMainScreen: true));

    await tester.tap(find.text('Favorite'));
    await tester.pumpAndSettle();

    if (_capturePhase == 'before') {
      return;
    }

    expect(find.text("Couldn't load favorites"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await _capture(tester, 'favorites-page-error-after.png');
  });
}
