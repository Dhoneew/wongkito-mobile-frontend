import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/app_services.dart';
import '../../../core/network/json_parser.dart';
import '../models/notification.dart';

class NotificationRepository {
  static const bool isBackendEndpointAvailable = true;

  final ApiClient? _customClient;
  final List<NotificationModel> _notifications = [];

  NotificationRepository({ApiClient? apiClient}) : _customClient = apiClient;

  ApiClient get _client => _customClient ?? AppServices.apiClient;

  List<NotificationModel> getNotifications() {
    return List.unmodifiable(_notifications);
  }

  /// GET /api/customer/notifications — mengambil notifikasi milik pelanggan login.
  Future<({List<NotificationModel> notifications, int unreadCount})>
      fetchNotifications({int limit = 50}) async {
    try {
      final map = await _client.getMap(
        '/api/customer/notifications',
        query: {'limit': limit},
        authenticated: true,
      );
      final rawList = JsonParser.asList(map['notifications']);
      final items = rawList
          .map((e) => NotificationModel.fromJson(JsonParser.asMap(e)))
          .where((n) => n.id.isNotEmpty)
          .toList();

      _notifications
        ..clear()
        ..addAll(items);

      final rawUnread = map['unreadCount'];
      final unread = rawUnread is num
          ? rawUnread.toInt()
          : int.tryParse((rawUnread ?? '').toString()) ??
              items.where((n) => !n.isRead).length;
      return (notifications: List<NotificationModel>.unmodifiable(items), unreadCount: unread);
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        _notifications.clear();
        return (notifications: const <NotificationModel>[], unreadCount: 0);
      }
      rethrow;
    }
  }

  /// PATCH /api/customer/notifications/:id/read
  Future<void> markAsReadRemote(String id) async {
    markAsRead(id);
    await _client.patch(
      '/api/customer/notifications/$id/read',
      authenticated: true,
    );
  }

  /// POST /api/customer/notifications/read-all
  Future<void> markAllAsReadRemote() async {
    markAllAsRead();
    await _client.post(
      '/api/customer/notifications/read-all',
      authenticated: true,
    );
  }

  void markAsRead(String id) {
    final index = _notifications.indexWhere((item) => item.id == id);
    if (index == -1 || _notifications[index].isRead) return;
    _notifications[index] = _notifications[index].copyWith(isRead: true);
  }

  void markAllAsRead() {
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
  }

  void reset() {
    _notifications.clear();
  }
}
