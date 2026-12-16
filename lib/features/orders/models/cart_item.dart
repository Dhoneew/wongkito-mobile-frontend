class CartItem {
  /// ID menu asli dari backend (`menu_items.id`). Kosong jika item promo.
  final String? menuItemId;

  /// ID promo asli dari backend (`promos.id`). Kosong jika item menu reguler.
  final String? promoId;

  /// Batas stok terbaru dari backend (jika diketahui).
  int? maxStock;

  final String menuName;
  final String menuImage;
  final int price;
  final int extraPrice;
  final String sugarLevel;
  final bool extraShot;
  final String temperature;

  /// Peta opsi kustomisasi dinamis (contoh: `{'Tingkat Pedas': 'Pedas'}`).
  final Map<String, String> selectedOptions;

  int quantity;
  String note;

  CartItem({
    this.menuItemId,
    this.promoId,
    this.maxStock,
    required this.menuName,
    required this.menuImage,
    required this.price,
    this.extraPrice = 0,
    this.sugarLevel = '-',
    this.extraShot = false,
    this.temperature = '-',
    Map<String, String>? selectedOptions,
    required this.quantity,
    this.note = '',
  }) : selectedOptions = Map.unmodifiable(selectedOptions ?? const {});

  bool get isPromo => promoId != null && promoId!.trim().isNotEmpty;

  int get unitPrice => price + extraPrice;

  /// Estimasi subtotal sisi UI; harga final selalu dihitung backend.
  int get subtotal => quantity * unitPrice;

  /// Ringkasan kustomisasi yang ramah tampilan untuk Keranjang & Checkout.
  String get customizationSummary {
    if (selectedOptions.isNotEmpty) {
      return selectedOptions.entries
          .map((e) => '${e.key}: ${e.value}')
          .join(' · ');
    }
    final parts = <String>[];
    if (temperature.trim().isNotEmpty && temperature != '-') {
      parts.add(temperature.trim());
    }
    if (sugarLevel.trim().isNotEmpty && sugarLevel != '-') {
      parts.add(sugarLevel.trim());
    }
    if (extraShot) {
      parts.add('Extra Shot (Gratis)');
    }
    return parts.join(', ');
  }

  /// Gabungan catatan kustomisasi untuk dikirim ke field `notes` backend.
  String buildBackendNotes() {
    final parts = <String>[];
    if (selectedOptions.isNotEmpty) {
      for (final entry in selectedOptions.entries) {
        final v = entry.value.trim();
        if (v.isEmpty || v == '-') continue;
        parts.add('${entry.key}: $v');
      }
    } else {
      if (temperature.trim().isNotEmpty && temperature != '-') {
        parts.add(temperature.trim());
      }
      if (sugarLevel.trim().isNotEmpty && sugarLevel != '-') {
        parts.add('Gula: ${sugarLevel.trim()}');
      }
      if (extraShot) {
        parts.add('Extra Shot');
      }
    }
    if (note.trim().isNotEmpty) {
      parts.add(note.trim());
    }
    final joined = parts.join(', ');
    return joined.length > 200 ? joined.substring(0, 200) : joined;
  }

  bool _hasSameSelectedOptions(Map<String, String> other) {
    if (selectedOptions.length != other.length) return false;
    for (final entry in selectedOptions.entries) {
      if (other[entry.key] != entry.value) return false;
    }
    return true;
  }

  /// Dua baris keranjang hanya boleh digabung bila menu/promo dan seluruh
  /// kustomisasinya identik.
  bool hasSameConfiguration(CartItem other) {
    return menuItemId == other.menuItemId &&
        promoId == other.promoId &&
        menuName == other.menuName &&
        menuImage == other.menuImage &&
        price == other.price &&
        extraPrice == other.extraPrice &&
        sugarLevel == other.sugarLevel &&
        extraShot == other.extraShot &&
        temperature == other.temperature &&
        _hasSameSelectedOptions(other.selectedOptions) &&
        note == other.note;
  }
}
