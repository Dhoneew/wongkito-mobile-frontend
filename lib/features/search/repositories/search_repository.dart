import '../../menu/models/menu.dart';
import '../../menu/repositories/menu_repository.dart';

class SearchRepository {
  final MenuRepository _menuRepository;

  SearchRepository([MenuRepository? menuRepository])
      : _menuRepository = menuRepository ?? MenuRepository.shared;

  List<Menu> getMenus() => _menuRepository.getMenus();

  Future<List<Menu>> fetchMenus({String? categoryId, String? query}) =>
      _menuRepository.fetchMenus(
        categoryId: categoryId,
        query: query,
        updateCache: categoryId == null && (query == null || query.isEmpty),
      );
}
