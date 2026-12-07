import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';

void main() {
  group('Result', () {
    test('success with a payload is a success', () {
      final result = Result<int>.success(42);

      expect(result.isSuccess, isTrue);
      expect(result.isError, isFalse);
      expect(result.data, 42);
      expect(result.error, isNull);
    });

    test('void success carries a null payload but is not an error', () {
      // Regression: repositories return Result.success(null) for writes such
      // as markAsRead/updateBooking/submitReview. This used to report failure.
      final result = Result<void>.success(null);

      expect(result.isSuccess, isTrue);
      expect(result.isError, isFalse);
      expect(result.error, isNull);
    });

    test('nullable lookup success ("no row") is a success', () {
      final result = Result<String?>.success(null);

      expect(result.isSuccess, isTrue);
      expect(result.isError, isFalse);
    });

    test('failure is an error without a payload', () {
      final result = Result<int>.failure(
        RepoError(message: 'network down', code: 500),
      );

      expect(result.isSuccess, isFalse);
      expect(result.isError, isTrue);
      expect(result.data, isNull);
      expect(result.error?.message, 'network down');
      expect(result.error?.code, 500);
    });

    test('a result constructed without an error is a success', () {
      final result = Result<int>();

      expect(result.isSuccess, isTrue);
      expect(result.isError, isFalse);
    });

    test('isError never disagrees with isSuccess', () {
      final results = <Result<void>>[
        Result.success(null),
        Result.failure(RepoError(message: 'boom', code: 1)),
      ];

      for (final result in results) {
        expect(result.isSuccess, isNot(result.isError));
      }
    });
  });
}
