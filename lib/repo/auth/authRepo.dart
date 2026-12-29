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

  /// Public Supabase Storage bucket holding profile pictures.
  static const String avatarBucket = 'avatars';

  /// Edge Function that mirrors a Google profile picture into [avatarBucket].
  static const String googleAvatarSyncFunction = 'sync-google-avatar';

  /// True when [url] points at a Google-hosted account picture.
  ///
  /// Those URLs cannot be hotlinked reliably: Google answers 429 when the
  /// request carries a localhost Referer/Origin (Flutter web), so the picture
  /// is copied into [avatarBucket] and served from Supabase instead.
  static bool isGoogleAvatarUrl(String? url) {
    final parsed = Uri.tryParse(url?.trim() ?? '');
    if (parsed == null || parsed.scheme != 'https') return false;
    final host = parsed.host.toLowerCase();
    return host == 'googleusercontent.com' ||
        host.endsWith('.googleusercontent.com');
  }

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
  /// Email stays tied to the auth account, so only `full_name`, `phone`,
  /// `date_of_birth` and `gender` are written. An empty phone number is stored
  /// as `null` so the profile screen can show its "not set" fallback instead
  /// of a blank.
  Future<Result<UserData>> updateProfile({
    required String userId,
    required String fullName,
    String? phone,
    DateTime? dateOfBirth,
    String? gender,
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
            'gender': gender,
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

  /// Asks [googleAvatarSyncFunction] to copy the signed-in user's Google
  /// picture into [avatarBucket] and returns the hosted public URL.
  Future<Result<String>> syncGoogleAvatar(String avatarUrl) async {
    if (!isGoogleAvatarUrl(avatarUrl)) {
      return Result.failure(
        RepoError(message: 'Not a Google avatar URL', code: 400),
      );
    }
    try {
      final response = await _supabaseClient.functions.invoke(
        googleAvatarSyncFunction,
      );
      final data = response.data;
      if (data is Map) {
        final syncedUrl = data['avatar_url'];
        if (syncedUrl is String && syncedUrl.trim().isNotEmpty) {
          return Result.success(syncedUrl.trim());
        }
      }
      return Result.failure(
        RepoError(message: 'Failed to sync avatar', code: 502),
      );
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Failed to sync avatar', code: 500),
      );
    }
  }

  /// Uploads [bytes] to the public [avatarBucket] under the user's own folder
  /// and saves the resulting public URL in `profiles.avatar_url`.
  ///
  /// The storage policy (`0018_avatar_storage.sql`) only allows writes whose
  /// first path segment matches `auth.uid()`, hence the `<userId>/...` path.
  Future<Result<UserData>> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String contentType,
  }) async {
    try {
      final extension = switch (contentType) {
        'image/png' => 'png',
        'image/webp' => 'webp',
        'image/gif' => 'gif',
        _ => 'jpg',
      };
      final path =
          '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}.$extension';
      final storage = _supabaseClient.storage.from(avatarBucket);
      await storage.uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(contentType: contentType, upsert: true),
      );
      final publicUrl = storage.getPublicUrl(path);
      final updated = await _supabaseClient
          .from('profiles')
          .update({'avatar_url': publicUrl})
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
        RepoError(message: 'Failed to update avatar', code: 500),
      );
    }
  }
}
