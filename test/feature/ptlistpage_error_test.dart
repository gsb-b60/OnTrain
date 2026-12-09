import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/calendarController.dart';
import 'package:ontrain/controller/paymentController.dart';
import 'package:ontrain/controller/ptController.dart';
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/feature/PTDisplay/ptlistpage.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/bookingRepository.dart';
import 'package:ontrain/repo/favoriteRepository.dart';
import 'package:ontrain/repo/paymentRepository.dart';
import 'package:ontrain/repo/ptRepository.dart';
import 'package:provider/provider.dart';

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
  _StubPTRepository(this.result) : super(supabaseClient: MockSupabaseClient());

  Result<List<PT>> result;

  @override
  Future<Result<List<PT>>> getPTsWithLimit(int limit) async => result;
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

Future<void> _pumpList(WidgetTester tester, PTController controller) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<PTController>.value(
      value: controller,
      child: const MaterialApp(home: PTListpage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a failed load shows an error with a retry action', (
    tester,
  ) async {
    final repository = _StubPTRepository(
      Result.failure(
        RepoError(
          message: 'Error loading trainers: SocketException: network down',
          code: 500,
        ),
      ),
    );
    await _pumpList(tester, _buildController(repository));

    expect(find.text("Couldn't load trainers"), findsOneWidget);
    expect(find.textContaining('network down'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('No trainers available yet'), findsNothing);
  });

  testWidgets('retry recovers from a failed load', (tester) async {
    final repository = _StubPTRepository(
      Result.failure(
        RepoError(message: 'Error loading trainers: network down', code: 500),
      ),
    );
    await _pumpList(tester, _buildController(repository));

    repository.result = Result.success([_pt('mai', 'Mai')]);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load trainers"), findsNothing);
    expect(find.text('Mai'), findsOneWidget);
  });

  testWidgets('a successful empty result keeps the empty state', (
    tester,
  ) async {
    final repository = _StubPTRepository(Result.success(const <PT>[]));
    await _pumpList(tester, _buildController(repository));

    expect(find.text('No trainers available yet'), findsOneWidget);
    expect(find.text("Couldn't load trainers"), findsNothing);
    expect(find.text('Try again'), findsNothing);
  });
}
