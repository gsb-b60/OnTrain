import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../test_utils/fake_supabase.dart';
import '../test_utils/mock_supabase.mocks.dart';

({
  Authrepo repository,
  MockSupabaseClient client,
  FakeSupabaseQueryBuilder query,
  FakePostgrestFilterBuilder<PostgrestList> filter,
})
_buildRepository(List<Map<String, dynamic>> rows, {Object? error}) {
  final client = MockSupabaseClient();
  final filter = error == null
      ? FakePostgrestFilterBuilder<PostgrestList>(rows)
      : FakePostgrestFilterBuilder<PostgrestList>.error(error);
  final query = FakeSupabaseQueryBuilder(filter);
  when(client.from('profiles')).thenAnswer((_) => query);

  return (
    repository: Authrepo(supabaseClient: client),
    client: client,
    query: query,
    filter: filter,
  );
}

Map<String, dynamic> _profileRow({
  String fullName = 'Nguyễn Văn Hưng',
  String? phone = '+84 912 345 678',
  String? dateOfBirth = '1995-04-12',
  String? gender,
}) {
  return {
    'id': 'user-1',
    'email': 'hung.nguyen@ontrain.vn',
    'full_name': fullName,
    'phone': phone,
    'date_of_birth': dateOfBirth,
    'gender': gender,
    'role': 'client',
    'timezone': 'Asia/Ho_Chi_Minh',
    'locale': 'vi',
    'is_verified': true,
    'created_at': '2026-01-01T00:00:00.000Z',
    'updated_at': '2026-01-02T00:00:00.000Z',
  };
}

void main() {
  group('Authrepo.isGoogleAvatarUrl', () {
    test('accepts https Google user content hosts only', () {
      expect(
        Authrepo.isGoogleAvatarUrl(
          'https://lh3.googleusercontent.com/a/ACg8ocTest=s96-c',
        ),
        isTrue,
      );
      expect(
        Authrepo.isGoogleAvatarUrl('https://googleusercontent.com/a/test'),
        isTrue,
      );
      expect(
        Authrepo.isGoogleAvatarUrl('https://evilgoogleusercontent.com/a/test'),
        isFalse,
      );
      expect(
        Authrepo.isGoogleAvatarUrl(
          'http://lh3.googleusercontent.com/a/ACg8ocTest=s96-c',
        ),
        isFalse,
      );
      expect(
        Authrepo.isGoogleAvatarUrl(
          'https://example.supabase.co/storage/v1/object/public/avatars/u/a.jpg',
        ),
        isFalse,
      );
      expect(Authrepo.isGoogleAvatarUrl(null), isFalse);
    });
  });

  group('Authrepo.syncGoogleAvatar', () {
    const googleUrl =
        'https://lh3.googleusercontent.com/a/ACg8ocTestPicture=s96-c';
    const hostedUrl =
        'https://example.supabase.co/storage/v1/object/public/avatars/user-1/google_abc.png';

    test('invokes the sync function and returns the hosted URL', () async {
      final client = MockSupabaseClient();
      final functions = MockFunctionsClient();
      when(client.functions).thenReturn(functions);
      when(functions.invoke(Authrepo.googleAvatarSyncFunction)).thenAnswer(
        (_) async =>
            FunctionResponse(data: {'avatar_url': hostedUrl}, status: 200),
      );
      final repo = Authrepo(supabaseClient: client);

      final result = await repo.syncGoogleAvatar(googleUrl);

      expect(result.isSuccess, isTrue);
      expect(result.data, hostedUrl);
      verify(functions.invoke(Authrepo.googleAvatarSyncFunction)).called(1);
    });

    test('skips non-Google URLs without calling the function', () async {
      final client = MockSupabaseClient();
      final functions = MockFunctionsClient();
      when(client.functions).thenReturn(functions);
      final repo = Authrepo(supabaseClient: client);

      final result = await repo.syncGoogleAvatar(hostedUrl);

      expect(result.isError, isTrue);
      expect(result.error!.message, 'Not a Google avatar URL');
      verifyNever(functions.invoke(Authrepo.googleAvatarSyncFunction));
    });

    test('maps a function failure to a RepoError', () async {
      final client = MockSupabaseClient();
      final functions = MockFunctionsClient();
      when(client.functions).thenReturn(functions);
      when(
        functions.invoke(Authrepo.googleAvatarSyncFunction),
      ).thenThrow(const FunctionException(status: 500, details: 'boom'));
      final repo = Authrepo(supabaseClient: client);

      final result = await repo.syncGoogleAvatar(googleUrl);

      expect(result.isError, isTrue);
      expect(result.error!.message, 'Failed to sync avatar');
    });
  });

  group('Authrepo.updateProfile', () {
    test(
      'updates the user row with trimmed phone and ISO date of birth',
      () async {
        final built = _buildRepository([
          _profileRow(
            fullName: 'Trần Minh',
            phone: '+84 901 234 567',
            dateOfBirth: '1995-04-12',
            gender: 'male',
          ),
        ]);

        final result = await built.repository.updateProfile(
          userId: 'user-1',
          fullName: '  Trần Minh  ',
          phone: '  +84 901 234 567  ',
          dateOfBirth: DateTime(1995, 4, 12),
          gender: 'male',
        );

        expect(result.isSuccess, isTrue);
        expect(result.data!.fullName, 'Trần Minh');
        expect(result.data!.phone, '+84 901 234 567');
        expect(result.data!.dateOfBirth, DateTime(1995, 4, 12));
        expect(result.data!.gender, 'male');
        expect(built.query.updatedRows, [
          {
            'full_name': 'Trần Minh',
            'phone': '+84 901 234 567',
            'date_of_birth': '1995-04-12',
            'gender': 'male',
          },
        ]);
        expect(built.filter.callsTo(#eq), [
          ['id', 'user-1'],
        ]);
      },
    );

    test('stores an empty phone and missing date of birth as null', () async {
      final built = _buildRepository([
        _profileRow(
          fullName: 'Nguyễn Văn Hưng',
          phone: null,
          dateOfBirth: null,
        ),
      ]);

      final result = await built.repository.updateProfile(
        userId: 'user-1',
        fullName: 'Nguyễn Văn Hưng',
        phone: '   ',
        dateOfBirth: null,
      );

      expect(result.isSuccess, isTrue);
      expect(built.query.updatedRows, [
        {
          'full_name': 'Nguyễn Văn Hưng',
          'phone': null,
          'date_of_birth': null,
          'gender': null,
        },
      ]);
    });

    test('maps a PostgREST failure to a RepoError', () async {
      final built = _buildRepository(
        const [],
        error: Exception('permission denied'),
      );

      final result = await built.repository.updateProfile(
        userId: 'user-1',
        fullName: 'Trần Minh',
      );

      expect(result.isError, isTrue);
      expect(result.error!.message, 'Failed to update profile');
    });
  });
}
