import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/core/network/api_exception.dart';
import 'package:mobile_user/core/network/json_parser.dart';

void main() {
  group('JsonParser', () {
    test('decode JSON valid', () {
      expect(JsonParser.decode('{"a":1}'), {'a': 1});
      expect(JsonParser.decode('[1,2]'), [1, 2]);
    });

    test('decode body kosong -> null', () {
      expect(JsonParser.decode('   '), isNull);
    });

    test('decode JSON rusak -> ApiException parsing', () {
      expect(
        () => JsonParser.decode('{"a":'),
        throwsA(isA<ApiException>()
            .having((e) => e.type, 'type', ApiErrorType.parsing)),
      );
    });

    test('asMap / asList memvalidasi bentuk', () {
      expect(JsonParser.asMap({'a': 1}), {'a': 1});
      expect(JsonParser.asList([1]), [1]);
      expect(() => JsonParser.asMap([1]), throwsA(isA<ApiException>()));
      expect(() => JsonParser.asList({'a': 1}), throwsA(isA<ApiException>()));
      expect(() => JsonParser.asMap(null), throwsA(isA<ApiException>()));
    });

    test('extractErrorMessage membaca field error', () {
      expect(JsonParser.extractErrorMessage('{"error":"Gagal"}'), 'Gagal');
      expect(JsonParser.extractErrorMessage('{"message":"Pesan"}'), 'Pesan');
      expect(JsonParser.extractErrorMessage('{"error":""}'), isNull);
      expect(JsonParser.extractErrorMessage('bukan json'), isNull);
      expect(JsonParser.extractErrorMessage(''), isNull);
    });
  });

  group('ApiException', () {
    test('factory dan flag', () {
      expect(ApiException.timeout().isTimeout, isTrue);
      expect(ApiException.network().isNetworkError, isTrue);
      expect(ApiException.parsing().type, ApiErrorType.parsing);
      expect(
        const ApiException(
                type: ApiErrorType.http, message: 'x', statusCode: 502)
            .isServerError,
        isTrue,
      );
    });

    test('pesan default per status', () {
      for (final code in [400, 401, 403, 404, 409, 423, 429, 500, 502, 503]) {
        expect(ApiException.defaultMessageForStatus(code), isNotEmpty);
      }
      expect(ApiException.defaultMessageForStatus(418), contains('418'));
    });
  });
}
