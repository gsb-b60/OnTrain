import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/reviewController.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/review.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/reviewRepository.dart';

import '../test_utils/mock_supabase.mocks.dart';

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo() : super(supabaseClient: MockSupabaseClient());

  @override
  Future<Result<UserData>> getCurrentUser() async {
    return Result.success(
      UserData(
        id: 'client-1',
        email: 'client@test.com',
        fullName: 'Test Client',
        role: UserRole.client,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
  }
}

class _FakeReviewRepository extends ReviewRepository {
  _FakeReviewRepository({this.fail = false})
    : super(supabaseClient: MockSupabaseClient());

  final bool fail;
  final List<Review> submitted = [];

  @override
  Future<Result<void>> submitReview(Review review) async {
    submitted.add(review);
    if (fail) {
      return Result.failure(
        RepoError(message: 'Review already exists for this booking', code: 409),
      );
    }
    return Result.success(null);
  }
}

Future<ReviewController> _buildController(
  _FakeReviewRepository repository,
) async {
  final auth = AuthController(repo: _FakeAuthrepo());
  await auth.getCurrentUserData();

  return ReviewController(repository: repository, authController: auth);
}

void main() {
  test('submitReview reports success for a void repository result', () async {
    final repository = _FakeReviewRepository();
    final controller = await _buildController(repository);

    final succeeded = await controller.submitReview(
      bookingId: 'booking-1',
      ptId: 'pt-1',
      rating: 5,
      comment: 'Great session',
    );

    expect(succeeded, isTrue);
    expect(controller.state, ViewState.success);
    expect(controller.error, isNull);
    expect(repository.submitted.single.rating, 5);
  });

  test('submitReview still reports repository failures', () async {
    final controller = await _buildController(
      _FakeReviewRepository(fail: true),
    );

    final succeeded = await controller.submitReview(
      bookingId: 'booking-1',
      ptId: 'pt-1',
      rating: 4,
    );

    expect(succeeded, isFalse);
    expect(controller.state, ViewState.error);
    expect(controller.error, contains('already exists'));
  });

  test(
    'submitReview rejects an out-of-range rating before calling the repo',
    () async {
      final repository = _FakeReviewRepository();
      final controller = await _buildController(repository);

      final succeeded = await controller.submitReview(
        bookingId: 'booking-1',
        ptId: 'pt-1',
        rating: 6,
      );

      expect(succeeded, isFalse);
      expect(repository.submitted, isEmpty);
    },
  );
}
