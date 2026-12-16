class MenuCustomizationOption {
  final String id;
  final String label;
  final String? trailingText;
  final int extraPrice;
  final String? icon;

  const MenuCustomizationOption({
    required this.id,
    required this.label,
    this.trailingText,
    this.extraPrice = 0,
    this.icon,
  });

  factory MenuCustomizationOption.fromJson(Map<String, dynamic> json) {
    final rawTrailing = json['trailingText']?.toString().trim();
    final rawIcon = json['icon']?.toString().trim();
    return MenuCustomizationOption(
      id: (json['id'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      trailingText: (rawTrailing == null || rawTrailing.isEmpty)
          ? null
          : rawTrailing,
      extraPrice: json['extraPrice'] is num
          ? (json['extraPrice'] as num).toInt()
          : 0,
      icon: (rawIcon == null || rawIcon.isEmpty) ? null : rawIcon,
    );
  }
}

class MenuCustomizationGroup {
  final String id;
  final String title;
  final bool required;
  final bool allowMultiple;
  final String layout;
  final List<MenuCustomizationOption> options;

  const MenuCustomizationGroup({
    required this.id,
    required this.title,
    this.required = false,
    this.allowMultiple = false,
    this.layout = 'list',
    required this.options,
  });

  factory MenuCustomizationGroup.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'];
    final options = rawOptions is List
        ? rawOptions
              .whereType<Map>()
              .map(
                (e) => MenuCustomizationOption.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .where((opt) => opt.id.isNotEmpty && opt.label.isNotEmpty)
              .toList()
        : const <MenuCustomizationOption>[];

    return MenuCustomizationGroup(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      required: json['required'] == true,
      allowMultiple: json['allowMultiple'] == true,
      layout: (json['layout'] ?? 'list').toString(),
      options: options,
    );
  }

  static const MenuCustomizationGroup sugarLevelGroup = MenuCustomizationGroup(
    id: 'sugar_level',
    title: 'Level Gula',
    required: true,
    allowMultiple: false,
    layout: 'list',
    options: [
      MenuCustomizationOption(
        id: 'normal',
        label: 'Normal (100%)',
        trailingText: 'Rekomendasi',
      ),
      MenuCustomizationOption(id: 'less', label: 'Less Sugar (50%)'),
      MenuCustomizationOption(id: 'none', label: 'No Sugar (0%)'),
    ],
  );

  static const MenuCustomizationGroup extraShotGroup = MenuCustomizationGroup(
    id: 'extra_shot',
    title: 'Extra Shot Espresso',
    required: false,
    allowMultiple: false,
    layout: 'list',
    options: [
      MenuCustomizationOption(id: 'no', label: 'Tidak', trailingText: 'Rp0'),
      MenuCustomizationOption(
        id: 'yes',
        label: 'Extra Shot',
        trailingText: 'Gratis (Rp0)',
      ),
    ],
  );

  static const MenuCustomizationGroup temperatureGroup = MenuCustomizationGroup(
    id: 'temperature',
    title: 'Suhu Penyajian',
    required: true,
    allowMultiple: false,
    layout: 'row',
    options: [
      MenuCustomizationOption(id: 'ice', label: 'Ice (Dingin)', icon: 'ice'),
      MenuCustomizationOption(id: 'hot', label: 'Hot (Panas)', icon: 'hot'),
    ],
  );

  static const MenuCustomizationGroup spiceLevelGroup = MenuCustomizationGroup(
    id: 'spice_level',
    title: 'Tingkat Pedas',
    required: true,
    allowMultiple: false,
    layout: 'list',
    options: [
      MenuCustomizationOption(id: 'tidak_pedas', label: 'Tidak Pedas'),
      MenuCustomizationOption(
        id: 'sedang',
        label: 'Sedang',
        trailingText: 'Rekomendasi',
      ),
      MenuCustomizationOption(id: 'pedas', label: 'Pedas'),
    ],
  );

  static const List<MenuCustomizationGroup> defaultCoffeeGroups = [
    sugarLevelGroup,
    extraShotGroup,
    temperatureGroup,
  ];

  static const List<MenuCustomizationGroup> defaultNonCoffeeBeverageGroups = [
    sugarLevelGroup,
    temperatureGroup,
  ];

  static const List<MenuCustomizationGroup> defaultFoodGroups = [
    spiceLevelGroup,
  ];

  static final RegExp _signatureBeveragePattern = RegExp(
    r'\b(kopi|coffee|espresso|latte|macchiato|americano|teh|tea|matcha|cokelat|chocolate|milkshake|wedang|jus|juice|minuman)\b',
    caseSensitive: false,
  );
  static final RegExp _coffeePattern = RegExp(
    r'\b(kopi|coffee|espresso|latte|macchiato|americano|cappuccino|mocha)\b',
    caseSensitive: false,
  );

  static String inferProductType({
    required String categoryId,
    required String name,
  }) {
    final cat = categoryId.trim().toLowerCase();
    if (cat == 'kopi' || cat == 'non-kopi') return 'beverage';
    if (cat == 'makanan' || cat == 'cemilan') return 'food';
    if (cat == 'signature') {
      return _signatureBeveragePattern.hasMatch(name) ? 'beverage' : 'food';
    }
    return 'beverage';
  }

  static List<MenuCustomizationGroup> defaultsFor({
    required String categoryId,
    required String name,
    String? productType,
  }) {
    final cat = categoryId.trim().toLowerCase();
    if (cat == 'kopi') return defaultCoffeeGroups;
    if (cat == 'non-kopi') return defaultNonCoffeeBeverageGroups;
    if (cat == 'makanan') return defaultFoodGroups;
    if (cat == 'cemilan') return const [];

    final resolvedType =
        (productType != null && productType.trim().isNotEmpty)
            ? productType.trim().toLowerCase()
            : inferProductType(categoryId: cat, name: name);

    if (resolvedType == 'food') return defaultFoodGroups;
    return _coffeePattern.hasMatch(name)
        ? defaultCoffeeGroups
        : defaultNonCoffeeBeverageGroups;
  }
}
