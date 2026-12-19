import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/calendarController.dart';
import 'package:ontrain/controller/notificationController.dart';
import 'package:ontrain/controller/paymentController.dart';
import 'package:ontrain/controller/ptController.dart';
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/object/notification.dart' as ontrain_notification;
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/PTDisplay/favorites_page.dart';
import 'package:ontrain/feature/PTDisplay/ptlistpage.dart';
import 'package:ontrain/feature/book/home/homeTab.dart';
import 'package:ontrain/feature/book/ptcvpage.dart';
import 'package:ontrain/feature/profile/profilepage.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/favoriteRepository.dart';
import 'package:ontrain/repo/notificationRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';
import 'package:ontrain/repo/ptRepository.dart';
import 'package:provider/provider.dart';

import '../test_utils/mock_supabase.mocks.dart';

final _user = UserData(
  id: 'client-1',
  email: 'client@ontrain.test',
  fullName: 'Test Client',
  role: UserRole.client,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

PT _pt({
  required String id,
  required String name,
  String headline = 'Personal trainer',
  String? phone = '0901 234 567',
  double ratingAvg = 4.8,
  int ratingCount = 12,
}) {
  final createdAt = DateTime(2026, 1, 1);
  return PT(
    id: id,
    headline: headline,
    bio: 'Training with $name',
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
    ratingAvg: ratingAvg,
    ratingCount: ratingCount,
  );
}

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo(this.user) : super(supabaseClient: MockSupabaseClient());

  final UserData user;

  @override
  Future<Result<UserData>> getCurrentUser() async => Result.success(user);
}

class _FakePTRepository extends Ptrepository {
  _FakePTRepository({this.trainers = const []})
    : super(supabaseClient: MockSupabaseClient());

  final List<PT> trainers;

  @override
  Future<Result<List<PT>>> getPTsWithLimit(int limit) async =>
      Result.success(List.of(trainers));
}

class _FakeFavoriteRepository extends FavoriteRepository {
  _FakeFavoriteRepository({
    List<PT>? favoritePTs,
    this.failFetch = false,
    this.failRemove = false,
  }) : favoritePTs = favoritePTs ?? <PT>[],
       super(supabaseClient: MockSupabaseClient());

  List<PT> favoritePTs;
  bool failFetch;
  bool failRemove;
  Completer<void>? gate;
  int fetchCalls = 0;
  final List<({String clientId, String ptId})> removed = [];

  @override
  Future<Result<List<PT>>> fetchFavoritePTs(String clientId) async {
    fetchCalls++;
    if (gate != null) await gate!.future;
    if (failFetch) {
      return Result.failure(
        RepoError(message: 'Error loading favorites: offline', code: 500),
      );
    }
    return Result.success(List.of(favoritePTs));
  }

  @override
  Future<Result<Set<String>>> fetchFavoritePtIds(String clientId) async {
    return Result.success({for (final pt in favoritePTs) pt.id});
  }

  @override
  Future<Result<void>> removeFavorite({
    required String clientId,
    required String ptId,
  }) async {
    if (failRemove) {
      return Result.failure(
        RepoError(message: 'Error removing favorite: offline', code: 500),
      );
    }
    removed.add((clientId: clientId, ptId: ptId));
    favoritePTs = favoritePTs.where((pt) => pt.id != ptId).toList();
    return Result.success(null);
  }

