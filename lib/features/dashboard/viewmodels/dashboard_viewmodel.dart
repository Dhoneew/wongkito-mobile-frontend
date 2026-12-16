import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../menu/models/ai_recommendation.dart';
import '../../menu/models/menu.dart';
import '../../menu/models/promo.dart';
import '../repositories/dashboard_repository.dart';

class DashboardViewModel extends ChangeNotifier {
  static const int maxRecommendations = 3;
  static const Duration defaultAiCooldown = Duration(seconds: 15);

  final DashboardRepository repository;
  final Duration aiCooldownDuration;

  DashboardViewModel(
    this.repository, {
    this.aiCooldownDuration = defaultAiCooldown,
  }) {
    repository.addMenuListener(_onMenusChanged);
  }

  void _onMenusChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    repository.removeMenuListener(_onMenusChanged);
    super.dispose();
  }

  String _selectedCategory = 'Semua';
  bool _isLoading = false;
  String? _errorMessage;

  AiRecommendationResult? _aiResult;
  bool _isLoadingAi = false;
  bool _hasLoadedLatestAi = false;
  bool _isAiFromCache = false;
  String? _aiError;
  DateTime? _lastAiRequestAt;

  String get selectedCategory => _selectedCategory;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  AiRecommendationResult? get aiResult => _aiResult;
  bool get isLoadingAi => _isLoadingAi;
  bool get isAiFromCache => _isAiFromCache;
  String? get aiError => _aiError;

  int get aiCooldownRemainingSeconds {
    final last = _lastAiRequestAt;
    if (last == null) return 0;
    final elapsed = DateTime.now().difference(last);
    final remaining = aiCooldownDuration - elapsed;
    if (remaining <= Duration.zero) return 0;
    return (remaining.inMilliseconds / 1000).ceil();
  }

  bool get isAiOnCooldown => aiCooldownRemainingSeconds > 0;

  List<Promo> get promos => repository.getPromos();

  List<Menu> get popularMenus =>
      repository.getMenus().where((m) => m.popular).toList();

  List<Menu> get recommendedMenus {
    final menus = repository.getMenus();

    if (_selectedCategory == 'Semua') {
      final popular = menus.where((m) => m.popular).toList();
      final source = popular.isNotEmpty ? popular : menus;
      return source.take(maxRecommendations).toList();
    }

    return menus
        .where((menu) => menu.category == _selectedCategory)
        .take(maxRecommendations)
        .toList();
  }

  bool get hasRecommendations => recommendedMenus.isNotEmpty;

  Menu? get highlightMenu => repository.getHighlightMenu();

  void selectCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  Future<void> loadDashboard({bool silent = false}) async {
    if (_isLoading) return;
    _isLoading = true;
    if (!silent) {
      _errorMessage = null;
      notifyListeners();
    }

    try {
      await Future.wait([
        repository.fetchMenus(),
        repository.fetchPromos(),
      ]);
      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
    } on ApiException catch (e) {
      _isLoading = false;
      if (!silent || repository.getMenus().isEmpty) {
        _errorMessage = e.message;
      }
      notifyListeners();
    } catch (_) {
      _isLoading = false;
      if (!silent || repository.getMenus().isEmpty) {
        _errorMessage = 'Gagal memuat data beranda.';
      }
      notifyListeners();
    }
  }

  /// Memanggil Gemini hanya saat tombol ditekan.
  /// Mencegah double request, menerapkan cooldown, dan mempertahankan
  /// rekomendasi terakhir jika koneksi AI timeout / bermasalah.
  Future<void> loadAiRecommendations({
    String preference = '',
    int limit = 3,
  }) async {
    if (_isLoadingAi) return;

    final remaining = aiCooldownRemainingSeconds;
    if (remaining > 0) {
      _aiError =
          'Tunggu $remaining detik sebelum memperbarui rekomendasi AI.';
      notifyListeners();
      return;
    }

    _isLoadingAi = true;
    _aiError = null;
    notifyListeners();

    try {
      final fresh = await repository.fetchAiRecommendations(
        preference: preference,
        limit: limit,
      );
      _aiResult = fresh;
      _isAiFromCache = false;
      _lastAiRequestAt = DateTime.now();
      _aiError = null;
      _isLoadingAi = false;
      notifyListeners();
    } on ApiException catch (e) {
      _isLoadingAi = false;
      // Jangan pernah menghapus _aiResult terakhir saat gagal/timeout.
      _aiError = _formatAiError(e, hasCache: _aiResult != null);
      notifyListeners();
    } catch (_) {
      _isLoadingAi = false;
      _aiError = _aiResult != null
          ? 'Koneksi AI sedang bermasalah. Rekomendasi terakhir masih ditampilkan.'
          : 'Gagal memuat rekomendasi AI. Coba lagi.';
      notifyListeners();
    }
  }

  static String _formatAiError(ApiException e, {required bool hasCache}) {
    final suffix = hasCache ? ' Rekomendasi terakhir masih ditampilkan.' : '';
    if (e.isTimeout) {
      return 'Koneksi ke Gemini AI melebihi batas waktu.$suffix';
    }
    if (e.isNetworkError) {
      return 'Tidak dapat terhubung ke server (offline).$suffix';
    }
    if (e.statusCode == 429) {
      return 'Kuota / batas permintaan AI tercapai. Coba lagi nanti.$suffix';
    }
    if (e.statusCode == 401 || e.statusCode == 403) {
      return 'Sesi atau akses layanan AI tidak valid.$suffix';
    }
    if (e.statusCode == 404) {
      return 'Layanan rekomendasi AI tidak ditemukan.$suffix';
    }
    if (e.statusCode == 503) {
      return 'Koneksi AI sedang bermasalah.$suffix';
    }
    return hasCache
        ? 'Koneksi AI sedang bermasalah. Rekomendasi terakhir masih ditampilkan.'
        : e.message;
  }

  /// Memuat rekomendasi terakhir yang tersimpan di PostgreSQL saat Home dibuka
  /// tanpa memanggil Google Gemini.
  Future<void> loadLatestAiRecommendations() async {
    if (_hasLoadedLatestAi || _isLoadingAi) return;
    _hasLoadedLatestAi = true;

    try {
      final latest = await repository.fetchLatestAiRecommendations();
      if (latest != null) {
        _aiResult = latest;
        _isAiFromCache = true;
        notifyListeners();
      }
    } catch (_) {
      // Abaikan bila belum ada riwayat tersimpan atau offline; jangan memanggil Gemini.
    }
  }
}
