import 'package:flutter/foundation.dart';

import '../../menu/models/ai_recommendation.dart';
import '../../menu/models/menu.dart';
import '../../menu/models/promo.dart';
import '../../menu/repositories/menu_repository.dart';

class DashboardRepository {
  final MenuRepository _menuRepository;

  DashboardRepository([MenuRepository? menuRepository])
      : _menuRepository = menuRepository ?? MenuRepository.shared;

  void addMenuListener(VoidCallback listener) =>
      _menuRepository.addListener(listener);

  void removeMenuListener(VoidCallback listener) =>
      _menuRepository.removeListener(listener);

  List<Menu> getMenus() => _menuRepository.getMenus();

  List<Promo> getPromos() => _menuRepository.getPromos();

  Future<List<Menu>> fetchMenus() => _menuRepository.fetchMenus();

  Future<List<Promo>> fetchPromos() => _menuRepository.fetchPromos();

  Future<Promo> fetchPromoDetail(String id) =>
      _menuRepository.fetchPromoDetail(id);

  Future<AiRecommendationResult> fetchAiRecommendations({
    String preference = '',
    int limit = 3,
  }) =>
      _menuRepository.fetchAiRecommendations(
        preference: preference,
        limit: limit,
      );

  Future<AiRecommendationResult?> fetchLatestAiRecommendations() =>
      _menuRepository.fetchLatestAiRecommendations();

  Menu? getHighlightMenu() {
    final menus = _menuRepository.getMenus();
    if (menus.isEmpty) return null;
    return menus.firstWhere(
      (menu) => menu.popular && menu.canOrder,
      orElse: () => menus.first,
    );
  }
}
