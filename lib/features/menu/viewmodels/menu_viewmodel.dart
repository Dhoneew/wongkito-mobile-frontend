import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/menu.dart';
import '../repositories/menu_repository.dart';

class MenuViewModel extends ChangeNotifier {
  final MenuRepository repository;

  MenuViewModel(this.repository);

  int _selectedCategory = 0;
  bool _isError = false;
  bool _isLoading = false;
  String? _errorMessage;

  int get selectedCategory => _selectedCategory;
  bool get isError => _isError;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<Menu> get menus => repository.getMenus();

  List<String> get categories => repository.getCategories();

  int countForCategory(int index) {
    if (index == 0) return menus.length;
    if (index >= categories.length) return 0;
    return menus.where((menu) => menu.category == categories[index]).length;
  }

  List<Menu> get filteredMenus {
    if (_selectedCategory == 0 || _selectedCategory >= categories.length) {
      return menus;
    }

    return menus
        .where((menu) => menu.category == categories[_selectedCategory])
        .toList();
  }

  void selectCategory(int index) {
    _selectedCategory = index;
    notifyListeners();
  }

  Future<void> loadMenus() async {
    if (_isLoading) return;
    _isLoading = true;
    _isError = false;
    _errorMessage = null;
    notifyListeners();

    try {
      await Future.wait([
        repository.fetchMenus(),
        repository.fetchCategories(),
      ]);
      if (_selectedCategory >= categories.length) {
        _selectedCategory = 0;
      }
      _isLoading = false;
      _isError = false;
      notifyListeners();
    } on ApiException catch (e) {
      _isLoading = false;
      _isError = true;
      _errorMessage = e.message;
      notifyListeners();
    } catch (_) {
      _isLoading = false;
      _isError = true;
      _errorMessage = 'Gagal memuat katalog menu. Coba lagi.';
      notifyListeners();
    }
  }

  Future<void> retryMenu() => loadMenus();
}
