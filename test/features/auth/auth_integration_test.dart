import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_user/features/auth/models/auth_models.dart';
import 'package:mobile_user/features/auth/repositories/auth_repository.dart';
import 'package:mobile_user/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:mobile_user/features/auth/views/login_page.dart';

import '../../core/mock_backend.dart';

void main() {
  group('AuthValidators (aturan backend)', () {
    test('validasi password mengikuti aturan backend', () {
      expect(AuthValidators.validateStrongPassword(''), isNotNull);
      expect(AuthValidators.validateStrongPassword('Short1!'), isNotNull);
      expect(AuthValidators.validateStrongPassword('lowercase1!'), isNotNull);
      expect(AuthValidators.validateStrongPassword('UPPERCASE1!'), isNotNull);
      expect(AuthValidators.validateStrongPassword('NoDigits!!'), isNotNull);
      expect(AuthValidators.validateStrongPassword('NoSymbol123'), isNotNull);
      expect(AuthValidators.validateStrongPassword('Has Space1!'), isNotNull);
      expect(AuthValidators.validateStrongPassword('KopiWkm#2026'), isNull);
    });

    test('validasi nomor telepon mengikuti aturan backend', () {
      expect(AuthValidators.validatePhone('', required: false), isNull);
      expect(AuthValidators.validatePhone('', required: true), isNotNull);
      expect(AuthValidators.validatePhone('0812345'), isNotNull); // < 9 digit
      expect(AuthValidators.validatePhone('0812-abc-7890'), isNotNull);
      expect(AuthValidators.validatePhone('0812-7890-5544'), isNull);
      expect(AuthValidators.validatePhone('+62 812 7890 5544'), isNull);
    });

    test('validasi OTP 6 digit angka', () {
      expect(AuthValidators.validateOtp(''), isNotNull);
      expect(AuthValidators.validateOtp('12345'), isNotNull);
      expect(AuthValidators.validateOtp('12a456'), isNotNull);
      expect(AuthValidators.validateOtp('654321'), isNull);
    });
  });

  group('AuthRepository & AuthViewModel (backend integration)', () {
    test('register sukses menyimpan Bearer token dan user', () async {
      Map<String, dynamic>? sentBody;
      final mock = MockBackendHelper.createClient((req) async {
        expect(req.url.path, '/api/customer/auth/register');
        expect(req.headers.containsKey('Authorization'), isFalse);
        sentBody = jsonDecode(req.body) as Map<String, dynamic>;
        return MockBackendHelper.jsonResponse(
          {
            'token': 'tok-reg-123',
            'expiresAt': '2026-10-28T08:00:00.000Z',
            'user': MockBackendHelper.sampleUserJson(),
          },
          statusCode: 201,
        );
      });

      final repo = AuthRepository.custom(
        apiClient: mock.client,
        tokenStorage: mock.tokenStorage,
      );
      final vm = AuthViewModel(repo);

      final ok = await vm.register(
        name: 'Budi Santoso',
        username: 'budisantoso',
        email: 'budi@wkm.id',
        phone: '081234567890',
        password: 'KopiWkm#2026',
      );

      expect(ok, isTrue);
      expect(sentBody?['username'], 'budisantoso');
      expect(sentBody?['phone'], '081234567890');
      expect(await mock.tokenStorage.readAccessToken(), 'tok-reg-123');
      expect(vm.currentUser?.email, 'budi@wkm.id');
    });

    test('register gagal 409 menampilkan pesan backend', () async {
      final mock = MockBackendHelper.createClient(
        (_) async => MockBackendHelper.jsonResponse(
          {'error': 'Email sudah terdaftar.'},
          statusCode: 409,
        ),
      );
      final vm = AuthViewModel(
        AuthRepository.custom(
          apiClient: mock.client,
          tokenStorage: mock.tokenStorage,
        ),
      );

      final ok = await vm.register(
        username: 'budisantoso',
        email: 'budi@wkm.id',
        password: 'KopiWkm#2026',
      );

      expect(ok, isFalse);
      expect(vm.errorMessage, 'Email sudah terdaftar.');
      expect(await mock.tokenStorage.hasAccessToken(), isFalse);
    });

    test('login sukses menyimpan token dan tidak memakai cookie staff',
        () async {
      late http.Request captured;
      final mock = MockBackendHelper.createClient((req) async {
        captured = req;
        return MockBackendHelper.jsonResponse({
          'token': 'tok-login-999',
          'expiresAt': '2026-10-28T08:00:00.000Z',
          'user': MockBackendHelper.sampleUserJson(),
        });
      });

      final vm = AuthViewModel(
        AuthRepository.custom(
          apiClient: mock.client,
          tokenStorage: mock.tokenStorage,
        ),
      );

      final ok = await vm.login(
        identifier: 'budisantoso',
        password: 'KopiWkm#2026',
      );

      expect(ok, isTrue);
      expect(captured.url.path, '/api/customer/auth/login');
      expect(captured.headers.containsKey('Cookie'), isFalse);
      expect(await mock.tokenStorage.readAccessToken(), 'tok-login-999');
    });

    test('login gagal 401, 429, dan network error ditangani', () async {
      for (final status in [401, 429]) {
        final mock = MockBackendHelper.createClient(
          (_) async => MockBackendHelper.jsonResponse(
            {'error': 'Err $status'},
            statusCode: status,
            headers: status == 429 ? {'retry-after': '30'} : null,
          ),
        );
        final vm = AuthViewModel(
          AuthRepository.custom(
            apiClient: mock.client,
            tokenStorage: mock.tokenStorage,
          ),
        );

        final ok = await vm.login(identifier: 'a@b.c', password: 'pw');
        expect(ok, isFalse);
        expect(vm.errorMessage, 'Err $status');
      }

      final netMock = MockBackendHelper.createClient(
        (_) async => throw http.ClientException('offline'),
      );
      final netVm = AuthViewModel(
        AuthRepository.custom(
          apiClient: netMock.client,
          tokenStorage: netMock.tokenStorage,
        ),
      );
      expect(await netVm.login(identifier: 'a@b.c', password: 'pw'), isFalse);
      expect(netVm.errorMessage, isNotEmpty);
    });

    test('restoreSession memakai Bearer token dan hapus token saat 401',
        () async {
      var shouldExpire = false;
      final mock = MockBackendHelper.createClient((req) async {
        expect(req.url.path, '/api/customer/me');
        expect(req.headers['Authorization'], 'Bearer saved-tok');
        if (shouldExpire) {
          return MockBackendHelper.jsonResponse(
            {'error': 'Sesi berakhir'},
            statusCode: 401,
          );
        }
        return MockBackendHelper.jsonResponse({
          'user': MockBackendHelper.sampleUserJson(),
        });
      });

      await mock.tokenStorage.saveAccessToken('saved-tok');
      final repo = AuthRepository.custom(
        apiClient: mock.client,
        tokenStorage: mock.tokenStorage,
      );
      final vm = AuthViewModel(repo);

      expect(await vm.restoreSession(), isTrue);
      expect(vm.currentUser?.username, 'budisantoso');

      shouldExpire = true;
      expect(await vm.restoreSession(), isFalse);
      expect(await mock.tokenStorage.hasAccessToken(), isFalse);
    });

    test('logout memanggil /api/customer/auth/logout dan menghapus token lokal',
        () async {
      var logoutCalled = false;
      final mock = MockBackendHelper.createClient((req) async {
        if (req.url.path == '/api/customer/auth/logout') {
          logoutCalled = true;
          expect(req.headers['Authorization'], 'Bearer active-tok');
          return http.Response('', 204);
        }
        return MockBackendHelper.jsonResponse({}, statusCode: 404);
      });

      await mock.tokenStorage.saveAccessToken('active-tok');
      final vm = AuthViewModel(
        AuthRepository.custom(
          apiClient: mock.client,
          tokenStorage: mock.tokenStorage,
        ),
      );

      await vm.logout();
      expect(logoutCalled, isTrue);
      expect(await mock.tokenStorage.hasAccessToken(), isFalse);
      expect(vm.currentUser, isNull);
    });

    test('forgot password dan reset password dengan OTP 6 digit', () async {
      final mock = MockBackendHelper.createClient((req) async {
        if (req.url.path == '/api/customer/auth/forgot-password') {
          return MockBackendHelper.jsonResponse({
            'message': 'Jika email terdaftar, kode OTP reset password telah dikirim.',
            'devOtp': '482910',
            'expiresInMinutes': 10,
          });
        }
        if (req.url.path == '/api/customer/auth/reset-password') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['otpCode'], '482910');
          return MockBackendHelper.jsonResponse({
            'message': 'Password berhasil diperbarui. Silakan login kembali.',
          });
        }
        return MockBackendHelper.jsonResponse({'error': 'not found'},
            statusCode: 404);
      });

      final vm = AuthViewModel(
        AuthRepository.custom(
          apiClient: mock.client,
          tokenStorage: mock.tokenStorage,
        ),
      );

      expect(await vm.requestPasswordResetOtp('budi@wkm.id'), isTrue);
      expect(vm.devOtp, '482910');

      expect(
        await vm.resetPassword(
          email: 'budi@wkm.id',
          otpCode: '482910',
          newPassword: 'NewStrong!2026',
        ),
        isTrue,
      );
      expect(vm.successMessage, contains('berhasil'));
    });
  });

  group('LoginPage UI state', () {
    testWidgets('menampilkan error dari backend saat login 401', (tester) async {
      final mock = MockBackendHelper.createClient(
        (_) async => MockBackendHelper.jsonResponse(
          {'error': 'Email/username atau password salah.'},
          statusCode: 401,
        ),
      );
      final repo = AuthRepository.custom(
        apiClient: mock.client,
        tokenStorage: mock.tokenStorage,
      );

      await tester.pumpWidget(MaterialApp(home: LoginPage(repository: repo)));

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'budi@wkm.id');
      await tester.enterText(fields.at(1), 'SalahPass1!');
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(
        find.text('Email/username atau password salah.'),
        findsOneWidget,
      );
    });
  });
}
