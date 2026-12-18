import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:ontrain/repo/auth/authRepo.dart';

import '../test_utils/mock_supabase.mocks.dart';

UserData _user() {
  return UserData(
    id: 'user-1',
    email: 'hung.nguyen@ontrain.vn',
    fullName: 'Nguyễn Văn Hưng',
    phone: '+84 912 345 678',
    dateOfBirth: DateTime(1995, 4, 12),
    role: UserRole.client,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );
}

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo(this.user) : super(supabaseClient: MockSupabaseClient());

  UserData user;
  Result<UserData>? updateResult;
  int updateCalls = 0;
  String? lastUserId;
  String? lastFullName;
  String? lastPhone;
  DateTime? lastDateOfBirth;

  @override
  Future<Result<UserData>> getCurrentUser() async => Result.success(user);

  @override
  Future<Result<UserData>> updateProfile({
    required String userId,
    required String fullName,
    String? phone,
    DateTime? dateOfBirth,
  }) async {
    updateCalls++;
    lastUserId = userId;
    lastFullName = fullName;
    lastPhone = phone;
    lastDateOfBirth = dateOfBirth;
    return updateResult ??
        Result.success(
          user.copyWith(
            fullName: fullName,
            phone: phone,
            dateOfBirth: dateOfBirth,
          ),
        );
  }
}

void main() {
  test(
    'updateProfile trims the name, saves and refreshes the cached user',
    () async {
      final repo = _FakeAuthrepo(_user());
      final updated = _user().copyWith(
        fullName: 'Trần Minh',
        phone: '+84 901 234 567',
        dateOfBirth: DateTime(1996, 5, 20),
      );
      repo.updateResult = Result.success(updated);

      final controller = AuthController(repo: repo);
      await controller.getCurrentUserData();
      var notifications = 0;
      controller.addListener(() => notifications++);

      final result = await controller.updateProfile(
        fullName: '  Trần Minh  ',
        phone: '+84 901 234 567',
        dateOfBirth: DateTime(1996, 5, 20),
      );

      expect(result.isSuccess, isTrue);
      expect(repo.updateCalls, 1);
      expect(repo.lastUserId, 'user-1');
      expect(repo.lastFullName, 'Trần Minh');
      expect(repo.lastPhone, '+84 901 234 567');
      expect(repo.lastDateOfBirth, DateTime(1996, 5, 20));
      expect(controller.user!.fullName, 'Trần Minh');
      expect(controller.user!.phone, '+84 901 234 567');
      expect(controller.state, ViewState.success);
      expect(controller.error, isNull);
      expect(notifications, greaterThan(0));
    },
  );

  test(
    'updateProfile rejects a blank full name without calling the repo',
    () async {
      final repo = _FakeAuthrepo(_user());
      final controller = AuthController(repo: repo);
      await controller.getCurrentUserData();

      final result = await controller.updateProfile(fullName: '   ');

      expect(result.isError, isTrue);
      expect(result.error!.message, 'Full name cannot be empty');
      expect(repo.updateCalls, 0);
      expect(controller.user!.fullName, 'Nguyễn Văn Hưng');
      expect(controller.state, ViewState.error);
      expect(controller.error, 'Full name cannot be empty');
    },
  );

  test('updateProfile requires a signed-in user', () async {
    final repo = _FakeAuthrepo(_user());
    final controller = AuthController(repo: repo);

    final result = await controller.updateProfile(fullName: 'Trần Minh');

    expect(result.isError, isTrue);
    expect(result.error!.message, 'No user signed in');
    expect(repo.updateCalls, 0);
    expect(controller.user, isNull);
    expect(controller.state, ViewState.error);
  });

  test('updateProfile keeps the old user when the repo fails', () async {
    final repo = _FakeAuthrepo(_user());
    repo.updateResult = Result.failure(
      RepoError(message: 'Failed to update profile', code: 500),
    );
    final controller = AuthController(repo: repo);
    await controller.getCurrentUserData();

    final result = await controller.updateProfile(fullName: 'Trần Minh');

    expect(result.isError, isTrue);
    expect(controller.user!.fullName, 'Nguyễn Văn Hưng');
    expect(controller.state, ViewState.error);
    expect(controller.error, 'Failed to update profile');
  });
}
