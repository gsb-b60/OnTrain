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
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/favoriteRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';
import 'package:ontrain/repo/ptRepository.dart';

import '../test_utils/mock_supabase.mocks.dart';

PT _pt(String id, String name) {
  final createdAt = DateTime(2026, 1, 1);
  return PT(
    id: id,
    headline: 'Coach',
    bio: '',
    yearsExperience: 3,
    serviceRadiusKm: 20,
    status: PTStatus.active,
    totalSessionsCompleted: 0,
    autoAcceptBookings: false,
    bookingLeadTimeHours: 2,
    cancellationPolicyHours: 24,
    slug: id,
    createdAt: createdAt,
    updatedAt: createdAt,
    email: '$id@test.com',
    fullName: name,
    isVerified: true,
  );
}

final _user = UserData(
  id: 'client-1',
  email: 'client@test.com',
  fullName: 'Test Client',
  role: UserRole.client,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

class _StubPTRepository extends Ptrepository {
  _StubPTRepository(this.trainers)
    : super(supabaseClient: MockSupabaseClient());

  final List<PT> trainers;

  @override
  Future<Result<List<PT>>> getPTsWithLimit(int limit) async {
    return Result.success(List.of(trainers));
  }
}

class _FakeAuthRepository extends Authrepo {
  _FakeAuthRepository(this.user) : super(supabaseClient: MockSupabaseClient());

  final UserData user;

  @override
  Future<Result<UserData>> getCurrentUser() async => Result.success(user);

  @override
  Future<Result<String>> signOut() async => Result.success('signed out');
}

class _FakeFavoriteRepository extends FavoriteRepository {
  _FakeFavoriteRepository({
    Set<String>? ids,
    List<PT>? favoritePTs,
    this.failWrites,
  }) : ids = ids ?? <String>{},
       favoritePTs = favoritePTs ?? <PT>[],
       super(supabaseClient: MockSupabaseClient());

  Set<String> ids;
  List<PT> favoritePTs;
  bool? failLoad;
  bool? failFavoritePTsLoad;
  bool? failWrites;

  final List<({String clientId, String ptId})> added = [];
  final List<({String clientId, String ptId})> removed = [];
  int fetchCalls = 0;
  int fetchPTCalls = 0;

  @override
  Future<Result<Set<String>>> fetchFavoritePtIds(String clientId) async {
    fetchCalls++;
    if (failLoad == true) {
      return Result.failure(RepoError(message: 'load failed', code: 500));
    }
    return Result.success(Set.of(ids));
  }

  @override
  Future<Result<List<PT>>> fetchFavoritePTs(String clientId) async {
    fetchPTCalls++;
    if (failFavoritePTsLoad == true) {
      return Result.failure(
        RepoError(message: 'load favorites failed', code: 500),
      );
    }
    return Result.success(List.of(favoritePTs));
  }

  @override
  Future<Result<void>> addFavorite({
    required String clientId,
    required String ptId,
  }) async {
    if (failWrites == true) {
      return Result.failure(RepoError(message: 'write failed', code: 500));
    }
    added.add((clientId: clientId, ptId: ptId));
    ids.add(ptId);
    return Result.success(null);
  }

  @override
  Future<Result<void>> removeFavorite({
    required String clientId,
    required String ptId,
  }) async {
    if (failWrites == true) {
      return Result.failure(RepoError(message: 'write failed', code: 500));
    }
    removed.add((clientId: clientId, ptId: ptId));
    ids.remove(ptId);
    return Result.success(null);
  }
}

Future<AuthController> _signedInAuthController() async {
  final auth = AuthController(repo: _FakeAuthRepository(_user));
  await auth.getCurrentUserData();
  return auth;
}

PTController _buildController({
  required Ptrepository ptRepository,
  required FavoriteRepository favoriteRepository,
  required AuthController authController,
}) {
  final client = MockSupabaseClient();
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
    repo: ptRepository,
    favoriteRepository: favoriteRepository,
    authController: authController,
    bookingController: bookingController,
  );
}

