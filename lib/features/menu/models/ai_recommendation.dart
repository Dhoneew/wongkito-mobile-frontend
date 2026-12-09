import 'menu.dart';

class AiMenuRecommendationItem {
  final String menuItemId;
  final String reason;
  final String tag;
  final Menu menu;

  const AiMenuRecommendationItem({
    required this.menuItemId,
    required this.reason,
    required this.tag,
    required this.menu,
  });

  factory AiMenuRecommendationItem.fromJson(Map<String, dynamic> json) {
    final menuRaw = json['menu'];
    final menuMap = menuRaw is Map
        ? menuRaw.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};

    return AiMenuRecommendationItem(
      menuItemId: (json['menuItemId'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      tag: (json['tag'] ?? 'Rekomendasi AI').toString(),
      menu: Menu.fromJson(menuMap),
    );
  }
}

class AiRecommendationResult {
  final String id;
  final String model;
  final String summary;
  final List<AiMenuRecommendationItem> recommendations;
  final String generatedAt;

  const AiRecommendationResult({
    required this.id,
    required this.model,
    required this.summary,
    required this.recommendations,
    required this.generatedAt,
  });

  factory AiRecommendationResult.fromJson(Map<String, dynamic> json) {
    final rawList = json['recommendations'];
    final items = rawList is List
        ? rawList
            .whereType<Map>()
            .map(
              (m) => AiMenuRecommendationItem.fromJson(
                m.map((k, v) => MapEntry(k.toString(), v)),
              ),
            )
            .toList()
        : <AiMenuRecommendationItem>[];

    return AiRecommendationResult(
      id: (json['id'] ?? '').toString(),
      model: (json['model'] ?? '').toString(),
      summary: (json['summary'] ?? '').toString(),
      recommendations: items,
      generatedAt: (json['generatedAt'] ?? '').toString(),
    );
  }
}
