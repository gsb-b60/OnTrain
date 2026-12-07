import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/paymentController.dart';
import 'package:ontrain/data/object/payment.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/paymentRepository.dart';

import '../test_utils/mock_supabase.mocks.dart';

class _FakePaymentRepository extends PaymentRepository {
  _FakePaymentRepository({this.payment, this.fail = false})
    : super(supabaseClient: MockSupabaseClient());

  final Payment? payment;
  final bool fail;

  @override
  Future<Result<Payment?>> fetchPaymentByBooking(String bookingId) async {
    if (fail) {
      return Result.failure(
        RepoError(message: 'Error fetching payment: network down', code: 500),
      );
    }
    return Result.success(payment);
  }
}

Paymentcontroller _buildController(_FakePaymentRepository repository) {
  return Paymentcontroller(
    repository: repository,
    authController: AuthController(
      repo: Authrepo(supabaseClient: MockSupabaseClient()),
    ),
  );
}

void main() {
  test('a booking without a payment is a success, not an error', () async {
    final controller = _buildController(_FakePaymentRepository());

    final payment = await controller.fetchPaymentForBooking('booking-1');

    expect(payment, isNull);
    expect(controller.paymentForBooking, isNull);
    expect(controller.state, ViewState.success);
    expect(controller.error, isNull);
  });

  test('an existing payment is returned', () async {
    final existing = Payment(
      id: 'payment-1',
      bookingId: 'booking-1',
      clientId: 'client-1',
      amountCents: 200000,
      platformCommissionCents: 20000,
      ptAmountCents: 180000,
      paymentMethod: 'stripe',
    );
    final controller = _buildController(
      _FakePaymentRepository(payment: existing),
    );

    final payment = await controller.fetchPaymentForBooking('booking-1');

    expect(payment?.id, 'payment-1');
    expect(controller.state, ViewState.success);
  });

  test('a repository failure still sets the error state', () async {
    final controller = _buildController(_FakePaymentRepository(fail: true));

    final payment = await controller.fetchPaymentForBooking('booking-1');

    expect(payment, isNull);
    expect(controller.state, ViewState.error);
    expect(controller.error, contains('network down'));
  });
}
