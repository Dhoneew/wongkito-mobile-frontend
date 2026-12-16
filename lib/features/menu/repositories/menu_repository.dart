import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/app_services.dart';
import '../../../core/network/json_parser.dart';
import '../models/ai_recommendation.dart';
import '../models/menu.dart';
import '../models/promo.dart';

class MenuRepository extends ChangeNotifier {
  static final MenuRepository shared = MenuRepository();

  final ApiClient? _customClient;
  List<Menu> _menus;
  List<MenuCategoryInfo> _categories;
  List<Promo> _promos;

  MenuRepository({
    ApiClient? apiClient,
    List<Menu>? initialMenus,
    List<Promo>? initialPromos,
  })  : _customClient = apiClient,
        _menus = List<Menu>.from(initialMenus ?? const []),
        _categories = const [],
        _promos = List<Promo>.from(initialPromos ?? const []);

  ApiClient get _client => _customClient ?? AppServices.apiClient;

  List<Menu> getMenus() => List.unmodifiable(_menus);

  Menu? findMenuById(String id) {
    final target = id.trim();
    if (target.isEmpty) return null;
    for (final menu in _menus) {
      if (menu.id == target) return menu;
    }
    return null;
  }

  List<Promo> getPromos() => List.unmodifiable(_promos);

  List<MenuCategoryInfo> getCategoryInfos() => List.unmodifiable(_categories);

  List<String> getCategories() {
    if (_categories.isEmpty) return Menu.allCategoryLabels;
    return ['Semua', ..._categories.map((c) => c.label)];
  }

  /// GET /api/customer/menus?category=&q=
  Future<List<Menu>> fetchMenus({
    String? categoryId,
    String? query,
    bool updateCache = true,
  }) async {
    final params = <String, dynamic>{
      if (categoryId != null && categoryId.trim().isNotEmpty)
        'category': categoryId.trim(),
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    };

    final map = await _client.getMap(
      '/api/customer/menus',
      query: params.isEmpty ? null : params,
      authenticated: false,
      headers: const {'Cache-Control': 'no-cache'},
    );
    final rawList = JsonParser.asList(map['menu']);
    final items = rawList
        .map((e) => Menu.fromJson(JsonParser.asMap(e)))
        .toList();

    if (updateCache && params.isEmpty) {
      _menus = items;
      notifyListeners();
    }
    return items;
  }

  /// GET /api/customer/menus/:id
  Future<Menu> fetchMenuDetail(String id) async {
    final map = await _client.getMap(
      '/api/customer/menus/$id',
      authenticated: false,
      headers: const {'Cache-Control': 'no-cache'},
    );
    final item = Menu.fromJson(JsonParser.asMap(map['item']));
    final index = _menus.indexWhere((m) => m.id == item.id);
    if (index != -1) {
      _menus = List<Menu>.from(_menus)..[index] = item;
      notifyListeners();
    }
    return item;
  }

  /// GET /api/customer/categories
  Future<List<MenuCategoryInfo>> fetchCategories() async {
    final map = await _client.getMap(
      '/api/customer/categories',
      authenticated: false,
    );
    final rawList = JsonParser.asList(map['categories']);
    final items = rawList
        .map((e) => MenuCategoryInfo.fromJson(JsonParser.asMap(e)))
        .toList();
    _categories = items;
    return items;
  }

  /// GET /api/customer/promos
  Future<List<Promo>> fetchPromos() async {
    final map = await _client.getMap(
      '/api/customer/promos',
      authenticated: false,
    );
    final rawList = JsonParser.asList(map['promos']);
    final items = rawList
        .map((e) => Promo.fromJson(JsonParser.asMap(e)))
        .toList();
    _promos = items;
    return items;
  }

  /// GET /api/customer/promos/:id
  Future<Promo> fetchPromoDetail(String id) async {
    final map = await _client.getMap(
      '/api/customer/promos/$id',
      authenticated: false,
    );
    return Promo.fromJson(JsonParser.asMap(map['promo']));
  }

  /// POST /api/customer/recommendations/ai
  Future<AiRecommendationResult> fetchAiRecommendations({
    String preference = '',
    int limit = 3,
  }) async {
    final raw = await _client.post(
      '/api/customer/recommendations/ai',
      body: {
        if (preference.trim().isNotEmpty) 'preference': preference.trim(),
        'limit': limit,
      },
      authenticated: true,
      timeout: const Duration(seconds: 60),
    );
    return AiRecommendationResult.fromJson(JsonParser.asMap(raw));
  }

  /// GET /api/customer/recommendations/ai/latest
  Future<AiRecommendationResult?> fetchLatestAiRecommendations() async {
    final map = await _client.getMap(
      '/api/customer/recommendations/ai/latest',
      authenticated: true,
    );
    final rec = map['recommendation'];
    if (rec == null) return null;
    return AiRecommendationResult.fromJson(JsonParser.asMap(rec));
  }
}