void main() {
  test('loadFavorites marks the trainers returned by the repository', () async {
    final favorites = _FakeFavoriteRepository(ids: {'mai'});
    final controller = _buildController(
      ptRepository: _StubPTRepository([_pt('mai', 'Mai'), _pt('hung', 'Hung')]),
      favoriteRepository: favorites,
      authController: await _signedInAuthController(),
    );

    await controller.getPTs();
    expect(controller.isFavorite('mai'), isFalse);

    await controller.loadFavorites();

    expect(favorites.fetchCalls, 1);
    expect(controller.isFavorite('mai'), isTrue);
    expect(controller.isFavorite('hung'), isFalse);
    expect(controller.pts.first.isFavorite, isTrue);
    expect(controller.pts.last.isFavorite, isFalse);
  });

  test('a failed load keeps the hearts already on screen', () async {
    final favorites = _FakeFavoriteRepository(ids: {'mai'});
    final controller = _buildController(
      ptRepository: _StubPTRepository([_pt('mai', 'Mai')]),
      favoriteRepository: favorites,
      authController: await _signedInAuthController(),
    );
    await controller.getPTs();
    await controller.loadFavorites();

    favorites.failLoad = true;
    await controller.loadFavorites();

    expect(controller.isFavorite('mai'), isTrue);
    expect(controller.favoriteError, contains('load failed'));
  });

  test('toggling an unfavorited trainer writes the favourite', () async {
    final favorites = _FakeFavoriteRepository();
    final controller = _buildController(
      ptRepository: _StubPTRepository([_pt('mai', 'Mai')]),
      favoriteRepository: favorites,
      authController: await _signedInAuthController(),
    );
    await controller.getPTs();

    await controller.toggleFavorite('mai');

    expect(controller.isFavorite('mai'), isTrue);
    expect(controller.pts.single.isFavorite, isTrue);
    expect(favorites.added, [(clientId: 'client-1', ptId: 'mai')]);
    expect(controller.favoriteError, isNull);
  });

  test('toggling a favorited trainer deletes the favourite', () async {
    final favorites = _FakeFavoriteRepository(ids: {'mai'});
    final controller = _buildController(
      ptRepository: _StubPTRepository([_pt('mai', 'Mai')]),
      favoriteRepository: favorites,
      authController: await _signedInAuthController(),
    );
    await controller.getPTs();
    await controller.loadFavorites();

    await controller.toggleFavorite('mai');

    expect(controller.isFavorite('mai'), isFalse);
    expect(controller.pts.single.isFavorite, isFalse);
    expect(favorites.removed, [(clientId: 'client-1', ptId: 'mai')]);
  });

  test('a failed write rolls the optimistic heart back', () async {
    final favorites = _FakeFavoriteRepository(failWrites: true);
    final controller = _buildController(
      ptRepository: _StubPTRepository([_pt('mai', 'Mai')]),
      favoriteRepository: favorites,
      authController: await _signedInAuthController(),
    );
    await controller.getPTs();

    await controller.toggleFavorite('mai');

    expect(controller.isFavorite('mai'), isFalse);
    expect(controller.pts.single.isFavorite, isFalse);
    expect(controller.favoriteError, contains('write failed'));
    expect(favorites.added, isEmpty);
  });

  test('an unauthenticated tap is rejected without writing', () async {
    final favorites = _FakeFavoriteRepository();
    final controller = _buildController(
      ptRepository: _StubPTRepository([_pt('mai', 'Mai')]),
      favoriteRepository: favorites,
      authController: AuthController(repo: _FakeAuthRepository(_user)),
    );
    await controller.getPTs();

    await controller.toggleFavorite('mai');

    expect(controller.isFavorite('mai'), isFalse);
    expect(controller.favoriteError, contains('Sign in'));
    expect(favorites.added, isEmpty);
  });

  test('signing out drops the cached favourites', () async {
    final favorites = _FakeFavoriteRepository(ids: {'mai'});
    final auth = await _signedInAuthController();
    final controller = _buildController(
      ptRepository: _StubPTRepository([_pt('mai', 'Mai')]),
      favoriteRepository: favorites,
      authController: auth,
    );
    await controller.getPTs();
    await controller.loadFavorites();
    expect(controller.isFavorite('mai'), isTrue);

    await auth.signOut();

    expect(controller.isFavorite('mai'), isFalse);
    expect(controller.pts.single.isFavorite, isFalse);
  });

  test('loadFavoritePTs exposes joined trainers and syncs hearts', () async {
    final hung = _pt('hung', 'Hung');
    final favorites = _FakeFavoriteRepository(favoritePTs: [hung]);
    final controller = _buildController(
      ptRepository: _StubPTRepository([hung, _pt('mai', 'Mai')]),
      favoriteRepository: favorites,
      authController: await _signedInAuthController(),
    );
    await controller.getPTs();
    expect(controller.isFavorite('hung'), isFalse);

    await controller.loadFavoritePTs();

    expect(favorites.fetchPTCalls, 1);
    expect(controller.favoritePTs.map((pt) => pt.id), ['hung']);
    expect(controller.favoritePTs.single.isFavorite, isTrue);
    expect(controller.isFavorite('hung'), isTrue);
    expect(controller.pts.first.isFavorite, isTrue);
    expect(controller.favoritesState, ViewState.success);
    expect(controller.favoritesError, isNull);
  });

  test(
    'a failed favorites load keeps the previous list and reports it',
    () async {
      final favorites = _FakeFavoriteRepository(
        favoritePTs: [_pt('mai', 'Mai')],
      );
      final controller = _buildController(
        ptRepository: _StubPTRepository([_pt('mai', 'Mai')]),
        favoriteRepository: favorites,
        authController: await _signedInAuthController(),
      );
      await controller.loadFavoritePTs();
      expect(controller.favoritePTs, hasLength(1));

      favorites.failFavoritePTsLoad = true;
      await controller.loadFavoritePTs();

      expect(controller.favoritePTs.map((pt) => pt.id), ['mai']);
      expect(controller.isFavorite('mai'), isTrue);
      expect(controller.favoritesState, ViewState.error);
      expect(controller.favoritesError, contains('load favorites failed'));
    },
  );

  test(
    'unfavoriting updates the favorites list and rolls back on failure',
    () async {
      final favorites = _FakeFavoriteRepository(
        favoritePTs: [_pt('mai', 'Mai')],
        ids: {'mai'},
      );
      final controller = _buildController(
        ptRepository: _StubPTRepository([_pt('mai', 'Mai')]),
        favoriteRepository: favorites,
        authController: await _signedInAuthController(),
      );
      await controller.loadFavoritePTs();

      favorites.failWrites = true;
      await controller.toggleFavorite('mai');

      expect(controller.isFavorite('mai'), isTrue);
      expect(controller.favoritePTs.single.isFavorite, isTrue);
      expect(controller.favoriteError, contains('write failed'));

      favorites.failWrites = false;
      await controller.toggleFavorite('mai');

      expect(controller.isFavorite('mai'), isFalse);
      expect(controller.favoritePTs.single.isFavorite, isFalse);
      expect(controller.favoriteError, isNull);
    },
  );

  test('signing out clears the loaded favorites list', () async {
    final favorites = _FakeFavoriteRepository(favoritePTs: [_pt('mai', 'Mai')]);
    final auth = await _signedInAuthController();
    final controller = _buildController(
      ptRepository: _StubPTRepository([_pt('mai', 'Mai')]),
      favoriteRepository: favorites,
      authController: auth,
    );
    await controller.loadFavoritePTs();
    expect(controller.favoritePTs, hasLength(1));

    await auth.signOut();

    expect(controller.favoritePTs, isEmpty);
    expect(controller.favoritePtIds, isEmpty);
    expect(controller.favoritesState, ViewState.idle);
  });

  test(
    'loading favorites while signed out succeeds with an empty list',
    () async {
      final favorites = _FakeFavoriteRepository(
        favoritePTs: [_pt('mai', 'Mai')],
      );
      final controller = _buildController(
        ptRepository: _StubPTRepository([_pt('mai', 'Mai')]),
        favoriteRepository: favorites,
        authController: AuthController(repo: _FakeAuthRepository(_user)),
      );

      await controller.loadFavoritePTs();

      expect(favorites.fetchPTCalls, 0);
      expect(controller.favoritePTs, isEmpty);
      expect(controller.favoritePtIds, isEmpty);
      expect(controller.favoritesState, ViewState.success);
    },
  );
}
