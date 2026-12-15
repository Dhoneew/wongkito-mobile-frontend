import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_user/features/address/models/address.dart';
import 'package:mobile_user/features/address/repositories/address_repository.dart';
import 'package:mobile_user/features/address/viewmodels/address_viewmodel.dart';
import 'package:mobile_user/features/auth/repositories/auth_repository.dart';
import 'package:mobile_user/features/notification/repositories/notification_repository.dart';
import 'package:mobile_user/features/profile/repositories/profile_repository.dart';
import 'package:mobile_user/features/profile/viewmodels/profile_viewmodel.dart';

import '../../core/mock_backend.dart';

void main() {
  group('Stage 6: Profile & Address API', () {
    test('ProfileViewModel memuat dan memperbarui profil ke backend', () async {
      var passwordChanged = false;
      final mock = MockBackendHelper.createClient((req) async {
        if (req.url.path == '/api/customer/me' && req.method == 'GET') {
          return MockBackendHelper.jsonResponse({
            'user': MockBackendHelper.sampleUserJson(),
          });
        }
        if (req.url.path == '/api/customer/me' && req.method == 'PATCH') {
          return MockBackendHelper.jsonResponse({
            'user': MockBackendHelper.sampleUserJson(
              name: 'Budi Updated',
              phone: '081299998888',
            ),
          });
        }
        if (req.url.path == '/api/customer/auth/password') {
          passwordChanged = true;
          return http.Response('', 204);
        }
        return MockBackendHelper.jsonResponse({'error': 'not found'},
            statusCode: 404);
      });

      final authRepo = AuthRepository.custom(
        apiClient: mock.client,
        tokenStorage: mock.tokenStorage,
      );
      final profileVm = ProfileViewModel(
        ProfileRepository.custom(authRepository: authRepo),
      );

      await profileVm.fetchProfile();
      expect(profileVm.profile?.name, 'Budi Santoso');

      final err = await profileVm.saveProfileRemote(
        name: 'Budi Updated',
        username: 'budisantoso',
        email: 'budi@wkm.id',
        phone: '081299998888',
        currentPassword: 'OldPass!123',
        newPassword: 'NewPass!2026',
        confirmPassword: 'NewPass!2026',
      );

      expect(err, isNull);
      expect(profileVm.profile?.name, 'Budi Updated');
      expect(profileVm.profile?.phone, '081299998888');
      expect(passwordChanged, isTrue);
    });

    test('AddressViewModel menjalankan CRUD dan set primary ke backend',
        () async {
      final mock = MockBackendHelper.createClient((req) async {
        if (req.url.path == '/api/customer/addresses' && req.method == 'GET') {
          return MockBackendHelper.jsonResponse({
            'addresses': [MockBackendHelper.sampleAddressJson()],
          });
        }
        if (req.url.path == '/api/customer/addresses' && req.method == 'POST') {
          return MockBackendHelper.jsonResponse(
            {
              'address': MockBackendHelper.sampleAddressJson(
                id: 'addr-2',
                label: 'Kantor',
                isPrimary: false,
              ),
            },
            statusCode: 201,
          );
        }
        if (req.url.path == '/api/customer/addresses/addr-2' &&
            req.method == 'PUT') {
          return MockBackendHelper.jsonResponse({
            'address': MockBackendHelper.sampleAddressJson(
              id: 'addr-2',
              label: 'Kantor Baru',
              isPrimary: false,
            ),
          });
        }
        if (req.url.path == '/api/customer/addresses/addr-2/primary' &&
            req.method == 'PATCH') {
          return MockBackendHelper.jsonResponse({
            'address': MockBackendHelper.sampleAddressJson(
              id: 'addr-2',
              label: 'Kantor Baru',
              isPrimary: true,
            ),
          });
        }
        if (req.url.path == '/api/customer/addresses/addr-1' &&
            req.method == 'DELETE') {
          return http.Response('', 204);
        }
        return MockBackendHelper.jsonResponse({'error': 'not found'},
            statusCode: 404);
      });

      final vm = AddressViewModel(AddressRepository(apiClient: mock.client));
      await vm.loadAddresses();
      expect(vm.addresses, hasLength(1));

      expect(
        await vm.addAddress(
          const Address(
            id: '',
            recipientName: 'Budi Santoso',
            phoneNumber: '081234567890',
            fullAddress: 'Jl. Soekarno Hatta No. 1',
            label: 'Kantor',
          ),
        ),
        isNull,
      );
      expect(vm.addresses, hasLength(2));

      expect(
        await vm.updateAddress(vm.addresses.first.copyWith(label: 'Kantor Baru')),
        isNull,
      );
      expect(await vm.setPrimaryAddress('addr-2'), isNull);
      expect(vm.addresses.firstWhere((a) => a.id == 'addr-2').isPrimary, isTrue);

      expect(await vm.deleteAddress('addr-1'), isNull);
      expect(vm.addresses, hasLength(1));
    });
  });

  group('Stage 8: Notification (endpoint customer terintegrasi)', () {
    test('menandai endpoint customer tersedia dan tidak membuat notifikasi palsu sebelum fetch',
        () {
      expect(NotificationRepository.isBackendEndpointAvailable, isTrue);
      final repo = NotificationRepository();
      expect(repo.getNotifications(), isEmpty);
    });
  });
}
