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
}) {
  return {
    'id': 'user-1',
    'email': 'hung.nguyen@ontrain.vn',
    'full_name': fullName,
    'phone': phone,
    'date_of_birth': dateOfBirth,
    'role': 'client',
    'timezone': 'Asia/Ho_Chi_Minh',
    'locale': 'vi',
    'is_verified': true,
    'created_at': '2026-01-01T00:00:00.000Z',
    'updated_at': '2026-01-02T00:00:00.000Z',
  };
}

void main() {
  group('Authrepo.updateProfile', () {
    test(
      'updates the user row with trimmed phone and ISO date of birth',
      () async {
        final built = _buildRepository([
          _profileRow(
            fullName: 'Trần Minh',
            phone: '+84 901 234 567',
            dateOfBirth: '1995-04-12',
          ),
        ]);

        final result = await built.repository.updateProfile(
          userId: 'user-1',
          fullName: '  Trần Minh  ',
          phone: '  +84 901 234 567  ',
          dateOfBirth: DateTime(1995, 4, 12),
        );

        expect(result.isSuccess, isTrue);
        expect(result.data!.fullName, 'Trần Minh');
        expect(result.data!.phone, '+84 901 234 567');
        expect(result.data!.dateOfBirth, DateTime(1995, 4, 12));
        expect(built.query.updatedRows, [
          {
            'full_name': 'Trần Minh',
            'phone': '+84 901 234 567',
            'date_of_birth': '1995-04-12',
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
        {'full_name': 'Nguyễn Văn Hưng', 'phone': null, 'date_of_birth': null},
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
