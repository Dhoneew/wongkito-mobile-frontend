import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile_user/core/config/api_config.dart';
import 'package:mobile_user/core/network/api_client.dart';
import 'package:mobile_user/core/storage/token_storage.dart';
import 'package:mobile_user/features/menu/models/menu.dart';
import 'package:mobile_user/features/menu/models/promo.dart';
import 'package:mobile_user/features/menu/repositories/menu_repository.dart';

import 'fakes.dart';

/// Helper pembuat mock [ApiClient] + fake [TokenStorage] serta fixture JSON
/// yang sesuai kontrak nyata `backend-build`.
class MockBackendHelper {
  MockBackendHelper._();

  static http.Response jsonResponse(
    Object body, {
    int statusCode = 200,
    Map<String, String>? headers,
  }) {
    return http.Response(
      jsonEncode(body),
      statusCode,
      headers: {
        'content-type': 'application/json; charset=utf-8',
        ...?headers,
      },
    );
  }

  static ({ApiClient client, TokenStorage tokenStorage, InMemorySecureStore store})
      createClient(MockClientHandler handler) {
    final store = InMemorySecureStore();
    final tokenStorage = TokenStorage(store: store);
    final client = ApiClient(
      config: ApiConfig(baseUrl: 'http://10.0.2.2:4000'),
      tokenStorage: tokenStorage,
      httpClient: MockClient(handler),
    );
    return (client: client, tokenStorage: tokenStorage, store: store);
  }

  static Map<String, dynamic> sampleUserJson({
    String id = 'cust-1',
    String name = 'Budi Santoso',
    String username = 'budisantoso',
    String email = 'budi@wkm.id',
    String phone = '081234567890',
  }) =>
      {
        'id': id,
        'name': name,
        'username': username,
        'email': email,
        'phone': phone,
        'status': 'Aktif',
        'createdAt': '2026-09-28T08:00:00.000Z',
      };

  static Map<String, dynamic> sampleMenuJson({
    String id = 'menu-1',
    String name = 'Kopi Susu Wong Kito',
    String category = 'kopi',
    int price = 18000,
    String description = 'Kopi robusta + susu kental manis & gula aren',
    String image = 'assets/images/kopi_susu.png',
    bool isAvailable = true,
    int stock = 12,
    bool popular = true,
  }) =>
      {
        'id': id,
        'name': name,
        'category': category,
        'price': price,
        'description': description,
        'image': image,
        'isAvailable': isAvailable,
        'stock': stock,
        'popular': popular,
      };

  static Map<String, dynamic> samplePromoJson({
    String id = 'promo-1',
    String title = 'Paket Hemat Kenyang',
    int promoPrice = 25000,
    int normalPrice = 32000,
  }) =>
      {
        'id': id,
        'title': title,
        'subtitle': 'Ayam Geprek + Es Teh Manis',
        'description': 'Paket hemat harian dari database backend.',
        'image': 'assets/images/ayam_geprek.png',
        'normalPrice': normalPrice,
        'promoPrice': promoPrice,
        'discountAmount': normalPrice - promoPrice,
        'discountPercent': 22,
        'isAvailable': true,
        'startsAt': '2026-09-01T00:00:00.000Z',
        'endsAt': '2026-12-31T23:59:59.000Z',
        'items': [
          {
            'menuItemId': 'menu-2',
            'name': 'Ayam Geprek Sambal Matah',
            'category': 'makanan',
            'normalPrice': 25000,
            'quantity': 1,
            'image': 'assets/images/ayam_geprek.png',
            'isAvailable': true,
            'stock': 10,
            'notes': '',
          },
          {
            'menuItemId': 'menu-3',
            'name': 'Es Teh Manis Jumbo',
            'category': 'non-kopi',
            'normalPrice': 7000,
            'quantity': 1,
            'image': 'assets/images/kopi_susu.png',
            'isAvailable': true,
            'stock': 20,
            'notes': '',
          },
        ],
      };

  static Map<String, dynamic> sampleOrderJson({
    String id = 'ord-1',
    String orderNumber = 'WK-101',
    String status = 'pending',
    String paymentStatus = 'unpaid',
    String orderType = 'dine_in',
    String paymentMethod = 'qris',
    String paymentTxStatus = 'pending',
    int total = 18000,
    String? qrImageUrl = 'https://api.sandbox.midtrans.com/v2/qris/mock/qr-code',
    String? qrString = '00020101021226MOCKQRIS',
    int remainingSeconds = 900,
  }) =>
      {
        'id': id,
        'orderNumber': orderNumber,
        'customerName': 'Budi Santoso',
        'tableNumber': orderType == 'dine_in' ? 'Meja 05' : null,
        'orderType': orderType,
        'items': [
          {
            'menuItem': sampleMenuJson(),
            'quantity': 1,
            'notes': 'Ice (Dingin), Gula: Normal (100%)',
          },
        ],
        'subtotal': total,
        'tax': 0,
        'discount': 0,
        'total': total,
        'paymentMethod': paymentMethod,
        'paymentStatus': paymentStatus,
        'amountPaid': paymentStatus == 'paid' ? total : 0,
        'change': 0,
        'status': status,
        'source': 'mobile',
        'cashierName': paymentMethod == 'qris' ? 'Midtrans QRIS' : 'Menunggu Kasir',
        'notes': 'Es sedikit',
        'createdAt': '2026-09-28T10:15:00.000Z',
        'payment': {
          'id': 'pay-1',
          'method': paymentMethod,
          'provider': paymentMethod == 'qris' ? 'midtrans_sandbox' : 'manual_cash',
          'externalOrderId': 'WKM-$orderNumber-ABC123',
          'providerTxId': paymentMethod == 'qris' ? 'tx-sandbox-1' : null,
          'amount': total,
          'status': paymentTxStatus,
          'qrString': paymentMethod == 'qris' ? qrString : null,
          'qrImageUrl': paymentMethod == 'qris' ? qrImageUrl : null,
          'expiresAt': '2026-09-28T10:30:00.000Z',
          'remainingSeconds': remainingSeconds,
          'paidAt': paymentStatus == 'paid' ? '2026-09-28T10:17:00.000Z' : null,
          'reconciliationStatus': 'none',
        },
      };

