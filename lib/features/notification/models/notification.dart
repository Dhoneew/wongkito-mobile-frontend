import 'package:flutter/material.dart';

import '../../../theme/wkm_style.dart';

class NotificationModel {
  final String id;
  final IconData icon;
  final Color iconBgColor;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool isPromo;
  final bool isRead;

  /// Tujuan opsional: 'orders', 'menu', atau null bila tidak ada halaman tujuan.
  final String? target;

  /// Data relasi pesanan dari backend (`customer_notifications`).
  final String? orderId;
  final String? orderNumber;
  final String? orderStatus;
  final String type;
  final String createdAt;

  const NotificationModel({
    required this.id,
    required this.icon,
    required this.iconBgColor,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.isPromo = false,
    this.isRead = false,
    this.target,
    this.orderId,
    this.orderNumber,
    this.orderStatus,
    this.type = 'order_status',
    this.createdAt = '',
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final status = (json['orderStatus'] ?? json['order_status'] ?? '')
        .toString()
        .toLowerCase();
    final style = _styleForStatus(status);
    final rawOrderId = json['orderId'] ?? json['order_id'];
    final rawOrderNumber = json['orderNumber'] ?? json['order_number'];
    final orderId = rawOrderId == null || rawOrderId.toString().trim().isEmpty
        ? null
        : rawOrderId.toString().trim();
    final orderNumber =
        rawOrderNumber == null || rawOrderNumber.toString().trim().isEmpty
            ? null
            : rawOrderNumber.toString().trim();

    return NotificationModel(
      id: (json['id'] ?? '').toString(),
      icon: style.icon,
      iconBgColor: style.bg,
      iconColor: style.fg,
      title: (json['title'] ?? 'Pembaruan Pesanan').toString(),
      subtitle: (json['message'] ?? json['subtitle'] ?? '').toString(),
      isPromo: (json['type'] ?? '') == 'promo',
      isRead: json['isRead'] == true || json['is_read'] == true,
      target: orderId != null ? 'orders' : null,
      orderId: orderId,
      orderNumber: orderNumber,
      orderStatus: status.isEmpty ? null : status,
      type: (json['type'] ?? 'order_status').toString(),
      createdAt: (json['createdAt'] ?? json['created_at'] ?? '').toString(),
    );
  }

  static ({IconData icon, Color bg, Color fg}) _styleForStatus(String status) {
    switch (status) {
      case 'accepted':
        return (
          icon: Icons.receipt_long_rounded,
          bg: WkmColors.softOrange,
          fg: WkmColors.orange,
        );
      case 'processing':
        return (
          icon: Icons.local_cafe_rounded,
          bg: const Color(0xFFEFF6FF),
          fg: const Color(0xFF2563EB),
        );
      case 'ready':
        return (
          icon: Icons.notifications_active_rounded,
          bg: const Color(0xFFECFDF5),
          fg: WkmColors.success,
        );
      case 'completed':
        return (
          icon: Icons.check_circle_rounded,
          bg: const Color(0xFFECFDF5),
          fg: WkmColors.success,
        );
      case 'cancelled':
        return (
          icon: Icons.cancel_rounded,
          bg: WkmColors.dangerSoft,
          fg: WkmColors.danger,
        );
      default:
        return (
          icon: Icons.notifications_rounded,
          bg: WkmColors.softOrange,
          fg: WkmColors.orange,
        );
    }
  }

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      id: id,
      icon: icon,
      iconBgColor: iconBgColor,
      iconColor: iconColor,
      title: title,
      subtitle: subtitle,
      isPromo: isPromo,
      isRead: isRead ?? this.isRead,
      target: target,
      orderId: orderId,
      orderNumber: orderNumber,
      orderStatus: orderStatus,
      type: type,
      createdAt: createdAt,
    );
  }
}
