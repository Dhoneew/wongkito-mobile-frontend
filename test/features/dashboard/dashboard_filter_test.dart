import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/features/dashboard/repositories/dashboard_repository.dart';
import 'package:mobile_user/features/dashboard/viewmodels/dashboard_viewmodel.dart';

import '../../core/mock_backend.dart';

void main() {
  group('Rekomendasi dashboard', () {
    test('default menampilkan maksimal tiga menu dari katalog', () {
      final repo = DashboardRepository(
        MockBackendHelper.createCatalogRepository(),
      );
      final viewModel = DashboardViewModel(repo);

      expect(viewModel.selectedCategory, 'Semua');
      expect(viewModel.recommendedMenus, hasLength(3));
      expect(viewModel.hasRecommendations, isTrue);
    });

    test('setiap chip kategori punya menu nyata, bukan bagian kosong', () {
      final repo = DashboardRepository(
        MockBackendHelper.createCatalogRepository(),
      );
      final viewModel = DashboardViewModel(repo);

      for (final category in ['Kopi', 'Non-Kopi', 'Makanan']) {
        viewModel.selectCategory(category);

        expect(
          viewModel.recommendedMenus,
          isNotEmpty,
          reason: 'Kategori $category tidak boleh menghasilkan area kosong.',
        );
        expect(
          viewModel.recommendedMenus.every(
            (menu) => menu.category == category,
          ),
          isTrue,
          reason: 'Menu di kategori $category tidak boleh tercampur.',
        );
      }
    });

    test('kembali ke Semua memulihkan rekomendasi awal', () {
      final repo = DashboardRepository(
        MockBackendHelper.createCatalogRepository(),
      );
      final viewModel = DashboardViewModel(repo);

      viewModel.selectCategory('Makanan');
      viewModel.selectCategory('Semua');

      expect(viewModel.recommendedMenus, hasLength(3));
    });
  });
}
