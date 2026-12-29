import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:ontrain/repo/auth/authRepo.dart';

import '../test_utils/mock_supabase.mocks.dart';

UserData _user({String? avatarUrl}) {
  return UserData(
    id: 'user-1',
    email: 'hung.nguyen@ontrain.vn',
    fullName: 'Nguyễn Văn Hưng',
    phone: '+84 912 345 678',
    dateOfBirth: DateTime(1995, 4, 12),
    avatarUrl: avatarUrl,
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
  String? lastGender;
  String? uploadedContentType;
  Uint8List? uploadedBytes;
  Result<String>? syncResult;
  int syncCalls = 0;
  String? lastSyncAvatarUrl;

  @override
  Future<Result<UserData>> getCurrentUser() async => Result.success(user);

  @override
  Future<Result<String>> syncGoogleAvatar(String avatarUrl) async {
    syncCalls++;
    lastSyncAvatarUrl = avatarUrl;
    return syncResult ??
        Result.success(
          'https://example.supabase.co/storage/v1/object/public/avatars/user-1/google_abc.png',
        );
  }

  @override
  Future<Result<UserData>> updateProfile({
    required String userId,
    required String fullName,
    String? phone,
    DateTime? dateOfBirth,
    String? gender,
  }) async {
    updateCalls++;
    lastUserId = userId;
    lastFullName = fullName;
    lastPhone = phone;
    lastDateOfBirth = dateOfBirth;
    lastGender = gender;
    return updateResult ??
        Result.success(
          user.copyWith(
            fullName: fullName,
            phone: phone,
            dateOfBirth: dateOfBirth,
            gender: gender,
          ),
        );
  }

  @override
  Future<Result<UserData>> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String contentType,
  }) async {
    uploadedBytes = bytes;
    uploadedContentType = contentType;
    user = user.copyWith(
      avatarUrl:
          'https://example.supabase.co/storage/v1/object/public/avatars/$userId/avatar.jpg',
    );
    return Result.success(user);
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
        gender: 'male',
      );

      expect(result.isSuccess, isTrue);
      expect(repo.updateCalls, 1);
      expect(repo.lastUserId, 'user-1');
      expect(repo.lastFullName, 'Trần Minh');
      expect(repo.lastPhone, '+84 901 234 567');
      expect(repo.lastDateOfBirth, DateTime(1996, 5, 20));
      expect(repo.lastGender, 'male');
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

  test(
    'uploadAvatar stores the returned avatar URL on the cached user',
    () async {
      final repo = _FakeAuthrepo(_user());
      final controller = AuthController(repo: repo);
      await controller.getCurrentUserData();

      final bytes = Uint8List.fromList([1, 2, 3]);
      final result = await controller.uploadAvatar(
        bytes: bytes,
        contentType: 'image/png',
      );

      expect(result.isSuccess, isTrue);
      expect(repo.uploadedBytes, bytes);
      expect(repo.uploadedContentType, 'image/png');
      expect(controller.user!.avatarUrl, contains('/avatars/user-1/'));
      expect(controller.avatarUploading, isFalse);
      expect(controller.state, ViewState.success);
    },
  );

  test('uploadAvatar requires a signed-in user', () async {
    final repo = _FakeAuthrepo(_user());
    final controller = AuthController(repo: repo);

    final result = await controller.uploadAvatar(
      bytes: Uint8List.fromList([1]),
      contentType: 'image/png',
    );

    expect(result.isError, isTrue);
    expect(repo.uploadedBytes, isNull);
    expect(controller.state, ViewState.error);
  });

  test('getCurrentUserData swaps a Google avatar for the hosted copy', () async {
    const googleUrl =
        'https://lh3.googleusercontent.com/a/ACg8ocTestPicture=s96-c';
    const hostedUrl =
        'https://example.supabase.co/storage/v1/object/public/avatars/user-1/google_abc.png';
    final repo = _FakeAuthrepo(_user(avatarUrl: googleUrl));
    final controller = AuthController(repo: repo);
    final seenAvatars = <String?>[];
    controller.addListener(() {
      if (controller.user != null) {
        seenAvatars.add(controller.user!.avatarUrl);
      }
    });

    await controller.getCurrentUserData();

    expect(repo.syncCalls, 1);
    expect(repo.lastSyncAvatarUrl, googleUrl);
    expect(seenAvatars, [googleUrl, hostedUrl]);
    expect(controller.user!.avatarUrl, hostedUrl);
    expect(controller.state, ViewState.success);
  });

  test('getCurrentUserData does not sync a Supabase-hosted avatar', () async {
    const hostedUrl =
        'https://example.supabase.co/storage/v1/object/public/avatars/user-1/avatar_1.png';
    final repo = _FakeAuthrepo(_user(avatarUrl: hostedUrl));
    final controller = AuthController(repo: repo);

    await controller.getCurrentUserData();

    expect(repo.syncCalls, 0);
    expect(controller.user!.avatarUrl, hostedUrl);
    expect(controller.state, ViewState.success);
  });

  test('getCurrentUserData keeps the profile when avatar sync fails', () async {
    const googleUrl =
        'https://lh3.googleusercontent.com/a/ACg8ocTestPicture=s96-c';
    final repo = _FakeAuthrepo(_user(avatarUrl: googleUrl));
    repo.syncResult = Result.failure(
      RepoError(message: 'Failed to sync avatar', code: 500),
    );
    final controller = AuthController(repo: repo);

    await controller.getCurrentUserData();

    expect(repo.syncCalls, 1);
    expect(controller.user!.avatarUrl, googleUrl);
    expect(controller.state, ViewState.success);
    expect(controller.error, isNull);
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
