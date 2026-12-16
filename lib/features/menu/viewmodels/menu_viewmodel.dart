import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/menu.dart';
import '../repositories/menu_repository.dart';

class MenuViewModel extends ChangeNotifier {
  final MenuRepository repository;

  MenuViewModel(this.repository) {
    repository.addListener(_onRepositoryChanged);
  }

  void _onRepositoryChanged() {
    if (_selectedCategory >= categories.length) {
      _selectedCategory = 0;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    repository.removeListener(_onRepositoryChanged);
    super.dispose();
  }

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

  Future<void> loadMenus({bool silent = false}) async {
    if (_isLoading) return;
    if (!silent) {
      _isLoading = true;
      _isError = false;
      _errorMessage = null;
      notifyListeners();
    } else {
      _isLoading = true;
    }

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
      _errorMessage = null;
      notifyListeners();
    } on ApiException catch (e) {
      _isLoading = false;
      if (!silent || menus.isEmpty) {
        _isError = true;
        _errorMessage = e.message;
      }
      notifyListeners();
    } catch (_) {
      _isLoading = false;
      if (!silent || menus.isEmpty) {
        _isError = true;
        _errorMessage = 'Gagal memuat katalog menu. Coba lagi.';
      }
      notifyListeners();
    }
  }

  Future<void> retryMenu() => loadMenus(silent: false);
}
