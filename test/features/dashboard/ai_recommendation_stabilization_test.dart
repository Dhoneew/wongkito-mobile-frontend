import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_user/core/network/app_services.dart';
import 'package:mobile_user/features/dashboard/repositories/dashboard_repository.dart';
import 'package:mobile_user/features/dashboard/viewmodels/dashboard_viewmodel.dart';
import 'package:mobile_user/features/dashboard/views/dashboard_screen.dart';
import 'package:mobile_user/features/menu/repositories/menu_repository.dart';

import '../../core/mock_backend.dart';

Map<String, dynamic> _aiRecJson({
  String id = 'airec-1',
  String summary = 'Rekomendasi tersimpan dari PostgreSQL.',
  String menuName = 'Kopi Susu',
  String tag = 'Favorit',
}) =>
    {
      'id': id,
      'model': 'gemini-2.5-flash',
      'summary': summary,
      'generatedAt': '2026-12-09T06:00:00.000Z',
      'recommendations': [
        {
          'menuItemId': 'm-1',
          'reason': 'Cocok untuk menemani sore hari.',
          'tag': tag,
          'menu': MockBackendHelper.sampleMenuJson(
            id: 'm-1',
            name: menuName,
            price: 18000,
          ),
        },
      ],
    };

void main() {
  tearDown(AppServices.reset);

  group('Stabilisasi Rekomendasi AI (7 Skenario Wajib)', () {
    testWidgets(
      '1 & 2. Membuka Home memuat GET /latest tanpa memanggil POST Gemini',
      (tester) async {
        var latestCalls = 0;
        var postGeminiCalls = 0;

        final mock = MockBackendHelper.createClient((req) async {
          if (req.url.path == '/api/customer/recommendations/ai/latest') {
            latestCalls++;
            return MockBackendHelper.jsonResponse({
              'recommendation': _aiRecJson(
                summary: 'Rekomendasi terakhir dari database.',
              ),
            });
          }
          if (req.url.path == '/api/customer/recommendations/ai') {
            postGeminiCalls++;
            return MockBackendHelper.jsonResponse(_aiRecJson());
          }
          if (req.url.path == '/api/customer/addresses') {
            return MockBackendHelper.jsonResponse({'addresses': []});
          }
          return MockBackendHelper.jsonResponse({'error': 'not found'},
              statusCode: 404);
        });

        AppServices.configure(
          apiClient: mock.client,
          tokenStorage: mock.tokenStorage,
        );

        final menuRepo = MenuRepository(
          apiClient: mock.client,
          initialMenus: MockBackendHelper.sampleMenuCatalog(),
        );
        final dashRepo = DashboardRepository(menuRepo);

        await tester.pumpWidget(
          MaterialApp(home: DashboardScreen(repository: dashRepo)),
        );
        await tester.pumpAndSettle();

        expect(latestCalls, 1);
        expect(postGeminiCalls, 0);

        final recText = find.text('Rekomendasi terakhir dari database.');
        await tester.scrollUntilVisible(
          recText,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(recText, findsOneWidget);
        expect(find.text('Rekomendasi Tersimpan'), findsOneWidget);
        expect(find.text('Perbarui'), findsOneWidget);
      },
    );

    test('3 & 4. Menekan Perbarui 1x memanggil Gemini dan memperbarui hasil',
        () async {
      var postCalls = 0;
      final mock = MockBackendHelper.createClient((req) async {
        if (req.url.path == '/api/customer/recommendations/ai/latest') {
          return MockBackendHelper.jsonResponse({
            'recommendation': _aiRecJson(id: 'old', summary: 'Ringkasan lama'),
          });
        }
        if (req.url.path == '/api/customer/recommendations/ai') {
          postCalls++;
          return MockBackendHelper.jsonResponse(
            _aiRecJson(id: 'new', summary: 'Ringkasan baru dari Gemini'),
          );
        }
        return MockBackendHelper.jsonResponse({}, statusCode: 404);
      });

      final vm = DashboardViewModel(
        DashboardRepository(MenuRepository(apiClient: mock.client)),
        aiCooldownDuration: const Duration(seconds: 15),
      );

      await vm.loadLatestAiRecommendations();
      expect(vm.aiResult?.id, 'old');
      expect(vm.isAiFromCache, isTrue);
      expect(postCalls, 0);

      await vm.loadAiRecommendations();
      expect(postCalls, 1);
      expect(vm.aiResult?.id, 'new');
      expect(vm.isAiFromCache, isFalse);
      expect(vm.aiResult?.summary, 'Ringkasan baru dari Gemini');
      expect(vm.aiError, isNull);
    });

    test('penanganan error berbeda untuk 429, 401/403, 404, 503, dan offline',
        () async {
      final cases = <(int?, String)>[
        (429, 'Kuota'),
        (401, 'tidak valid'),
        (404, 'tidak ditemukan'),
        (503, 'bermasalah'),
        (null, 'offline'),
      ];

      for (final (status, expectedSnippet) in cases) {
        final mock = MockBackendHelper.createClient((req) async {
          if (req.url.path == '/api/customer/recommendations/ai/latest') {
            return MockBackendHelper.jsonResponse({
              'recommendation': _aiRecJson(id: 'keep-me'),
            });
          }
          if (status == null) {
            throw http.ClientException('offline');
          }
          return MockBackendHelper.jsonResponse(
            {'error': 'err $status'},
            statusCode: status,
          );
        });

        final vm = DashboardViewModel(
          DashboardRepository(MenuRepository(apiClient: mock.client)),
          aiCooldownDuration: Duration.zero,
        );
        await vm.loadLatestAiRecommendations();
        await vm.loadAiRecommendations();

        expect(vm.aiResult?.id, 'keep-me');
        expect(vm.aiError, contains(expectedSnippet));
        expect(vm.aiError, contains('Rekomendasi terakhir masih ditampilkan.'));
      }
    });

    test('5 & 7. Ketika Gemini timeout/gagal, rekomendasi lama tetap tampil & pesan warning muncul',
        () async {
      final mock = MockBackendHelper.createClient((req) async {
        if (req.url.path == '/api/customer/recommendations/ai/latest') {
          return MockBackendHelper.jsonResponse({
            'recommendation': _aiRecJson(
              id: 'cached-1',
              summary: 'Rekomendasi lama tersimpan.',
            ),
          });
        }
        if (req.url.path == '/api/customer/recommendations/ai') {
          return MockBackendHelper.jsonResponse(
            {
              'error':
                  'Koneksi ke Google Gemini API sedang bermasalah (UND_ERR_CONNECT_TIMEOUT).',
            },
            statusCode: 503,
          );
        }
        return MockBackendHelper.jsonResponse({}, statusCode: 404);
      });

      final vm = DashboardViewModel(
        DashboardRepository(MenuRepository(apiClient: mock.client)),
        aiCooldownDuration: Duration.zero,
      );

      await vm.loadLatestAiRecommendations();
      expect(vm.aiResult?.id, 'cached-1');

      await vm.loadAiRecommendations();
      expect(vm.aiResult?.id, 'cached-1'); // Tidak dihapus!
      expect(vm.aiResult?.summary, 'Rekomendasi lama tersimpan.');
      expect(
        vm.aiError,
        'Koneksi AI sedang bermasalah. Rekomendasi terakhir masih ditampilkan.',
      );
    });

    test('6. Tombol ditekan berkali-kali ditahan oleh guard loading & cooldown',
        () async {
      var postCalls = 0;
      final completer = Completer<http.Response>();

      final mock = MockBackendHelper.createClient((req) {
        if (req.url.path == '/api/customer/recommendations/ai') {
          postCalls++;
          return completer.future;
        }
        return Future.value(MockBackendHelper.jsonResponse({}, statusCode: 404));
      });

      final vm = DashboardViewModel(
        DashboardRepository(MenuRepository(apiClient: mock.client)),
        aiCooldownDuration: const Duration(seconds: 15),
      );

      final f1 = vm.loadAiRecommendations();
      final f2 = vm.loadAiRecommendations(); // ditolak karena isLoadingAi
      final f3 = vm.loadAiRecommendations(); // ditolak karena isLoadingAi

      completer.complete(
        MockBackendHelper.jsonResponse(_aiRecJson(id: 'fresh-1')),
      );
      await Future.wait([f1, f2, f3]);

      expect(postCalls, 1);
      expect(vm.isAiOnCooldown, isTrue);

      // Klik lagi selama cooldown -> tidak memanggil Gemini.
      await vm.loadAiRecommendations();
      expect(postCalls, 1);
      expect(vm.aiError, contains('Tunggu'));
      expect(vm.aiResult?.id, 'fresh-1');
    });
  });
}
