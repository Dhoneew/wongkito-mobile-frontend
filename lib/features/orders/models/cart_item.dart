class CartItem {
  /// ID menu asli dari backend (`menu_items.id`). Kosong jika item promo.
  final String? menuItemId;

  /// ID promo asli dari backend (`promos.id`). Kosong jika item menu reguler.
  final String? promoId;

  /// Batas stok terbaru dari backend (jika diketahui).
  final int? maxStock;

  final String menuName;
  final String menuImage;
  final int price;
  final String sugarLevel;
  final bool extraShot;
  final String temperature;

  int quantity;
  String note;

  CartItem({
    this.menuItemId,
    this.promoId,
    this.maxStock,
    required this.menuName,
    required this.menuImage,
    required this.price,
    required this.sugarLevel,
    required this.extraShot,
    required this.temperature,
    required this.quantity,
    this.note = '',
  });

  bool get isPromo => promoId != null && promoId!.trim().isNotEmpty;

  /// Estimasi subtotal sisi UI; harga & total final selalu dihitung backend.
  int get subtotal => quantity * (price + (extraShot ? 5000 : 0));

  /// Gabungan catatan kustomisasi untuk dikirim ke field `notes` backend.
  String buildBackendNotes() {
    final parts = <String>[];
    if (temperature.trim().isNotEmpty && temperature != '-') {
      parts.add(temperature.trim());
    }
    if (sugarLevel.trim().isNotEmpty && sugarLevel != '-') {
      parts.add('Gula: ${sugarLevel.trim()}');
    }
    if (extraShot) {
      parts.add('Extra Shot');
    }
    if (note.trim().isNotEmpty) {
      parts.add(note.trim());
    }
    final joined = parts.join(', ');
    return joined.length > 200 ? joined.substring(0, 200) : joined;
  }

  /// Dua baris keranjang hanya boleh digabung bila menu/promo dan seluruh
  /// kustomisasinya identik.
  bool hasSameConfiguration(CartItem other) {
    return menuItemId == other.menuItemId &&
        promoId == other.promoId &&
        menuName == other.menuName &&
        menuImage == other.menuImage &&
        price == other.price &&
        sugarLevel == other.sugarLevel &&
        extraShot == other.extraShot &&
        temperature == other.temperature &&
        note == other.note;
  }
}
