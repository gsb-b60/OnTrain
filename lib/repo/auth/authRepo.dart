import 'package:flutter/foundation.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/errorHandle/authErrorHandle.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Authrepo {
  final SupabaseClient _supabaseClient;

  Authrepo({SupabaseClient? supabaseClient})
    : _supabaseClient = supabaseClient ?? Supabase.instance.client;

  /// Deep link registered for OAuth callbacks on Android and iOS.
  static const String appOAuthRedirectUrl = 'com.gsb.ontrain://login-callback';

  /// Where the auth provider returns the user after OAuth consent.
  ///
  /// Web returns to the page that started the flow; mobile hands the callback
  /// back to the app through [appOAuthRedirectUrl].
  static String get oauthRedirectUrl =>
      kIsWeb ? Uri.base.origin : appOAuthRedirectUrl;

  Future<Result<User>> signIn(String email, String password) async {
    try {
      final response = await _supabaseClient.auth.signInWithPassword(
        password: password,
        email: email,
      );
      if (response.user == null) {
        return Result.failure(
          RepoError(message: 'Không tìm thấy người dùng', code: 500),
        );
      }
      return Result.success(_supabaseClient.auth.currentUser!);
    } catch (e) {
      return Result.failure(AuthErrorHandle.mapError(e));
    }
  }

  Future<Result<User>> signUp(
    String email,
    String password,
    UserRole role,
    String fullName,
    DateTime dateOfBirth,
  ) async {
    try {
      // The handle_new_user trigger creates the profiles row from this
      // metadata, so signup also works when email confirmation withholds the
      // session and the old client-side insert would fail RLS.
      final response = await _supabaseClient.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName.trim(),
          'role': role.dbValue,
          'date_of_birth': dateOfBirth.toIso8601String().split('T').first,
        },
      );
      if (response.user == null) {
        return Result.failure(
          RepoError(message: 'Failed to sign up', code: 500),
        );
      }
      return Result.success(response.user!);
    } catch (e) {
      return Result.failure(AuthErrorHandle.mapError(e));
    }
  }

  /// Opens Google's OAuth page through Supabase Auth.
  ///
  /// Success only means the browser opened; the session arrives later through
  /// the auth deep link and `onAuthStateChange`.
  Future<Result<void>> signInWithGoogle() async {
    try {
      final launched = await _supabaseClient.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: oauthRedirectUrl,
        authScreenLaunchMode: kIsWeb
            ? LaunchMode.platformDefault
            : LaunchMode.externalApplication,
      );
      if (!launched) {
        return Result.failure(
          RepoError(message: 'Không thể mở trang đăng nhập Google', code: 500),
        );
      }
      return Result.success(null);
    } catch (e) {
      return Result.failure(AuthErrorHandle.mapError(e));
    }
  }

  Future<Result<String>> signOut() async {
    try {
      await _supabaseClient.auth.signOut();
      return Result.success('signed out');
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Failed to sign out', code: 500),
      );
    }
  }

  String? getCurrentUserEmail() {
    final user = _supabaseClient.auth.currentUser;
    return user?.email;
  }

  Future<Result<UserData>> getCurrentUser() async {
    try {
      final user = _supabaseClient.auth.currentUser;
      if (user == null) {
        return Result.failure(
          RepoError(message: 'No user signed in', code: 404),
        );
      }
      final userData = await _supabaseClient
          .from('profiles')
          .select()
          .eq('id', user.id)
          .single();
      if (userData.isEmpty) {
        return Result.failure(
          RepoError(message: 'User data not found', code: 404),
        );
      }
      return Result.success(UserData.fromMap(userData));
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Failed to get current user', code: 500),
      );
    }
  }

  /// Updates the editable columns on the signed-in user's own profile row.
  ///
  /// Email stays tied to the auth account, so only `full_name`, `phone` and
  /// `date_of_birth` are written. An empty phone number is stored as `null` so
  /// the profile screen can show its "not set" fallback instead of a blank.
  Future<Result<UserData>> updateProfile({
    required String userId,
    required String fullName,
    String? phone,
    DateTime? dateOfBirth,
  }) async {
    try {
      final trimmedPhone = phone?.trim();
      final updated = await _supabaseClient
          .from('profiles')
          .update({
            'full_name': fullName.trim(),
            'phone': (trimmedPhone == null || trimmedPhone.isEmpty)
                ? null
                : trimmedPhone,
            'date_of_birth': dateOfBirth?.toIso8601String().split('T').first,
          })
          .eq('id', userId)
          .select()
          .single();

      if (updated.isEmpty) {
        return Result.failure(
          RepoError(message: 'Profile not found', code: 404),
        );
      }
      return Result.success(UserData.fromMap(updated));
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Failed to update profile', code: 500),
      );
    }
  }
}
