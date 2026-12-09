import 'package:flutter/material.dart';

import '../../../main.dart';
import '../../../theme/wkm_style.dart';
import '../../orders/views/order_detail_screen.dart';
import '../models/notification.dart';
import '../viewmodels/notification_viewmodel.dart';

class NotificationScreen extends StatefulWidget {
  /// Diberikan oleh tab induk supaya tap notifikasi bisa mengganti tab tanpa
  /// membuat MainNavigation baru dan mereset state halaman lain.
  final ValueChanged<int>? onNavigateTab;
  final NotificationViewModel? viewModel;
  final bool enableAutoPolling;

  const NotificationScreen({
    super.key,
    this.onNavigateTab,
    this.viewModel,
    this.enableAutoPolling = true,
  });

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen>
    with WidgetsBindingObserver {
  late final NotificationViewModel viewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    viewModel = widget.viewModel ?? NotificationViewModel.shared;
    viewModel.addListener(_onNotificationsChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      viewModel.loadNotifications();
      if (widget.enableAutoPolling) {
        viewModel.startPolling();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.enableAutoPolling) return;
    if (state == AppLifecycleState.resumed) {
      viewModel.loadNotifications(silent: true);
      viewModel.startPolling();
    } else {
      viewModel.stopPolling();
    }
  }

  void _onNotificationsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (widget.enableAutoPolling) {
      viewModel.stopPolling();
    }
    viewModel.removeListener(_onNotificationsChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = viewModel.unreadCount;

    return Scaffold(
      backgroundColor: WkmColors.background,
      appBar: AppBar(
        backgroundColor: WkmColors.background,
        foregroundColor: WkmColors.dark,
        elevation: 0,
        leading: wkmBackButton(() => Navigator.pop(context)),
        title: const Text(
          'Notifikasi',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'Tandai semua dibaca',
            onPressed: unreadCount == 0 ? null : _markAllAsRead,
            icon: const Icon(Icons.done_all, color: WkmColors.orange),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: WkmColors.orange,
        onRefresh: () => viewModel.loadNotifications(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          children: [
            if (unreadCount > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '$unreadCount notifikasi belum dibaca',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: WkmColors.muted,
                  ),
                ),
              ),
            if (viewModel.isLoading && viewModel.notifications.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 80),
                child: Center(
                  child: CircularProgressIndicator(color: WkmColors.orange),
                ),
              )
            else if (viewModel.errorMessage != null &&
                viewModel.notifications.isEmpty)
              _buildErrorState(viewModel.errorMessage!)
            else if (viewModel.notifications.isEmpty)
              _buildEmptyState()
            else
              ...viewModel.notifications.map(_buildNotificationItem),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 72),
      child: Column(
        children: [
          const Icon(Icons.wifi_off_rounded, size: 42, color: WkmColors.muted),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: WkmColors.muted,
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () => viewModel.loadNotifications(),
            style: ElevatedButton.styleFrom(
              backgroundColor: WkmColors.orange,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.only(top: 80),
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: WkmColors.softOrange,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_none,
              size: 40,
              color: WkmColors.orange,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Belum ada notifikasi',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: WkmColors.dark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pemberitahuan perubahan status pesananmu akan muncul di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: WkmColors.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationItem(NotificationModel notification) {
    final formattedTime = notification.createdAt.isNotEmpty
        ? wkmFormatOrderDate(notification.createdAt)
        : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: wkmCardDecoration(radius: 12).copyWith(
        color: notification.isRead ? Colors.white : const Color(0xFFFFFBF5),
        border: Border.all(
          color: notification.isRead
              ? WkmColors.border
              : WkmColors.orange.withValues(alpha: 0.4),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _handleNotificationTap(notification),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: notification.iconBgColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    notification.icon,
                    color: notification.iconColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                fontWeight: notification.isRead
                                    ? FontWeight.w500
                                    : FontWeight.bold,
                                color: WkmColors.dark,
                              ),
                            ),
                          ),
                          if (!notification.isRead)
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(left: 6),
                              decoration: const BoxDecoration(
                                color: WkmColors.orange,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        notification.subtitle,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: WkmColors.muted,
                          height: 1.35,
                        ),
                      ),
                      if (notification.orderNumber != null ||
                          formattedTime.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            if (notification.orderNumber != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: WkmColors.softOrange,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  notification.orderNumber!,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: WkmColors.orange,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (formattedTime.isNotEmpty)
                              Expanded(
                                child: Text(
                                  formattedTime,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 10,
                                    color: WkmColors.muted,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _markAllAsRead() async {
    await viewModel.markAllAsRead();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Semua notifikasi ditandai sebagai dibaca.'),
        backgroundColor: WkmColors.success,
      ),
    );
  }

  void _handleNotificationTap(NotificationModel notification) {
    final wasRead = notification.isRead;
    viewModel.markAsRead(notification.id);

    // Jika notifikasi terhubung ke pesanan, buka langsung halaman Detail / Tracking Pesanan.
    if (notification.orderId != null && notification.orderId!.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OrderDetailScreen(orderId: notification.orderId!),
        ),
      );
      return;
    }

    final target = notification.target;
    if (target == 'orders' || target == 'menu') {
      final index = target == 'orders' ? 2 : 1;
      if (widget.onNavigateTab != null) {
        if (context.mounted) Navigator.pop(context);
        widget.onNavigateTab!(index);
        return;
      }

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => MainNavigation(initialIndex: index)),
        (route) => false,
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          wasRead
              ? 'Notifikasi ini sudah dibaca.'
              : 'Notifikasi ditandai sebagai dibaca.',
        ),
        backgroundColor: WkmColors.success,
      ),
    );
  }
}
