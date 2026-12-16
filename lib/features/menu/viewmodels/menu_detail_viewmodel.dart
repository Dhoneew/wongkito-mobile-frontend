import 'package:flutter/foundation.dart';

import '../models/menu_customization.dart';

class MenuDetailViewModel extends ChangeNotifier {
  List<MenuCustomizationGroup> _customizationGroups;
  final Map<String, Set<String>> _selections = {};

  String _orderType;
  String _tableNumber;
  String _itemNote = '';

  int _quantity = 0;
  final int basePrice;

  MenuDetailViewModel({
    required this.basePrice,
    List<MenuCustomizationGroup>? customizationGroups,
    String? orderType,
    String? tableNumber,
  }) : _customizationGroups = List<MenuCustomizationGroup>.unmodifiable(
         customizationGroups ?? MenuCustomizationGroup.defaultCoffeeGroups,
       ),
       _orderType = orderType ?? 'Dine-in (Makan di Tempat)',
       _tableNumber = tableNumber ?? 'Meja 05';

  List<MenuCustomizationGroup> get customizationGroups => _customizationGroups;

  bool get hasCustomizations => _customizationGroups.isNotEmpty;

  String get orderType => _orderType;
  String get tableNumber => _tableNumber;
  String get itemNote => _itemNote;
  int get quantity => _quantity;

  /// Mengganti konfigurasi opsi (misalnya setelah `fetchMenuDetail` memuat
  /// konfigurasi terbaru dari backend) sambil mempertahankan pilihan yang
  /// masih valid.
  void updateCustomizationGroups(List<MenuCustomizationGroup> groups) {
    _customizationGroups = List<MenuCustomizationGroup>.unmodifiable(groups);
    final validGroupIds = <String>{};
    for (final group in _customizationGroups) {
      validGroupIds.add(group.id);
      final validOptIds = group.options.map((o) => o.id).toSet();
      final existing = _selections[group.id];
      if (existing != null) {
        existing.removeWhere((id) => !validOptIds.contains(id));
        if (existing.isEmpty) {
          _selections.remove(group.id);
        }
      }
    }
    _selections.removeWhere((groupId, _) => !validGroupIds.contains(groupId));
    notifyListeners();
  }

  bool isOptionSelected(String groupId, String optionId) {
    return _selections[groupId]?.contains(optionId) ?? false;
  }

  List<MenuCustomizationOption> selectedOptionsForGroup(String groupId) {
    final ids = _selections[groupId];
    if (ids == null || ids.isEmpty) return const [];
    final group = _findGroup(groupId);
    if (group == null) return const [];
    return group.options.where((o) => ids.contains(o.id)).toList();
  }

  void selectOption(String groupId, String optionId) {
    final group = _findGroup(groupId);
    if (group == null) return;
    if (!group.options.any((o) => o.id == optionId)) return;

    if (group.allowMultiple) {
      final set = _selections.putIfAbsent(groupId, () => <String>{});
      if (set.contains(optionId)) {
        set.remove(optionId);
        if (set.isEmpty) _selections.remove(groupId);
      } else {
        set.add(optionId);
      }
    } else {
      _selections[groupId] = {optionId};
    }
    notifyListeners();
  }

  // Backward-compatible beverage accessors mapped onto dynamic selections.
  String? get sugarLevel {
    final selected = selectedOptionsForGroup('sugar_level');
    return selected.isEmpty ? null : selected.first.label;
  }

  bool? get extraShot {
    final selected = selectedOptionsForGroup('extra_shot');
    if (selected.isEmpty) return null;
    return selected.first.id == 'yes';
  }

  String? get temperature {
    final selected = selectedOptionsForGroup('temperature');
    return selected.isEmpty ? null : selected.first.label;
  }

  void selectSugarLevel(String label) {
    _selectByLabel('sugar_level', label);
  }

  void selectExtraShot(bool value) {
    selectOption('extra_shot', value ? 'yes' : 'no');
  }

  void selectTemperature(String label) {
    _selectByLabel('temperature', label);
  }

  void _selectByLabel(String groupId, String label) {
    final group = _findGroup(groupId);
    if (group == null) return;
    for (final opt in group.options) {
      if (opt.label == label) {
        selectOption(groupId, opt.id);
        return;
      }
    }
  }

  int get extraPrice {
    var total = 0;
    for (final group in _customizationGroups) {
      for (final opt in selectedOptionsForGroup(group.id)) {
        total += opt.extraPrice;
      }
    }
    return total;
  }

  int get unitPrice => basePrice + extraPrice;

  int get subtotal => _quantity * unitPrice;

  /// Peta label pilihan terpilih untuk disimpan ke [CartItem.selectedOptions]
  /// (khusus opsi non-standar atau ringkasan terstruktur).
  Map<String, String> buildSelectedOptionsMap() {
    final result = <String, String>{};
    for (final group in _customizationGroups) {
      final selected = selectedOptionsForGroup(group.id);
      if (selected.isEmpty) continue;
      if (group.id == 'extra_shot' &&
          selected.length == 1 &&
          selected.first.id == 'no') {
        continue;
      }
      result[group.title] = selected.map((o) => o.label).join(', ');
    }
    return result;
  }

  bool get isStandardBeverageLayout {
    final ids = _customizationGroups.map((g) => g.id).toSet();
    return ids.contains('sugar_level') || ids.contains('temperature');
  }

  void selectOrderType(String value) {
    _orderType = value;
    notifyListeners();
  }

  void selectTableNumber(String value) {
    _tableNumber = value;
    notifyListeners();
  }

  void setItemNote(String value) {
    _itemNote = value;
    notifyListeners();
  }

  /// Mengembalikan `groupId` pertama yang wajib tetapi belum dipilih, atau `null`.
  String? firstMissingRequiredGroupId() {
    for (final group in _customizationGroups) {
      if (group.required && selectedOptionsForGroup(group.id).isEmpty) {
        return group.id;
      }
    }
    return null;
  }

  String? validateOrder() {
    for (final group in _customizationGroups) {
      if (group.required && selectedOptionsForGroup(group.id).isEmpty) {
        return 'Silakan pilih ${group.title.toLowerCase()}';
      }
    }

    if (_quantity <= 0) {
      return 'Silakan tambahkan jumlah pesanan minimal 1';
    }

    if (_orderType == 'Dine-in (Makan di Tempat)' &&
        _tableNumber.trim().isEmpty) {
      return 'Silakan pilih nomor meja';
    }

    return null;
  }

  void increaseQuantity({int? maxQuantity}) {
    if (maxQuantity != null && _quantity >= maxQuantity) {
      return;
    }
    _quantity++;
    notifyListeners();
  }

  void clampQuantity(int maxQuantity) {
    final safeMax = maxQuantity < 0 ? 0 : maxQuantity;
    if (_quantity > safeMax) {
      _quantity = safeMax;
      notifyListeners();
    }
  }

  void decreaseQuantity() {
    if (_quantity > 0) {
      _quantity--;
      notifyListeners();
    }
  }

  MenuCustomizationGroup? _findGroup(String groupId) {
    for (final group in _customizationGroups) {
      if (group.id == groupId) return group;
    }
    return null;
  }
}
