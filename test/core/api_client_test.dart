import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile_user/core/config/api_config.dart';
import 'package:mobile_user/core/network/api_client.dart';
import 'package:mobile_user/core/network/api_exception.dart';
import 'package:mobile_user/core/storage/token_storage.dart';

import 'fakes.dart';

void main() {
  late InMemorySecureStore store;
  late TokenStorage tokenStorage;
  final config = ApiConfig(
    baseUrl: 'http://10.0.2.2:4000',
    requestTimeout: const Duration(milliseconds: 100),
  );

  ApiClient buildClient(MockClientHandler handler) => ApiClient(
        config: config,
        tokenStorage: tokenStorage,
        httpClient: MockClient(handler),
      );

  http.Response json(Object body, int status, {Map<String, String>? headers}) =>
      http.Response(jsonEncode(body), status,
          headers: {'content-type': 'application/json', ...?headers});

  setUp(() {
    store = InMemorySecureStore();
    tokenStorage = TokenStorage(store: store);
  });

  group('Authorization header', () {
    test('mengirim Bearer token customer bila tersedia', () async {
      await tokenStorage.saveAccessToken('cust-token');
      late http.Request captured;
      final client = buildClient((req) async {
        captured = req;
        return json({'ok': true}, 200);
      });

      await client.get('/api/customer/profile');

      expect(captured.headers['Authorization'], 'Bearer cust-token');
      expect(captured.headers['Accept'], 'application/json');
      expect(captured.url.toString(),
          'http://10.0.2.2:4000/api/customer/profile');
    });

    test('tidak mengirim Authorization bila token belum ada', () async {
      late http.Request captured;
      final client = buildClient((req) async {
        captured = req;
        return json({'ok': true}, 200);
      });

      await client.get('/api/customer/menu');
      expect(captured.headers.containsKey('Authorization'), isFalse);
    });

    test('authenticated:false tidak mengirim token walau tersimpan', () async {
      await tokenStorage.saveAccessToken('cust-token');
      late http.Request captured;
      final client = buildClient((req) async {
        captured = req;
        return json({'ok': true}, 200);
      });

      await client.post('/api/auth/customer/login',
          body: {'email': 'a@b.c'}, authenticated: false);
      expect(captured.headers.containsKey('Authorization'), isFalse);
    });

    test('header Cookie/Authorization kustom diabaikan (tidak campur staff session)',
        () async {
      await tokenStorage.saveAccessToken('cust-token');
      late http.Request captured;
      final client = buildClient((req) async {
        captured = req;
        return json({'ok': true}, 200);
      });

      await client.get('/api/customer/orders', headers: {
        'Cookie': 'wk_session=staff',
        'authorization': 'Bearer other',
        'Idempotency-Key': 'k-1',
      });

      expect(captured.headers.keys.map((k) => k.toLowerCase()),
          isNot(contains('cookie')));
      expect(captured.headers['Authorization'], 'Bearer cust-token');
      expect(captured.headers['Idempotency-Key'], 'k-1');
    });
  });

  group('Request & JSON parsing', () {
    test('POST mengirim body JSON dan mem-parse respons object', () async {
      late http.Request captured;
      final client = buildClient((req) async {
        captured = req;
        return json({'id': 7, 'name': 'Kopi'}, 201);
      });

      final result = await client.post('/api/customer/orders',
          body: {'items': [1, 2]});

      expect(captured.method, 'POST');
      expect(captured.headers['Content-Type'], contains('application/json'));
      expect(jsonDecode(captured.body), {'items': [1, 2]});
      expect(result, {'id': 7, 'name': 'Kopi'});
    });

    test('getList mem-parse array dan query parameter', () async {
      late http.Request captured;
      final client = buildClient((req) async {
        captured = req;
        return json([
          {'id': 1}
        ], 200);
      });

      final list = await client.getList('/api/customer/menu',
          query: {'category': 'kopi'}, authenticated: false);
      expect(list, [
        {'id': 1}
      ]);
      expect(captured.url.queryParameters, {'category': 'kopi'});
    });

    test('204 / body kosong menghasilkan null', () async {
      final client = buildClient((_) async => http.Response('', 204));
      expect(await client.delete('/api/customer/addresses/1'), isNull);
    });

    test('body 200 bukan JSON -> ApiException parsing', () async {
      final client =
          buildClient((_) async => http.Response('<html>oops</html>', 200));
      await expectLater(
        client.get('/api/customer/menu'),
        throwsA(isA<ApiException>()
            .having((e) => e.type, 'type', ApiErrorType.parsing)),
      );
    });

    test('getMap menolak respons array', () async {
      final client = buildClient((_) async => json([1, 2], 200));
      await expectLater(
        client.getMap('/api/customer/profile'),
        throwsA(isA<ApiException>()
            .having((e) => e.type, 'type', ApiErrorType.parsing)),
      );
    });

    test('mendukung karakter UTF-8', () async {
      final client = buildClient((_) async => http.Response.bytes(
            utf8.encode(jsonEncode({'name': 'Es Teh – Jumbo ☕'})),
            200,
            headers: {'content-type': 'application/json'},
          ));
      expect(await client.getMap('/x'), {'name': 'Es Teh – Jumbo ☕'});
    });
  });

  group('HTTP error handling', () {
    Future<ApiException> capture(http.Response response) async {
      final client = buildClient((_) async => response);
      try {
        await client.get('/api/customer/orders');
      } on ApiException catch (e) {
        return e;
      }
      fail('ApiException tidak dilempar');
    }

    test('memakai pesan { error } dari backend', () async {
      final e = await capture(json({'error': 'Stok tidak cukup'}, 409));
      expect(e.type, ApiErrorType.http);
      expect(e.statusCode, 409);
      expect(e.isConflict, isTrue);
      expect(e.message, 'Stok tidak cukup');
    });

    test('401 tanpa body memakai pesan default', () async {
      final e = await capture(http.Response('', 401));
      expect(e.isUnauthorized, isTrue);
      expect(e.message, ApiException.defaultMessageForStatus(401));
    });

    test('400 dan 404 terpetakan', () async {
      expect((await capture(json({'error': 'Invalid'}, 400))).statusCode, 400);
      expect((await capture(http.Response('', 404))).isNotFound, isTrue);
    });

    test('429 membaca header Retry-After', () async {
      final e = await capture(json({'error': 'Terlalu banyak percobaan'}, 429,
          headers: {'retry-after': '30'}));
      expect(e.isRateLimited, isTrue);
      expect(e.retryAfterSeconds, 30);
      expect(e.message, 'Terlalu banyak percobaan');
    });

    test('423 akun terkunci dengan Retry-After', () async {
      final e = await capture(
          json({'error': 'Akun terkunci'}, 423, headers: {'retry-after': '900'}));
      expect(e.isLocked, isTrue);
      expect(e.retryAfterSeconds, 900);
    });

    test('503 dengan body non-JSON memakai pesan default server', () async {
      final e = await capture(http.Response('Service Unavailable', 503));
      expect(e.isServerError, isTrue);
      expect(e.message, ApiException.defaultMessageForStatus(503));
      expect(e.retryAfterSeconds, isNull);
    });

    test('pesan error tidak memuat token', () async {
      await tokenStorage.saveAccessToken('secret-token-xyz');
      final e = await capture(json({'error': 'Unauthorized'}, 401));
      expect(e.toString(), isNot(contains('secret-token-xyz')));
    });
  });

  group('Timeout & network error', () {
    test('request melebihi timeout -> ApiException timeout', () async {
      final client = buildClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        return json({'ok': true}, 200);
      });
      await expectLater(
        client.get('/api/customer/menu'),
        throwsA(isA<ApiException>().having((e) => e.isTimeout, 'isTimeout', true)),
      );
    });

    test('ClientException -> ApiException network', () async {
      final client =
          buildClient((_) async => throw http.ClientException('refused'));
      await expectLater(
        client.get('/api/customer/menu'),
        throwsA(isA<ApiException>()
            .having((e) => e.isNetworkError, 'isNetworkError', true)),
      );
    });
  });
}
