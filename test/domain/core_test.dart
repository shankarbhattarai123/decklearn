import 'package:decklearn/core/clock.dart';
import 'package:decklearn/core/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('clock utilities', () {
    test('startOfDay strips time components', () {
      final dt = DateTime(2026, 12, 21, 14, 35, 42, 999);
      expect(startOfDay(dt), DateTime(2026, 12, 21));
    });
  });

  group('Result', () {
    test('Success exposes value and flags', () {
      const Result<int, String> res = Success(42);
      expect(res.isSuccess, isTrue);
      expect(res.isFailure, isFalse);
      expect((res as Success<int, String>).value, 42);
    });

    test('Failure exposes error and flags', () {
      const Result<int, String> res = Failure('boom');
      expect(res.isSuccess, isFalse);
      expect(res.isFailure, isTrue);
      expect((res as Failure<int, String>).error, 'boom');
    });
  });
}