  @override
  Future<Result<void>> addFavorite({
    required String clientId,
    required String ptId,
  }) async {
    return Result.success(null);
  }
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

Future<PTController> _buildController({
  required _FakeFavoriteRepository favorites,
  _FakePTRepository? ptRepository,
}) async {
  final client = MockSupabaseClient();
  final auth = AuthController(repo: _FakeAuthrepo(_user));
  await auth.getCurrentUserData();
  final payment = Paymentcontroller(
    repository: PaymentRepository(supabaseClient: client),
    authController: auth,
  );
  final bookings = Bookingcontroller(
    repository: _FakeBookingRepository(),
    authController: auth,
    calendarController: Calendarcontroller(),
    paymentController: payment,
  );
  final controller = PTController(
    repo: ptRepository ?? _FakePTRepository(),
    favoriteRepository: favorites,
    authController: auth,
    bookingController: bookings,
  );
  await controller.loadFavorites();
  return controller;
}

Future<void> _pumpPage(
  WidgetTester tester,
  PTController controller,
  Widget page, {
  bool settle = true,
}) async {
  await tester.binding.setSurfaceSize(const Size(430, 932));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ChangeNotifierProvider<PTController>.value(
      value: controller,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: page,
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump();
  }
}

void main() {
  testWidgets('shows a spinner, then favorited trainers and opens a profile', (
    tester,
  ) async {
    final favorites = _FakeFavoriteRepository(
      favoritePTs: [
        _pt(id: 'mai', name: 'Mai', headline: 'Strength coach'),
        _pt(
          id: 'hung',
          name: 'Hung',
          headline: 'Mobility coach',
          phone: '0902 345 678',
        ),
      ],
    );
    favorites.gate = Completer<void>();
    final controller = await _buildController(favorites: favorites);

    await _pumpPage(tester, controller, const FavoritesPage(), settle: false);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Mai'), findsNothing);

    favorites.gate!.complete();
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Favorite Trainers'), findsOneWidget);
    expect(find.text('Mai'), findsOneWidget);
    expect(find.text('Strength coach'), findsOneWidget);
    expect(find.text('0901 234 567'), findsOneWidget);
    expect(find.text('4.8 (12)'), findsNWidgets(2));
    expect(find.text('Hung'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsNWidgets(2));
    expect(find.byTooltip('Remove from favorites'), findsNWidgets(2));
    expect(favorites.fetchCalls, 1);

    await tester.tap(find.text('Mai'));
    await tester.pumpAndSettle();
    expect(find.byType(PTCVPage), findsOneWidget);

    await tester.tap(find.byTooltip('Back').first);
    await tester.pumpAndSettle();
    expect(find.byType(FavoritesPage), findsOneWidget);
    expect(favorites.fetchCalls, 2);
  });

  testWidgets('empty state explains favorites and opens the trainer list', (
    tester,
  ) async {
    final favorites = _FakeFavoriteRepository();
    final ptRepository = _FakePTRepository(
      trainers: [_pt(id: 'mai', name: 'Mai')],
    );
    final controller = await _buildController(
      favorites: favorites,
      ptRepository: ptRepository,
    );

    await _pumpPage(tester, controller, const FavoritesPage());

    expect(find.text('No favorite trainers yet'), findsOneWidget);
    expect(
      find.text('Tap the heart on a trainer to save them here.'),
      findsOneWidget,
    );
    expect(find.text('Browse trainers'), findsOneWidget);

    await tester.tap(find.text('Browse trainers'));
    await tester.pumpAndSettle();
    expect(find.byType(PTListpage), findsOneWidget);
    expect(find.text('Mai'), findsOneWidget);

    await tester.tap(find.byTooltip('Back').first);
    await tester.pumpAndSettle();
    expect(find.byType(FavoritesPage), findsOneWidget);
    expect(favorites.fetchCalls, 2);
  });

  testWidgets('error state retries and then shows the favorites', (
    tester,
  ) async {
    final favorites = _FakeFavoriteRepository(
      favoritePTs: [_pt(id: 'mai', name: 'Mai')],
      failFetch: true,
    );
    final controller = await _buildController(favorites: favorites);

    await _pumpPage(tester, controller, const FavoritesPage());

    expect(find.text("Couldn't load favorites"), findsOneWidget);
    expect(find.text('Error loading favorites: offline'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Mai'), findsNothing);

    favorites.failFetch = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load favorites"), findsNothing);
    expect(find.text('Mai'), findsOneWidget);
    expect(favorites.fetchCalls, 2);
  });

  testWidgets('removing a favorite hides the row and persists the removal', (
    tester,
  ) async {
    final favorites = _FakeFavoriteRepository(
      favoritePTs: [
        _pt(id: 'mai', name: 'Mai'),
        _pt(id: 'hung', name: 'Hung'),
      ],
    );
    final controller = await _buildController(favorites: favorites);

    await _pumpPage(tester, controller, const FavoritesPage());
    expect(find.text('Mai'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove from favorites').first);
    await tester.pumpAndSettle();

    expect(find.text('Mai'), findsNothing);
    expect(find.text('Hung'), findsOneWidget);
    expect(controller.isFavorite('mai'), isFalse);
    expect(favorites.removed, [(clientId: 'client-1', ptId: 'mai')]);
  });

  testWidgets('a failed removal restores the row and shows the error', (
    tester,
  ) async {
    final favorites = _FakeFavoriteRepository(
      favoritePTs: [_pt(id: 'mai', name: 'Mai')],
      failRemove: true,
    );
    final controller = await _buildController(favorites: favorites);

    await _pumpPage(tester, controller, const FavoritesPage());

    await tester.tap(find.byTooltip('Remove from favorites'));
    await tester.pumpAndSettle();

    expect(find.text('Mai'), findsOneWidget);
    expect(controller.isFavorite('mai'), isTrue);
    expect(find.text('Error removing favorite: offline'), findsOneWidget);
    expect(favorites.removed, isEmpty);
  });

  testWidgets('the Home Favorite category opens the favorites page', (
    tester,
  ) async {
    final favorites = _FakeFavoriteRepository(
      favoritePTs: [_pt(id: 'mai', name: 'Mai')],
    );
    final controller = await _buildController(favorites: favorites);
    final auth = controller.authController;
    final bookings = Bookingcontroller(
      repository: _FakeBookingRepository(),
      authController: auth,
      calendarController: Calendarcontroller(),
      paymentController: Paymentcontroller(
        repository: PaymentRepository(supabaseClient: MockSupabaseClient()),
        authController: auth,
      ),
    );
    final notifications = NotificationController(
      repository: _FakeNotificationRepository(),
      authController: auth,
    );

    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(value: auth),
          ChangeNotifierProvider<Bookingcontroller>.value(value: bookings),
          ChangeNotifierProvider<NotificationController>.value(
            value: notifications,
          ),
          ChangeNotifierProvider<PTController>.value(value: controller),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: HomeTab()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Favorite'));
    await tester.pumpAndSettle();

    expect(find.byType(FavoritesPage), findsOneWidget);
    expect(find.text('Mai'), findsOneWidget);
  });

  testWidgets('the Profile Favorite entry opens the favorites page', (
    tester,
  ) async {
    final favorites = _FakeFavoriteRepository(
      favoritePTs: [_pt(id: 'mai', name: 'Mai')],
    );
    final controller = await _buildController(favorites: favorites);
    final auth = controller.authController;

    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(value: auth),
          ChangeNotifierProvider<PTController>.value(value: controller),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ProfilePage(isMainScreen: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Favorite'));
    await tester.pumpAndSettle();

    expect(find.byType(FavoritesPage), findsOneWidget);
    expect(find.text('Mai'), findsOneWidget);
  });
}
