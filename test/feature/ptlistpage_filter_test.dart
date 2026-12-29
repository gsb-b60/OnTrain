import 'package:flutter/material.dart';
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
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/favoriteRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';
import 'package:ontrain/repo/ptRepository.dart';
import 'package:provider/provider.dart';

import '../test_utils/mock_supabase.mocks.dart';

PT _pt({
  required String id,
  required String name,
  required String gender,
  required int yearsExperience,
  required double ratingAvg,
}) {
  final createdAt = DateTime(2026, 1, 1);
  return PT(
    id: id,
    headline: '$name headline',
    bio: '',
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

  @override
  Future<Result<List<PT>>> getPTsWithLimit(int limit) async =>
      Result.success(List.of(trainers));
}

void main() {
  late PTController controller;

  setUp(() {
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

    controller = PTController(
      repo: _FakePTRepository([
        _pt(
          id: 'mai',
          name: 'Mai',
          gender: PTFilter.genderFemale,
          yearsExperience: 4,
          ratingAvg: 4.8,
        ),
        _pt(
          id: 'ha',
          name: 'Ha',
          gender: PTFilter.genderFemale,
          yearsExperience: 2,
          ratingAvg: 4.9,
        ),
        _pt(
          id: 'hung',
          name: 'Hung',
          gender: PTFilter.genderMale,
          yearsExperience: 12,
          ratingAvg: 4.95,
        ),
      ]),
      favoriteRepository: FavoriteRepository(supabaseClient: client),
      authController: authController,
      bookingController: bookingController,
    );
  });

  Future<void> pumpList(WidgetTester tester, {Size? surfaceSize}) async {
    if (surfaceSize != null) {
      await tester.binding.setSurfaceSize(surfaceSize);
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }
    await tester.pumpWidget(
      ChangeNotifierProvider<PTController>.value(
        value: controller,
        child: const MaterialApp(home: PTListpage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('filter page narrows the list and clears again', (tester) async {
    await pumpList(tester);
    expect(find.text('Mai'), findsOneWidget);
    expect(find.text('Ha'), findsOneWidget);
    expect(find.text('Hung'), findsOneWidget);

    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Female'));
    await tester.pump();
    await tester.tap(find.text('1-5 years'));
    await tester.pump();
    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();

    expect(find.text('Mai'), findsOneWidget);
    expect(find.text('Ha'), findsOneWidget);
    expect(find.text('Hung'), findsNothing);
    expect(find.text('Female · 1-5 years · Top rated'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear filters'));
    await tester.pumpAndSettle();

    expect(find.text('Hung'), findsOneWidget);
    expect(find.text('Female · 1-5 years · Top rated'), findsNothing);
  });

  testWidgets('empty result offers a clear action', (tester) async {
    await pumpList(tester);

    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Female'));
    await tester.pump();
    await tester.tap(find.text('10+ years'));
    await tester.pump();
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();

    expect(find.text('No trainers match these filters'), findsOneWidget);
    expect(find.text('Clear filters'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();

    expect(find.text('Mai'), findsOneWidget);
    expect(find.text('Ha'), findsOneWidget);
    expect(find.text('Hung'), findsOneWidget);
  });

  testWidgets('glass trainer list fits a narrow phone without overflowing', (
    tester,
  ) async {
    await pumpList(tester, surfaceSize: const Size(320, 640));

    expect(find.text('Personal Trainer'), findsOneWidget);
    expect(find.byTooltip('Filters'), findsOneWidget);
    expect(find.text('Mai'), findsOneWidget);
    expect(find.text('Ha'), findsOneWidget);
    expect(find.text('Hung'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
