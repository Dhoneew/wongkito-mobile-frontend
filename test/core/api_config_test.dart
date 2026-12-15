import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/core/config/api_config.dart';

void main() {
  group('ApiConfig', () {
    test('default memakai base URL Android Emulator', () {
      final config = ApiConfig();
      expect(config.baseUrl, 'http://10.0.2.2:4000');
      expect(config.requestTimeout, ApiConfig.defaultTimeout);
    });

    test('fromEnvironment fallback ke emulator bila API_BASE_URL kosong', () {
      // Test dijalankan tanpa --dart-define, jadi harus fallback.
      expect(ApiConfig.fromEnvironment().baseUrl, ApiConfig.androidEmulatorBaseUrl);
    });

    test('base URL kustom dinormalisasi (trim + hapus trailing slash)', () {
      final config = ApiConfig(baseUrl: '  https://api.example.test/// ');
      expect(config.baseUrl, 'https://api.example.test');
    });

    test('string kosong fallback ke default emulator', () {
      expect(ApiConfig(baseUrl: '   ').baseUrl, ApiConfig.androidEmulatorBaseUrl);
    });

    test('base URL tidak valid ditolak', () {
      expect(() => ApiConfig(baseUrl: 'ftp://host'), throwsArgumentError);
      expect(() => ApiConfig(baseUrl: 'bukan-url'), throwsArgumentError);
    });

    test('resolve menggabungkan path dan query, mengabaikan nilai null', () {
      final config = ApiConfig(baseUrl: 'http://10.0.2.2:4000/');
      expect(
        config.resolve('api/customer/menu').toString(),
        'http://10.0.2.2:4000/api/customer/menu',
      );
      final uri = config.resolve('/api/customer/orders', {
        'page': 2,
        'status': null,
      });
      expect(uri.path, '/api/customer/orders');
      expect(uri.queryParameters, {'page': '2'});
    });

    test('timeout dapat dikonfigurasi', () {
      final config = ApiConfig(requestTimeout: const Duration(seconds: 3));
      expect(config.requestTimeout, const Duration(seconds: 3));
    });
  });
}
