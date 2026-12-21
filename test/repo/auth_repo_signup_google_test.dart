import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../test_utils/mock_supabase.mocks.dart';

class _FakeGoTrueClient extends Fake implements GoTrueClient {
  String? lastEmail;
  String? lastPassword;
  Map<String, dynamic>? lastData;
  User? user;

  @override
  Future<AuthResponse> signUp({
    String? email,
    String? phone,
    required String password,
    String? emailRedirectTo,
    Map<String, dynamic>? data,
    String? captchaToken,
    OtpChannel channel = OtpChannel.sms,
  }) async {
    lastEmail = email;
    lastPassword = password;
    lastData = data;
    return AuthResponse(user: user);
  }
}

final _user = User(
  id: 'user-1',
  appMetadata: const {},
  userMetadata: const {},
  aud: 'authenticated',
  createdAt: '2026-01-01T00:00:00Z',
  email: 'new@ontrain.test',
);

void main() {
  group('Authrepo.signUp', () {
    test(
      'passes profile metadata and skips the client-side profile insert',
      () async {
        final client = MockSupabaseClient();
        final auth = _FakeGoTrueClient()..user = _user;
        when(client.auth).thenReturn(auth);
        final repository = Authrepo(supabaseClient: client);

        final result = await repository.signUp(
          'new@ontrain.test',
          'secret123',
          UserRole.pt,
          '  Nguyễn Văn A  ',
          DateTime(1995, 4, 12),
        );

        expect(result.isSuccess, isTrue);
        expect(result.data, _user);
        expect(auth.lastEmail, 'new@ontrain.test');
        expect(auth.lastPassword, 'secret123');
        expect(auth.lastData, {
          'full_name': 'Nguyễn Văn A',
          'role': 'pt',
          'date_of_birth': '1995-04-12',
        });
        verifyNever(client.from('profiles'));
      },
    );

    test('fails when Supabase does not return a user', () async {
      final client = MockSupabaseClient();
      final auth = _FakeGoTrueClient();
      when(client.auth).thenReturn(auth);
      final repository = Authrepo(supabaseClient: client);

      final result = await repository.signUp(
        'new@ontrain.test',
        'secret123',
        UserRole.client,
        'Nguyễn Văn A',
        DateTime(1995, 4, 12),
      );

      expect(result.isError, isTrue);
      expect(result.error!.message, 'Failed to sign up');
      verifyNever(client.from('profiles'));
    });
  });

  group('Authrepo.oauthRedirectUrl', () {
    test('uses the deep link registered in the mobile manifests', () {
      expect(Authrepo.oauthRedirectUrl, 'com.gsb.ontrain://login-callback');
      final uri = Uri.parse(Authrepo.oauthRedirectUrl);
      expect(uri.scheme, 'com.gsb.ontrain');
      expect(uri.host, 'login-callback');
    });
  });
}
