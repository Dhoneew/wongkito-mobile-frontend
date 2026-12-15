import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/features/search/repositories/search_repository.dart';
import 'package:mobile_user/features/search/viewmodels/search_viewmodel.dart';

import '../../core/mock_backend.dart';

void main() {
  group('Riwayat pencarian', () {
    test('dimulai kosong dan query awal tidak diisi contoh', () {
      final viewModel = SearchViewModel(
        SearchRepository(MockBackendHelper.createCatalogRepository()),
      );

      expect(viewModel.query, isEmpty);
      expect(viewModel.recentSearches, isEmpty);
      expect(viewModel.filteredMenus.length, 7);
    });

    test('hanya pencarian yang dijalankan yang masuk riwayat', () {
      final viewModel = SearchViewModel(
        SearchRepository(MockBackendHelper.createCatalogRepository()),
      );

      viewModel.updateQuery('Kopi');
      expect(viewModel.recentSearches, isEmpty);

      viewModel.search('Kopi');
      expect(viewModel.recentSearches, ['Kopi']);

      viewModel.search('Matcha');
      expect(viewModel.recentSearches, ['Matcha', 'Kopi']);
    });

    test('riwayat tidak menyimpan query kosong dan tidak duplikat', () {
      final viewModel = SearchViewModel(
        SearchRepository(MockBackendHelper.createCatalogRepository()),
      );

      viewModel.search('   ');
      expect(viewModel.recentSearches, isEmpty);

      viewModel.search('Kopi');
      viewModel.search('Kopi');
      expect(viewModel.recentSearches, ['Kopi']);
    });
  });
}
