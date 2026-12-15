import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/ptEarningsController.dart';
import 'package:ontrain/data/enum/earningsStatus.dart';
import 'package:ontrain/data/enum/payoutStatus.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/payout.dart';
import 'package:ontrain/data/object/pt_earnings.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/PTDisplay/pt_earnings_page.dart';
import 'package:ontrain/feature/PTDisplay/widgets/earnings_balance_card.dart';
import 'package:ontrain/feature/PTDisplay/widgets/earnings_empty_state.dart';
import 'package:ontrain/feature/PTDisplay/widgets/earnings_section_header.dart';
import 'package:ontrain/feature/PTDisplay/widgets/earnings_tile.dart';
import 'package:ontrain/feature/PTDisplay/widgets/payout_request_dialog.dart';
import 'package:ontrain/feature/PTDisplay/widgets/payout_tile.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/earningsRepository.dart';
import 'package:ontrain/repo/payoutRepository.dart';
import 'package:provider/provider.dart';

import '../test_utils/mock_supabase.mocks.dart';

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo() : super(supabaseClient: MockSupabaseClient());

  @override
  Future<Result<UserData>> getCurrentUser() async {
    return Result.success(
      UserData(
        id: 'pt-1',
        email: 'pt@test.com',
        fullName: 'Test PT',
        role: UserRole.pt,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      ),
    );
  }
}

class _FakeEarningsRepository extends EarningsRepository {
  _FakeEarningsRepository({
    this.available = 750000,
    this.pending = 150000,
    this.paidOut = 300000,
    this.history = const [],
  }) : super(supabaseClient: MockSupabaseClient());

  int available;
  int pending;
  int paidOut;
  List<PTEarnings> history;
  bool throwOnAvailable = false;
  int fetchCalls = 0;

  @override
  Future<Result<int>> fetchAvailableEarnings(String ptId) async {
    fetchCalls++;
    if (throwOnAvailable) {
      throw Exception('boom');
    }
    return Result.success(available);
  }

  @override
  Future<Result<int>> fetchPendingEarnings(String ptId) async {
    return Result.success(pending);
  }

  @override
  Future<Result<int>> fetchPaidOutEarnings(String ptId) async {
    return Result.success(paidOut);
  }

  @override
  Future<Result<List<PTEarnings>>> fetchEarningsHistory(String ptId) async {
    return Result.success(List.of(history));
  }
}

class _FakePayoutRepository extends PayoutRepository {
  _FakePayoutRepository({
    this.payouts = const [],
    this.minPayoutAmount = 50000,
    this.requestError,
  }) : super(supabaseClient: MockSupabaseClient());

  List<Payout> payouts;
  int minPayoutAmount;
  RepoError? requestError;
  int requestCalls = 0;

  @override
  Future<Result<List<Payout>>> fetchPayoutsByPT(String ptId) async {
    return Result.success(List.of(payouts));
  }

  @override
  Future<Result<int>> fetchMinPayoutAmount() async {
    return Result.success(minPayoutAmount);
  }

  @override
  Future<Result<String>> requestPayout() async {
    requestCalls++;
    final error = requestError;
    if (error != null) {
      return Result.failure(error);
    }
    return Result.success('payout-1');
  }
}

PTEarnings _earning(EarningsStatus status, int amount) {
  return PTEarnings(
    id: 'earning-${status.dbValue}',
    ptId: 'pt-1',
    bookingId: 'a1b2c3d4-booking-ref',
    amountCents: amount,
    platformCommissionPercent: 15,
    platformCommissionFixedCents: 0,
    platformCommissionCents: (amount * 0.15).round(),
    netAmountCents: amount - (amount * 0.15).round(),
    isReleased: status != EarningsStatus.pending,
    payoutId: status == EarningsStatus.paidOut ? 'payout-1' : null,
    createdAt: DateTime(2026, 12, 10, 9, 30),
  );
}

Payout _payout(PayoutStatus status, int amount) {
  return Payout(
    id: 'payout-${status.dbValue}',
    ptId: 'pt-1',
    amountCents: amount,
    status: status,
    requestedAt: DateTime(2026, 12, 10, 10),
    processedAt: status == PayoutStatus.completed
        ? DateTime(2026, 12, 11, 10)
        : null,
    bankAccountName: 'NGUYEN VAN HUNG',
    bankAccountNumber: '0123456789',
    bankName: 'Vietcombank',
    failureReason: status == PayoutStatus.failed
        ? 'Bank account rejected'
        : null,
  );
}

Future<PTEarningsController> _buildController({
  _FakeEarningsRepository? earningsRepository,
  _FakePayoutRepository? payoutRepository,
}) async {
  final auth = AuthController(repo: _FakeAuthrepo());
  await auth.getCurrentUserData();
  return PTEarningsController(
    earningsRepository: earningsRepository ?? _FakeEarningsRepository(),
    payoutRepository: payoutRepository ?? _FakePayoutRepository(),
    authController: auth,
  );
}

