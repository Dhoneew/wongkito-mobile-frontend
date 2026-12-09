import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/notification.dart';
import '../repositories/notification_repository.dart';

class NotificationViewModel extends ChangeNotifier {
  static const Duration defaultPollInterval = Duration(seconds: 8);

  final NotificationRepository repository;
  final Duration pollInterval;

  NotificationViewModel(
    this.repository, {
    this.pollInterval = defaultPollInterval,
  });

  /// Instance bersama agar badge notifikasi di Dashboard dan halaman Notifikasi
  /// selalu sinkron.
  static final NotificationViewModel shared = NotificationViewModel(
    NotificationRepository(),
  );

  List<NotificationModel> _notifications = [];
  bool _isLoading = false;
  bool _isFetching = false;
  String? _errorMessage;
  Timer? _pollTimer;

  List<NotificationModel> get notifications =>
      List.unmodifiable(_notifications);

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get unreadCount => _notifications.where((item) => !item.isRead).length;

  Future<void> loadNotifications({bool silent = false}) async {
    if (_isFetching) return;
    _isFetching = true;

    if (!silent && _notifications.isEmpty) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final result = await repository.fetchNotifications();
      _notifications = List<NotificationModel>.from(result.notifications);
      _errorMessage = null;
      _isLoading = false;
      _isFetching = false;
      notifyListeners();
    } on ApiException catch (e) {
      _isLoading = false;
      _isFetching = false;
      if (!silent) {
        _errorMessage = e.message;
      }
      notifyListeners();
    } catch (_) {
      _isLoading = false;
      _isFetching = false;
      if (!silent) {
        _errorMessage = 'Gagal memuat notifikasi. Coba lagi.';
      }
      notifyListeners();
    }
  }

  /// Mulai polling terkontrol saat halaman aktif di foreground.
  void startPolling() {
    if (_pollTimer != null) return;
    _pollTimer = Timer.periodic(pollInterval, (_) {
      loadNotifications(silent: true);
    });
  }

  /// Hentikan polling saat halaman ditutup atau aplikasi masuk background.
  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> markAsRead(String id) async {
    final index = _notifications.indexWhere((item) => item.id == id);
    if (index == -1 || _notifications[index].isRead) return;

    repository.markAsRead(id);
    _notifications[index] = _notifications[index].copyWith(isRead: true);
    notifyListeners();

    try {
      await repository.markAsReadRemote(id);
    } catch (_) {
      // Tetap jaga UI responsif; status baca akan tersinkron lagi pada refresh berikutnya.
    }
  }

  Future<void> markAllAsRead() async {
    if (unreadCount == 0) return;

    repository.markAllAsRead();
    _notifications = _notifications
        .map((item) => item.copyWith(isRead: true))
        .toList();
    notifyListeners();

    try {
      await repository.markAllAsReadRemote();
    } catch (_) {
      // Tetap jaga UI responsif; status baca akan tersinkron lagi pada refresh berikutnya.
    }
  }

  void reset() {
    stopPolling();
    repository.reset();
    _notifications = [];
    _isLoading = false;
    _isFetching = false;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }
}
