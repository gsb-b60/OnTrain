import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/calendarController.dart';
import 'package:ontrain/controller/paymentController.dart';
import 'package:ontrain/controller/ptController.dart';
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/pt_filter.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/favoriteRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';
import 'package:ontrain/repo/ptRepository.dart';

import '../test_utils/mock_supabase.mocks.dart';

PT _pt({
  required String id,
  required String name,
  String? gender,
  int yearsExperience = 0,
  String bio = '',
  String headline = '',
  double? ratingAvg,
}) {
  final createdAt = DateTime(2026, 1, 1);
  return PT(
    id: id,
    headline: headline,
    bio: bio,
    yearsExperience: yearsExperience,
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
    gender: gender,
    ratingAvg: ratingAvg,
  );
}

class _FakePTRepository extends Ptrepository {
  _FakePTRepository(this.trainers)
    : super(supabaseClient: MockSupabaseClient());

  final List<PT> trainers;
  int fetchCalls = 0;

  @override
  Future<Result<List<PT>>> getPTsWithLimit(int limit) async {
    fetchCalls++;
    return Result.success(List.of(trainers));
  }

  @override
  Future<Result<List<PT>>> searchPTsByName(String query) async {
    final needle = query.toLowerCase();
    return Result.success(
      trainers
          .where(
            (pt) =>
                pt.fullName.toLowerCase().contains(needle) ||
                pt.headline.toLowerCase().contains(needle),
          )
          .toList(),
    );
  }
}

void main() {
  late List<PT> trainers;
  late _FakePTRepository repo;
  late PTController controller;

  setUp(() {
    trainers = [
      _pt(
        id: 'anna',
        name: 'Anna',
        gender: PTFilter.genderFemale,
        yearsExperience: 3,
        bio: 'Yoga and mobility',
        headline: 'Yoga coach',
        ratingAvg: 4.9,
      ),
      _pt(
        id: 'ben',
        name: 'Ben',
        gender: PTFilter.genderMale,
        yearsExperience: 12,
        bio: 'Strength training',
        headline: 'Strength coach',
        ratingAvg: 4.2,
      ),
      _pt(
        id: 'chi',
        name: 'Chi',
        gender: PTFilter.genderFemale,
        yearsExperience: 7,
        bio: 'Yoga for runners',
        headline: 'Yoga coach',
        ratingAvg: 4.6,
      ),
      _pt(
        id: 'dung',
        name: 'Dung',
        gender: PTFilter.genderMale,
        yearsExperience: 2,
        bio: 'Boxing basics',
        headline: 'Boxing coach',
      ),
    ];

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

    repo = _FakePTRepository(trainers);
    controller = PTController(
      repo: repo,
      favoriteRepository: FavoriteRepository(supabaseClient: client),
      authController: authController,
      bookingController: bookingController,
    );
  });

  test('getPTs loads every trainer and applies no filter by default', () async {
    await controller.getPTs();

    expect(repo.fetchCalls, 1);
    expect(controller.pts.map((pt) => pt.fullName), [
      'Anna',
      'Ben',
      'Chi',
      'Dung',
    ]);
    expect(controller.hasActiveFilters, isFalse);
  });

  test('applyFilter narrows the in-memory list', () async {
    await controller.getPTs();

    controller.applyFilter(const PTFilter(genders: {PTFilter.genderFemale}));

    expect(controller.pts.map((pt) => pt.fullName), ['Anna', 'Chi']);
    expect(controller.hasActiveFilters, isTrue);
    expect(controller.filter.summary, 'Female');
  });

  test('search, specialty and filters combine', () async {
    await controller.getPTs();

    controller.filterBySpecialty('yoga');
    controller.filterByName('ann');
    controller.applyFilter(
      const PTFilter(experienceRanges: {PTExperienceRange.junior}),
    );

    expect(controller.pts.map((pt) => pt.fullName), ['Anna']);

    // applyFilter replaces the whole filter object; it does not merge.
    controller.applyFilter(const PTFilter(topRatedOnly: true));
    expect(controller.pts.map((pt) => pt.fullName), ['Anna']);

    controller.applyFilter(
      const PTFilter(experienceRanges: {PTExperienceRange.senior}),
    );
    expect(controller.pts, isEmpty);
  });

  test('clearAdvancedFilter keeps the search and specialty', () async {
    await controller.getPTs();

    controller.filterBySpecialty('yoga');
    controller.applyFilter(const PTFilter(genders: {PTFilter.genderFemale}));
    expect(controller.pts, hasLength(2));

    controller.clearAdvancedFilter();

    expect(controller.filter.isActive, isFalse);
    expect(controller.currentSpecialty, 'yoga');
    expect(controller.pts.map((pt) => pt.fullName), ['Anna', 'Chi']);
    expect(controller.hasActiveFilters, isTrue);
  });

  test('clearFilter resets search, specialty and discovery filters', () async {
    await controller.getPTs();

    controller.filterBySpecialty('yoga');
    controller.filterByName('ann');
    controller.applyFilter(const PTFilter(genders: {PTFilter.genderFemale}));
    expect(controller.pts, hasLength(1));

    controller.clearFilter();

    expect(controller.filter, const PTFilter());
    expect(controller.currentSpecialty, isNull);
    expect(controller.pts, hasLength(4));
    expect(controller.hasActiveFilters, isFalse);
  });

  test('refreshPTs keeps the active filter applied', () async {
    await controller.getPTs();
    controller.applyFilter(
      const PTFilter(experienceRanges: {PTExperienceRange.senior}),
    );

    await controller.refreshPTs();

    expect(repo.fetchCalls, 2);
    expect(controller.pts.map((pt) => pt.fullName), ['Ben']);
  });
}
