import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/features/dashboard/repositories/dashboard_repository.dart';
import 'package:mobile_user/features/dashboard/viewmodels/dashboard_viewmodel.dart';
import 'package:mobile_user/features/menu/models/menu.dart';
import 'package:mobile_user/features/menu/repositories/menu_repository.dart';
import 'package:mobile_user/features/menu/viewmodels/menu_viewmodel.dart';
import 'package:mobile_user/features/search/repositories/search_repository.dart';
import 'package:mobile_user/features/search/viewmodels/search_viewmodel.dart';

import '../../core/mock_backend.dart';

void main() {
  group('Stage 3: Menu, Kategori, Search, dan Promo API', () {
    test('memuat menu, 5 kategori backend, dan promo asli dari API', () async {
      final mock = MockBackendHelper.createClient((req) async {
        if (req.url.path == '/api/customer/menus') {
          return MockBackendHelper.jsonResponse({
            'menu': [
              MockBackendHelper.sampleMenuJson(
                id: 'm1',
                name: 'Kopi Susu',
                category: 'kopi',
                stock: 10,
                popular: true,
              ),
              MockBackendHelper.sampleMenuJson(
                id: 'm2',
                name: 'Es Teh Manis',
                category: 'non-kopi',
                price: 6000,
                stock: 0,
                popular: false,
              ),
              MockBackendHelper.sampleMenuJson(
                id: 'm3',
                name: 'Pisang Keju',
                category: 'cemilan',
                price: 15000,
                stock: 5,
                popular: false,
              ),
              MockBackendHelper.sampleMenuJson(
                id: 'm4',
                name: 'Kopi Wong Kito Special',
                category: 'signature',
                price: 24000,
                stock: 4,
                popular: true,
              ),
            ],
          });
        }
        if (req.url.path == '/api/customer/categories') {
          return MockBackendHelper.jsonResponse({
            'categories': [
              {'id': 'kopi', 'label': 'Kopi', 'count': 1},
              {'id': 'non-kopi', 'label': 'Non-Kopi', 'count': 1},
              {'id': 'makanan', 'label': 'Makanan', 'count': 0},
              {'id': 'cemilan', 'label': 'Cemilan', 'count': 1},
              {'id': 'signature', 'label': 'Signature', 'count': 1},
            ],
          });
        }
        if (req.url.path == '/api/customer/promos') {
          return MockBackendHelper.jsonResponse({
            'promos': [MockBackendHelper.samplePromoJson()],
          });
        }
        return MockBackendHelper.jsonResponse({'error': 'not found'},
            statusCode: 404);
      });

      final menuRepo = MenuRepository(apiClient: mock.client);
      final menuVm = MenuViewModel(menuRepo);
      await menuVm.loadMenus();

      expect(menuVm.isError, isFalse);
      expect(menuVm.menus, hasLength(4));
      expect(
        menuVm.categories,
        ['Semua', 'Kopi', 'Non-Kopi', 'Makanan', 'Cemilan', 'Signature'],
      );
      expect(menuVm.menus[1].canOrder, isFalse); // stock 0

      final dashVm = DashboardViewModel(DashboardRepository(menuRepo));
      await dashVm.loadDashboard();

      expect(dashVm.promos, hasLength(1));
      expect(dashVm.promos.first.title, 'Paket Hemat Kenyang');
      expect(dashVm.promos.first.items, hasLength(2));
      expect(dashVm.popularMenus, hasLength(2));
    });

    test('pencarian mengirim parameter q dan category ke backend', () async {
      Uri? capturedUri;
      final mock = MockBackendHelper.createClient((req) async {
        capturedUri = req.url;
        return MockBackendHelper.jsonResponse({
          'menu': [
            MockBackendHelper.sampleMenuJson(
              id: 'm1',
              name: 'Kopi Aren',
              category: 'kopi',
            ),
          ],
        });
      });

      final searchVm = SearchViewModel(
        SearchRepository(MenuRepository(apiClient: mock.client)),
      );
      searchVm.setCategory('Kopi');
      await searchVm.submitSearch('Aren');

      expect(capturedUri?.path, '/api/customer/menus');
      expect(capturedUri?.queryParameters, {'category': 'kopi', 'q': 'Aren'});
      expect(searchVm.filteredMenus.single.name, 'Kopi Aren');
    });

    test('MenuViewModel menangani error API dengan state isError', () async {
      final mock = MockBackendHelper.createClient(
        (_) async => MockBackendHelper.jsonResponse(
          {'error': 'Server bermasalah'},
          statusCode: 503,
        ),
      );
      final menuVm = MenuViewModel(MenuRepository(apiClient: mock.client));
      await menuVm.loadMenus();

      expect(menuVm.isError, isTrue);
      expect(menuVm.errorMessage, 'Server bermasalah');
      expect(Menu.categoryIdForLabel('Non-Kopi'), 'non-kopi');
      expect(Menu.categoryIdForLabel('Cemilan'), 'cemilan');
      expect(Menu.categoryIdForLabel('Signature'), 'signature');
    });
  });
}
