class MenuCategoryInfo {
  final String id;
  final String label;
  final int count;

  const MenuCategoryInfo({
    required this.id,
    required this.label,
    required this.count,
  });

  factory MenuCategoryInfo.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? '').toString();
    return MenuCategoryInfo(
      id: id,
      label: (json['label'] ?? Menu.categoryLabelFor(id)).toString(),
      count: (json['count'] is num) ? (json['count'] as num).toInt() : 0,
    );
  }
}

class Menu {
  static const Map<String, String> categoryLabels = {
    'kopi': 'Kopi',
    'non-kopi': 'Non-Kopi',
    'makanan': 'Makanan',
    'cemilan': 'Cemilan',
    'signature': 'Signature',
  };

  static const List<String> allCategoryLabels = [
    'Semua',
    'Kopi',
    'Non-Kopi',
    'Makanan',
    'Cemilan',
    'Signature',
  ];

  final String id;
  final String name;
  final String description;
  final int price;
  final String note;

  /// Label kategori yang ramah pengguna (contoh: `Kopi`, `Non-Kopi`, `Makanan`, `Cemilan`, `Signature`).
  final String category;

  /// ID kategori asli dari backend (`kopi`, `non-kopi`, `makanan`, `cemilan`, `signature`).
  final String categoryId;
  final String image;
  final bool isAvailable;
  final int stock;
  final bool popular;

  const Menu({
    this.id = '',
    required this.name,
    required this.description,
    required this.price,
    required this.note,
    required this.category,
    String? categoryId,
    required this.image,
    this.isAvailable = true,
    this.stock = 1,
    this.popular = false,
  }) : categoryId = categoryId ?? '';

  bool get canOrder => isAvailable && stock > 0;

  static String categoryLabelFor(String id) {
    final lower = id.trim().toLowerCase();
    return categoryLabels[lower] ?? (id.isEmpty ? 'Lainnya' : id);
  }

  static String? categoryIdForLabel(String label) {
    final lower = label.trim().toLowerCase();
    if (lower.isEmpty || lower == 'semua') return null;
    if (categoryLabels.containsKey(lower)) return lower;
    for (final entry in categoryLabels.entries) {
      if (entry.value.toLowerCase() == lower) return entry.key;
    }
    return null;
  }

  factory Menu.fromJson(Map<String, dynamic> json) {
    final rawCategory = (json['category'] ?? '').toString();
    final isAvailable = json['isAvailable'] != false;
    final stock = json['stock'] is num ? (json['stock'] as num).toInt() : 0;
    final popular = json['popular'] == true;
    final stockNote = !isAvailable || stock <= 0
        ? 'Stok habis'
        : 'Tersedia · stok $stock';

    return Menu(
      id: (json['id'] ?? json['menuItemId'] ?? json['menu_item_id'] ?? '')
          .toString(),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      price: json['price'] is num ? (json['price'] as num).toInt() : 0,
      note: stockNote,
      category: categoryLabelFor(rawCategory),
      categoryId: rawCategory.toLowerCase(),
      image: (json['image'] ?? '').toString(),
      isAvailable: isAvailable,
      stock: stock,
      popular: popular,
    );
  }
}
