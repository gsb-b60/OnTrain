import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/calendarController.dart';
import 'package:ontrain/controller/paymentController.dart';
import 'package:ontrain/controller/ptController.dart';
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/model/stateEnum.dart';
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

class _StubPTRepository extends Ptrepository {
  _StubPTRepository({Result<List<PT>>? result, Result<List<PT>>? searchResult})
    : result = result ?? Result.success(const <PT>[]),
      searchResult = searchResult ?? Result.success(const <PT>[]),
      super(supabaseClient: MockSupabaseClient());

  Result<List<PT>> result;
  Result<List<PT>> searchResult;
  int fetchCalls = 0;
  int searchCalls = 0;

  @override
  Future<Result<List<PT>>> getPTsWithLimit(int limit) async {
    fetchCalls++;
    return result;
  }

  @override
  Future<Result<List<PT>>> searchPTsByName(String query) async {
    searchCalls++;
    return searchResult;
  }
}

PTController _buildController(Ptrepository repository) {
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
    repo: repository,
    favoriteRepository: FavoriteRepository(supabaseClient: client),
    authController: authController,
    bookingController: bookingController,
  );
}

void main() {
  test(
    'a failed load surfaces the error instead of an empty directory',
    () async {
      final repository = _StubPTRepository(
        result: Result.failure(
          RepoError(message: 'Error loading trainers: network down', code: 500),
        ),
      );
      final controller = _buildController(repository);

      await controller.getPTs();

      expect(controller.state, ViewState.error);
      expect(controller.isLoading, isFalse);
      expect(controller.pts, isEmpty);
      expect(controller.error, contains('network down'));
      expect(repository.fetchCalls, 1);
    },
  );

  test('a successful load clears the previous error', () async {
    final repository = _StubPTRepository(
      result: Result.failure(
        RepoError(message: 'Error loading trainers: network down', code: 500),
      ),
    );
    final controller = _buildController(repository);

    await controller.getPTs();
    expect(controller.state, ViewState.error);

    repository.result = Result.success([_pt('mai', 'Mai')]);
    await controller.refreshPTs();

    expect(controller.state, ViewState.success);
    expect(controller.error, isNull);
    expect(controller.pts.map((pt) => pt.fullName), ['Mai']);
    expect(repository.fetchCalls, 2);
  });

  test('retry does not refetch an already-loaded directory', () async {
    final repository = _StubPTRepository(
      result: Result.success([_pt('mai', 'Mai')]),
    );
    final controller = _buildController(repository);

    await controller.getPTs();
    await controller.getPTs();

    expect(repository.fetchCalls, 1);
    expect(controller.state, ViewState.success);
  });

  test('search failures are reported and return null', () async {
    final repository = _StubPTRepository(
      searchResult: Result.failure(
        RepoError(message: 'Error searching trainers: timeout', code: 500),
      ),
    );
    final controller = _buildController(repository);

    final found = await controller.searchPTByName('mai');

    expect(found, isNull);
    expect(controller.state, ViewState.error);
    expect(controller.error, contains('timeout'));
    expect(repository.searchCalls, 1);
  });

  test('an empty search result is a success, not an error', () async {
    final repository = _StubPTRepository(
      searchResult: Result.success(const <PT>[]),
    );
    final controller = _buildController(repository);

    final found = await controller.searchPTByName('nobody');

    expect(found, isNull);
    expect(controller.state, ViewState.success);
    expect(controller.error, isNull);
  });
}
