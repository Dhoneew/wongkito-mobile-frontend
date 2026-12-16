import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/core/network/app_services.dart';
import 'package:mobile_user/data/order_store.dart';
import 'package:mobile_user/features/menu/models/menu.dart';
import 'package:mobile_user/features/menu/repositories/menu_repository.dart';
import 'package:mobile_user/features/menu/views/menu_detail_screen.dart';
import 'package:mobile_user/features/menu/views/menu_screen.dart';
import 'package:mobile_user/features/orders/models/cart_item.dart';

import '../core/mock_backend.dart';

void main() {
  late int liveStock;

  Map<String, dynamic> kopiArenJson() => {
    'id': 'm-kopi-aren',
    'name': 'Kopi Susu Wong Kito Aren',
    'category': 'kopi',
    'price': 18000,
    'description': 'Kopi susu gula aren khas Wong Kito.',
    'image': '',
    'isAvailable': true,
    'stock': liveStock,
    'popular': true,
  };

  MenuRepository createSyncRepo() {
    final mock = MockBackendHelper.createClient((req) async {
      if (req.url.path == '/api/customer/menus' && req.method == 'GET') {
        return MockBackendHelper.jsonResponse({
          'menu': [kopiArenJson()],
        });
      }
      if (req.url.path == '/api/customer/menus/m-kopi-aren' &&
          req.method == 'GET') {
        return MockBackendHelper.jsonResponse({'item': kopiArenJson()});
      }
      if (req.url.path == '/api/customer/categories' && req.method == 'GET') {
        return MockBackendHelper.jsonResponse({
          'categories': [
            {'id': 'kopi', 'label': 'Kopi', 'count': 1},
          ],
        });
      }
      return MockBackendHelper.jsonResponse({'error': 'not found'},
          statusCode: 404);
    });
    AppServices.configure(
      apiClient: mock.client,
      tokenStorage: mock.tokenStorage,
    );
    return MenuRepository(apiClient: mock.client);
  }

  setUp(() {
    liveStock = 20;
    OrderStore.instance.viewModel.reset();
  });

  tearDown(() {
    OrderStore.instance.viewModel.reset();
    AppServices.reset();
  });

  testWidgets(
    'MenuScreen menampilkan pembaruan stok 20 -> 100 -> 50 -> 0 -> 100 saat refresh',
    (tester) async {
      final repo = createSyncRepo();

      await tester.pumpWidget(
        MaterialApp(home: MenuScreen(repository: repo)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kopi Susu Wong Kito Aren'), findsOneWidget);
      expect(find.text('Tersedia · stok 20'), findsOneWidget);

      // TEST 2: Admin ubah stok menjadi 100 -> refresh mobile
      liveStock = 100;
      await tester.drag(find.byType(ListView).last, const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(find.text('Tersedia · stok 100'), findsOneWidget);

      // TEST 3: Admin ubah stok menjadi 50 -> refresh mobile
      liveStock = 50;
      await tester.drag(find.byType(ListView).last, const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(find.text('Tersedia · stok 50'), findsOneWidget);

      // TEST 4: Admin ubah stok menjadi 0 -> stok habis & tombol dinonaktifkan
      liveStock = 0;
      await tester.drag(find.byType(ListView).last, const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(find.text('Stok Habis'), findsOneWidget);
      expect(find.text('Stok habis'), findsOneWidget);
      final habisButton = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Habis'),
      );
      expect(habisButton.onPressed, isNull);

      // TEST 5: Admin ubah stok menjadi 100 lagi -> tersedia kembali
      liveStock = 100;
      await tester.drag(find.byType(ListView).last, const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(find.text('Tersedia · stok 100'), findsOneWidget);
      final addButton = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, '+ Tambah'),
      );
      expect(addButton.onPressed, isNotNull);
    },
  );

  testWidgets(
    'MenuDetailScreen menyegarkan stok live dan menolak pemesanan saat stok 0',
    (tester) async {
      createSyncRepo();
      liveStock = 0;

      // Misalkan caller masih mengirim stok lama (20) dari state sebelumnya.
      await tester.pumpWidget(
        const MaterialApp(
          home: MenuDetailScreen(
            menuItemId: 'm-kopi-aren',
            menuName: 'Kopi Susu Wong Kito Aren',
            menuPrice: 'Rp18.000',
            menuImage: '',
            stock: 20,
            isAvailable: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Harus langsung memperbarui ke stok 0 dari GET /api/customer/menus/:id.
      expect(find.text('STOK HABIS'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.widgetWithText(ElevatedButton, 'Stok Habis'),
        300,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();
      final cta = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Stok Habis'),
      );
      expect(cta.onPressed, isNull);
    },
  );

  test('Validasi stok keranjang mendeteksi stok habis sebelum checkout', () async {
    final repo = createSyncRepo();
    final orderVm = OrderStore.instance.viewModel;

    orderVm.addItem(
      CartItem(
        menuItemId: 'm-kopi-aren',
        maxStock: 20,
        menuName: 'Kopi Susu Wong Kito Aren',
        menuImage: '',
        price: 18000,
        sugarLevel: 'Normal (100%)',
        extraShot: false,
        temperature: 'Ice (Dingin)',
        quantity: 2,
      ),
    );

    // Stok diubah menjadi 0 di server
    liveStock = 0;
    final errEmpty = await orderVm.refreshAndValidateCartStock(
      menuRepository: repo,
    );
    expect(errEmpty, contains('sedang habis'));

    // Stok diubah menjadi 100 lagi -> validasi lolos
    liveStock = 100;
    final errOk = await orderVm.refreshAndValidateCartStock(
      menuRepository: repo,
    );
    expect(errOk, isNull);
    expect(orderVm.cart.first.maxStock, 100);
    expect(Menu.fromJson(kopiArenJson()).stock, 100);
  });
}
