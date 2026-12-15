import 'menu.dart';

class PromoComponentItem {
  final String menuItemId;
  final String name;
  final String category;
  final int normalPrice;
  final int quantity;
  final String image;
  final bool isAvailable;
  final int stock;
  final String notes;

  const PromoComponentItem({
    required this.menuItemId,
    required this.name,
    required this.category,
    required this.normalPrice,
    required this.quantity,
    required this.image,
    required this.isAvailable,
    required this.stock,
    required this.notes,
  });

  factory PromoComponentItem.fromJson(Map<String, dynamic> json) {
    return PromoComponentItem(
      menuItemId: (json['menuItemId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: Menu.categoryLabelFor((json['category'] ?? '').toString()),
      normalPrice:
          json['normalPrice'] is num ? (json['normalPrice'] as num).toInt() : 0,
      quantity:
          json['quantity'] is num ? (json['quantity'] as num).toInt() : 1,
      image: (json['image'] ?? '').toString(),
      isAvailable: json['isAvailable'] != false,
      stock: json['stock'] is num ? (json['stock'] as num).toInt() : 0,
      notes: (json['notes'] ?? '').toString(),
    );
  }
}

class Promo {
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final String image;
  final int normalPrice;
  final int promoPrice;
  final int discountAmount;
  final int discountPercent;
  final bool isAvailable;
  final String? startsAt;
  final String? endsAt;
  final List<PromoComponentItem> items;

  const Promo({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.image,
    required this.normalPrice,
    required this.promoPrice,
    required this.discountAmount,
    required this.discountPercent,
    required this.isAvailable,
    this.startsAt,
    this.endsAt,
    required this.items,
  });

  factory Promo.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map((m) => PromoComponentItem.fromJson(
                  m.map((k, v) => MapEntry(k.toString(), v)),
                ))
            .toList()
        : <PromoComponentItem>[];

    return Promo(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      image: (json['image'] ?? '').toString(),
      normalPrice:
          json['normalPrice'] is num ? (json['normalPrice'] as num).toInt() : 0,
      promoPrice:
          json['promoPrice'] is num ? (json['promoPrice'] as num).toInt() : 0,
      discountAmount: json['discountAmount'] is num
          ? (json['discountAmount'] as num).toInt()
          : 0,
      discountPercent: json['discountPercent'] is num
          ? (json['discountPercent'] as num).toInt()
          : 0,
      isAvailable: json['isAvailable'] != false,
      startsAt: json['startsAt']?.toString(),
      endsAt: json['endsAt']?.toString(),
      items: items,
    );
  }
}
