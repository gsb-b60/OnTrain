import 'dart:core';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthController extends ChangeNotifier {
  final Authrepo repo;
  AuthController({Authrepo? repo, SupabaseClient? supabaseClient})
    : repo = repo ?? Authrepo(supabaseClient: supabaseClient);
  ViewState state = ViewState.idle;
  UserData? _user;
  String? error;
  bool _googleSignInLoading = false;
  bool _avatarUploading = false;
  UserData? get user => _user;

  /// True while Supabase is handing off to the browser for Google sign-in.
  bool get googleSignInLoading => _googleSignInLoading;

  /// True while the profile picture is being uploaded to Supabase Storage.
  bool get avatarUploading => _avatarUploading;

  /// Starts Google OAuth. The session arrives asynchronously through the auth
  /// deep link, so success here only means the browser was opened.
  Future<Result<void>> signInWithGoogle() async {
    if (_googleSignInLoading) {
      return Result.failure(
        RepoError(message: 'Google sign-in is already in progress', code: 409),
      );
    }

    _googleSignInLoading = true;
    error = null;
    notifyListeners();

    try {
      final result = await repo.signInWithGoogle();
      if (result.isError) {
        error = result.error?.message;
        state = ViewState.error;
      } else {
        state = ViewState.idle;
      }
      return result;
    } catch (e) {
      error = e.toString();
      state = ViewState.error;
      return Result.failure(RepoError(message: error!, code: 500));
    } finally {
      _googleSignInLoading = false;
      notifyListeners();
    }
  }

  Future<Result<void>> signIn(String email, String password) async {
    final trimmedEmail = email.trim();
    final trimmedPassword = password.trim();

    if (trimmedEmail.isEmpty || trimmedPassword.isEmpty) {
      error = 'Please enter both email and password';
      state = ViewState.error;
      notifyListeners();
      return Result.failure(RepoError(message: error!, code: 400));
    }

    if (state != ViewState.loading) {
      state = ViewState.loading;
      error = null;
      notifyListeners();
    }

    try {
      final result = await repo.signIn(trimmedEmail, trimmedPassword);
      if (result.isSuccess) {
        state = ViewState.success;
      } else {
        error = result.error?.message;
        state = ViewState.error;
      }
      notifyListeners();
      return result;
    } catch (e) {
      error = e.toString();
      state = ViewState.error;
      notifyListeners();
      return Result.failure(RepoError(message: error!, code: 500));
    }
  }

  Future<Result<void>> signUp(
    String email,
    String password,
    UserRole role,
    String fullName,
    DateTime dateOfBirth,
  ) async {
    final trimmedName = fullName.trim();
    final trimmedEmail = email.trim();
    final trimmedPassword = password.trim();

    if (trimmedName.isEmpty ||
        trimmedEmail.isEmpty ||
        trimmedPassword.isEmpty) {
      error = 'Hãy điền đầy đủ thông tin và chọn loại tài khoản';
      state = ViewState.error;
      notifyListeners();
      return Result.failure(RepoError(message: error!, code: 400));
    }

    if (state != ViewState.loading) {
      state = ViewState.loading;
      error = null;
      notifyListeners();
    }

    try {
      final result = await repo.signUp(
        trimmedEmail,
        trimmedPassword,
        role,
        trimmedName,
        dateOfBirth,
      );
      if (result.isSuccess) {
        state = ViewState.success;
      } else {
        error = result.error?.message;
        state = ViewState.error;
      }
      notifyListeners();
      return result;
    } catch (e) {
      error = e.toString();
      state = ViewState.error;
      notifyListeners();
      return Result.failure(RepoError(message: error!, code: 500));
    }
  }

  Future<void> signOut() async {
    await repo.signOut();
    // Controllers cache user-scoped data (e.g. favourites); notify them so it
    // is dropped before the next account signs in.
    _user = null;
    state = ViewState.idle;
    error = null;
    notifyListeners();
  }

  Future<void> getCurrentUserData() async {
    if (state != ViewState.loading) {
      state = ViewState.loading;
      notifyListeners();
    }

    final result = await repo.getCurrentUser();

    if (result.isSuccess) {
      final user = result.data;
      _user = user;
      error = null;
      state = ViewState.success;
      notifyListeners();

      final avatarUrl = user?.avatarUrl;
      if (user != null &&
          avatarUrl != null &&
          Authrepo.isGoogleAvatarUrl(avatarUrl)) {
        final synced = await repo.syncGoogleAvatar(avatarUrl);
        final syncedUrl = synced.data;
        final current = _user;
        if (synced.isSuccess &&
            syncedUrl != null &&
            syncedUrl != avatarUrl &&
            current != null &&
            current.id == user.id) {
          _user = current.copyWith(avatarUrl: syncedUrl);
          notifyListeners();
        }
      }
      return;
    }

    error = result.error!.message;
    state = ViewState.error;
    notifyListeners();
  }

  /// Saves the editable profile fields and replaces the cached user with the
  /// row returned by Supabase, so every screen watching [user] updates at once.
  Future<Result<UserData>> updateProfile({
    required String fullName,
    String? phone,
    DateTime? dateOfBirth,
    String? gender,
  }) async {
    final current = _user;
    if (current == null || current.id == null) {
      error = 'No user signed in';
      state = ViewState.error;
      notifyListeners();
      return Result.failure(RepoError(message: error!, code: 401));
    }

    final trimmedName = fullName.trim();
    if (trimmedName.isEmpty) {
      error = 'Full name cannot be empty';
      state = ViewState.error;
      notifyListeners();
      return Result.failure(RepoError(message: error!, code: 400));
    }

    state = ViewState.loading;
    error = null;
    notifyListeners();

    try {
      final result = await repo.updateProfile(
        userId: current.id!,
        fullName: trimmedName,
        phone: phone,
        dateOfBirth: dateOfBirth,
        gender: gender,
      );
      if (result.isSuccess && result.data != null) {
        _user = result.data;
        state = ViewState.success;
      } else {
        error = result.error?.message ?? 'Failed to update profile';
        state = ViewState.error;
      }
      notifyListeners();
      return result;
    } catch (e) {
      error = e.toString();
      state = ViewState.error;
      notifyListeners();
      return Result.failure(RepoError(message: error!, code: 500));
    }
  }

  /// Uploads a new profile picture and refreshes the cached user with the
  /// returned `profiles` row.
  Future<Result<UserData>> uploadAvatar({
    required Uint8List bytes,
    required String contentType,
  }) async {
    final current = _user;
    if (current == null || current.id == null) {
      error = 'No user signed in';
      state = ViewState.error;
      notifyListeners();
      return Result.failure(RepoError(message: error!, code: 401));
    }
    if (_avatarUploading) {
      return Result.failure(
        RepoError(message: 'Avatar upload is already in progress', code: 409),
      );
    }

    _avatarUploading = true;
    state = ViewState.loading;
    error = null;
    notifyListeners();

    try {
      final result = await repo.uploadAvatar(
        userId: current.id!,
        bytes: bytes,
        contentType: contentType,
      );
      if (result.isSuccess && result.data != null) {
        _user = result.data;
        state = ViewState.success;
      } else {
        error = result.error?.message ?? 'Failed to update avatar';
        state = ViewState.error;
      }
      return result;
    } catch (e) {
      error = e.toString();
      state = ViewState.error;
      return Result.failure(RepoError(message: error!, code: 500));
    } finally {
      _avatarUploading = false;
      notifyListeners();
    }
  }
}