Future<void> _pumpPage(
  WidgetTester tester,
  PTEarningsController controller,
) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<PTEarningsController>.value(
      value: controller,
      child: const MaterialApp(home: PTEarningsPage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders balances, earnings and payouts through split widgets', (
    tester,
  ) async {
    final earningsRepository = _FakeEarningsRepository(
      history: [
        _earning(EarningsStatus.pending, 300000),
        _earning(EarningsStatus.released, 450000),
        _earning(EarningsStatus.paidOut, 600000),
      ],
    );
    final payoutRepository = _FakePayoutRepository(
      payouts: [
        _payout(PayoutStatus.pending, 200000),
        _payout(PayoutStatus.completed, 300000),
        _payout(PayoutStatus.failed, 120000),
      ],
    );
    final controller = await _buildController(
      earningsRepository: earningsRepository,
      payoutRepository: payoutRepository,
    );

    await _pumpPage(tester, controller);

    expect(earningsRepository.fetchCalls, 1);
    expect(find.byType(EarningsBalanceCard), findsNWidgets(3));
    expect(find.byType(EarningsSectionHeader), findsNWidgets(2));
    expect(find.byType(EarningsTile), findsNWidgets(3));
    expect(find.byType(PayoutTile), findsNWidgets(3));
    expect(find.text('750,000 VND'), findsOneWidget);
    expect(find.text('150,000 VND'), findsOneWidget);
    expect(find.text('300,000 VND'), findsNWidgets(2));
    expect(find.byTooltip('Request Payout'), findsOneWidget);
    expect(find.text('Failed: Bank account rejected'), findsOneWidget);
  });

  testWidgets('shows the minimum payout hint and hides the action below it', (
    tester,
  ) async {
    final controller = await _buildController(
      earningsRepository: _FakeEarningsRepository(
        available: 30000,
        pending: 0,
        paidOut: 0,
      ),
      payoutRepository: _FakePayoutRepository(minPayoutAmount: 100000),
    );

    await _pumpPage(tester, controller);

    expect(find.byTooltip('Request Payout'), findsNothing);
    expect(
      find.text(
        'Minimum payout: 100,000 VND. Your available balance: 30,000 VND',
      ),
      findsOneWidget,
    );
    expect(find.byType(EarningsEmptyState), findsNWidgets(2));
    expect(find.text('No earnings yet'), findsOneWidget);
    expect(find.text('No payouts requested yet'), findsOneWidget);
  });

  testWidgets('surfaces a load failure and retries', (tester) async {
    final earningsRepository = _FakeEarningsRepository()
      ..throwOnAvailable = true;
    final controller = await _buildController(
      earningsRepository: earningsRepository,
    );

    await _pumpPage(tester, controller);

    expect(find.textContaining('Error fetching earnings'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    earningsRepository.throwOnAvailable = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(earningsRepository.fetchCalls, 2);
    expect(find.text('Earnings History'), findsOneWidget);
  });

  testWidgets('requests a payout from the confirmation dialog', (tester) async {
    final payoutRepository = _FakePayoutRepository();
    final controller = await _buildController(
      payoutRepository: payoutRepository,
    );

    await _pumpPage(tester, controller);

    await tester.tap(find.byTooltip('Request Payout'));
    await tester.pumpAndSettle();

    expect(find.byType(PayoutRequestDialog), findsOneWidget);
    expect(find.text('Available: 750,000 VND'), findsOneWidget);
    expect(find.text('Min: 50,000 VND'), findsOneWidget);

    await tester.tap(find.text('Request'));
    await tester.pumpAndSettle();

    expect(payoutRepository.requestCalls, 1);
    expect(find.byType(PayoutRequestDialog), findsNothing);
    expect(find.byType(PTEarningsPage), findsOneWidget);
  });

  testWidgets('surfaces a failed payout request as an error state', (
    tester,
  ) async {
    final payoutRepository = _FakePayoutRepository(
      requestError: RepoError(
        message: 'Bank details not configured in profile',
        code: 500,
      ),
    );
    final controller = await _buildController(
      payoutRepository: payoutRepository,
    );

    await _pumpPage(tester, controller);
    await tester.tap(find.byTooltip('Request Payout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Request'));
    await tester.pumpAndSettle();

    expect(payoutRepository.requestCalls, 1);
    expect(find.text('Bank details not configured in profile'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('cancel closes the payout dialog without requesting', (
    tester,
  ) async {
    final payoutRepository = _FakePayoutRepository();
    final controller = await _buildController(
      payoutRepository: payoutRepository,
    );

    await _pumpPage(tester, controller);

    await tester.tap(find.byTooltip('Request Payout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(payoutRepository.requestCalls, 0);
    expect(find.byType(PayoutRequestDialog), findsNothing);
  });
}