  static Map<String, dynamic> sampleAddressJson({
    String id = 'addr-1',
    String label = 'Rumah',
    String recipientName = 'Budi Santoso',
    String phoneNumber = '081234567890',
    String fullAddress = 'Jl. Danau Ranau No. 10, Sawojajar, Malang',
    bool isPrimary = true,
  }) =>
      {
        'id': id,
        'label': label,
        'recipientName': recipientName,
        'phoneNumber': phoneNumber,
        'fullAddress': fullAddress,
        'isPrimary': isPrimary,
        'createdAt': '2026-09-28T08:00:00.000Z',
        'updatedAt': '2026-09-28T08:00:00.000Z',
      };

  static List<Menu> sampleMenuCatalog() => [
        Menu.fromJson(
          sampleMenuJson(
            id: 'm-1',
            name: 'Kopi Susu',
            category: 'kopi',
            price: 18000,
            description: 'Kopi espresso robusta + susu kental manis & gula aren',
            image: 'assets/images/kopi_susu.png',
            stock: 15,
            popular: true,
          ),
        ),
        Menu.fromJson(
          sampleMenuJson(
            id: 'm-2',
            name: 'Matcha Latte',
            category: 'non-kopi',
            price: 20000,
            description: 'Pure green tea matcha dengan fresh milk lembut',
            image: 'assets/images/matcha_latte.png',
            stock: 12,
            popular: true,
          ),
        ),
        Menu.fromJson(
          sampleMenuJson(
            id: 'm-3',
            name: 'Pisang Goreng Keju',
            category: 'makanan',
            price: 15000,
            description: 'Pisang kepok goreng renyah dengan taburan keju',
            image: 'assets/images/ayam_geprek.png',
            stock: 10,
            popular: false,
          ),
        ),
        Menu.fromJson(
          sampleMenuJson(
            id: 'm-4',
            name: 'Kopi Aren',
            category: 'kopi',
            price: 18000,
            description: 'Kopi espresso dengan gula aren khas warkop',
            image: 'assets/images/kopi_aren.png',
            stock: 10,
            popular: true,
          ),
        ),
        Menu.fromJson(
          sampleMenuJson(
            id: 'm-5',
            name: 'Kopi Latte',
            category: 'kopi',
            price: 20000,
            description: 'Espresso lembut dengan busa susu',
            image: 'assets/images/kopi_latte.png',
            stock: 8,
            popular: false,
          ),
        ),
        Menu.fromJson(
          sampleMenuJson(
            id: 'm-6',
            name: 'Ayam Geprek Sambal Matah',
            category: 'makanan',
            price: 25000,
            description: 'Ayam geprek renyah dengan sambal matah warkop',
            image: 'assets/images/ayam_geprek.png',
            stock: 9,
            popular: false,
          ),
        ),
        Menu.fromJson(
          sampleMenuJson(
            id: 'm-7',
            name: 'Milkshake Cokelat',
            category: 'non-kopi',
            price: 17000,
            description: 'Minuman susu cokelat creamy',
            image: 'assets/images/matcha_latte.png',
            stock: 11,
            popular: false,
          ),
        ),
      ];

  static MenuRepository createCatalogRepository() {
    final catalog = sampleMenuCatalog();
    final promo = Promo.fromJson(samplePromoJson());
    final mock = createClient((req) async {
      if (req.url.path == '/api/customer/menus') {
        return jsonResponse({
          'menu': catalog
              .map(
                (m) => sampleMenuJson(
                  id: m.id,
                  name: m.name,
                  category: m.categoryId,
                  price: m.price,
                  description: m.description,
                  image: m.image,
                  isAvailable: m.isAvailable,
                  stock: m.stock,
                  popular: m.popular,
                ),
              )
              .toList(),
        });
      }
      if (req.url.path == '/api/customer/categories') {
        return jsonResponse({
          'categories': [
            {'id': 'kopi', 'label': 'Kopi', 'count': 3},
            {'id': 'non-kopi', 'label': 'Non-Kopi', 'count': 2},
            {'id': 'makanan', 'label': 'Makanan', 'count': 2},
          ],
        });
      }
      if (req.url.path == '/api/customer/promos') {
        return jsonResponse({
          'promos': [samplePromoJson()],
        });
      }
      return jsonResponse({'error': 'not found'}, statusCode: 404);
    });

    return MenuRepository(
      apiClient: mock.client,
      initialMenus: catalog,
      initialPromos: [promo],
    );
  }
}
