class OrderPayment {
  final String id;
  final String method; // 'qris' | 'cash'
  final String provider;
  final String? externalOrderId;
  final String? providerTxId;
  final int amount;
  final String status; // 'pending' | 'paid' | 'failed' | 'expired' | 'cancelled'
  final String? qrString;
  final String? qrImageUrl;
  final String? expiresAt;
  final int remainingSeconds;
  final String? paidAt;
  final String reconciliationStatus;

  const OrderPayment({
    required this.id,
    required this.method,
    required this.provider,
    this.externalOrderId,
    this.providerTxId,
    required this.amount,
    required this.status,
    this.qrString,
    this.qrImageUrl,
    this.expiresAt,
    this.remainingSeconds = 0,
    this.paidAt,
    this.reconciliationStatus = 'none',
  });

  bool get isQris => method == 'qris';
  bool get isQrisDemo => method == 'qris_demo';
  bool get isCash => method == 'cash';
  bool get isPending => status == 'pending';
  bool get isPaid => status == 'paid';
  bool get isExpired => status == 'expired';
  bool get isFailed => status == 'failed';
  bool get isCancelled => status == 'cancelled';

  factory OrderPayment.fromJson(Map<String, dynamic> json) {
    return OrderPayment(
      id: (json['id'] ?? '').toString(),
      method: (json['method'] ?? 'cash').toString(),
      provider: (json['provider'] ?? '').toString(),
      externalOrderId: json['externalOrderId']?.toString(),
      providerTxId: json['providerTxId']?.toString(),
      amount: json['amount'] is num ? (json['amount'] as num).toInt() : 0,
      status: (json['status'] ?? 'pending').toString(),
      qrString: json['qrString']?.toString(),
      qrImageUrl: json['qrImageUrl']?.toString(),
      expiresAt: json['expiresAt']?.toString(),
      remainingSeconds: json['remainingSeconds'] is num
          ? (json['remainingSeconds'] as num).toInt()
          : 0,
      paidAt: json['paidAt']?.toString(),
      reconciliationStatus: (json['reconciliationStatus'] ?? 'none').toString(),
    );
  }
}

class Order {
  final String id;
  final String orderNumber;
  final String items;
  final int price;
  final int subtotal;
  final int tax;
  final int discount;
  final String date;
  final String updatedAt;
  final String status;
  final String backendStatus;
  final String orderType;
  final String tableNumber;
  final String paymentMethod;
  final String note;
  final String paymentStatus;
  final String backendPaymentStatus;
  final String? etaLabel;
  final int? etaMinMinutes;
  final int? etaMaxMinutes;
  final int? etaQueuePosition;
  final List<Map<String, dynamic>> details;
  final OrderPayment? payment;

  const Order({
    required this.id,
    String? orderNumber,
    required this.items,
    required this.price,
    int? subtotal,
    this.tax = 0,
    this.discount = 0,
    required this.date,
    String? updatedAt,
    required this.status,
    String? backendStatus,
    required this.orderType,
    required this.tableNumber,
    required this.paymentMethod,
    required this.note,
    required this.details,
    this.paymentStatus = 'Belum Lunas',
    String? backendPaymentStatus,
    this.etaLabel,
    this.etaMinMinutes,
    this.etaMaxMinutes,
    this.etaQueuePosition,
    this.payment,
  })  : orderNumber = orderNumber ?? id,
        subtotal = subtotal ?? price,
        updatedAt = updatedAt ?? date,
        backendStatus = backendStatus ?? 'pending',
        backendPaymentStatus = backendPaymentStatus ??
            (paymentStatus == 'Lunas' ? 'paid' : 'unpaid');

  bool get isPaid => backendPaymentStatus == 'paid';
  bool get isCancelled => backendStatus == 'cancelled';
  bool get isCompleted => backendStatus == 'completed';
  bool get isTerminal => isCompleted || isCancelled;
  bool get canCancel => backendStatus == 'pending' && !isPaid;

  static String statusLabel(String backendStatus) {
    switch (backendStatus) {
      case 'pending':
        return 'Menunggu';
      case 'accepted':
        return 'Diterima';
      case 'processing':
        return 'Sedang Diproses';
      case 'ready':
        return 'Siap Diambil';
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return backendStatus;
    }
  }

  static String paymentStatusLabel(String backendPaymentStatus) {
    return backendPaymentStatus == 'paid' ? 'Lunas' : 'Belum Lunas';
  }

  static String orderTypeLabel(String backendOrderType) {
    return backendOrderType == 'takeaway' ? 'Take Away' : 'Dine-in';
  }

  static String paymentMethodLabel(String backendMethod) {
    if (backendMethod == 'qris_demo') return 'QRIS Demo';
    if (backendMethod == 'qris') return 'QRIS';
    return 'Bayar di Kasir';
  }

  static String _formatDate(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year} $hh:$mm';
  }

  factory Order.fromBackendJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final details = <Map<String, dynamic>>[];
    var totalQty = 0;

    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is! Map) continue;
        final itemMap = raw.map((k, v) => MapEntry(k.toString(), v));
        final menuRaw = itemMap['menuItem'];
        final menuMap = menuRaw is Map
            ? menuRaw.map((k, v) => MapEntry(k.toString(), v))
            : const <String, dynamic>{};
        final qty =
            itemMap['quantity'] is num ? (itemMap['quantity'] as num).toInt() : 1;
        final unitPrice =
            menuMap['price'] is num ? (menuMap['price'] as num).toInt() : 0;
        totalQty += qty;

        details.add({
          'menuItemId': (menuMap['id'] ?? '').toString(),
          'menuName': (menuMap['name'] ?? 'Menu').toString(),
          'menuImage': (menuMap['image'] ?? '').toString(),
          'price': unitPrice,
          'quantity': qty,
          'sugarLevel': '-',
          'extraShot': false,
          'temperature': '-',
          'subtotal': unitPrice * qty,
          'note': (itemMap['notes'] ?? '').toString(),
        });
      }
    }

    final backendStatus = (json['status'] ?? 'pending').toString();
    final backendPaymentStatus =
        (json['paymentStatus'] ?? 'unpaid').toString();
    final backendOrderType = (json['orderType'] ?? 'dine_in').toString();
    final backendPaymentMethod = (json['paymentMethod'] ?? 'cash').toString();
    final paymentRaw = json['payment'];
    final payment = paymentRaw is Map
        ? OrderPayment.fromJson(
            paymentRaw.map((k, v) => MapEntry(k.toString(), v)),
          )
        : null;

    final etaRaw = json['estimatedTime'];
    final etaMap = etaRaw is Map
        ? etaRaw.map((k, v) => MapEntry(k.toString(), v))
        : null;

    final createdFormatted = _formatDate((json['createdAt'] ?? '').toString());
    final updatedRaw = (json['updatedAt'] ?? '').toString();
    final updatedFormatted = updatedRaw.isNotEmpty
        ? _formatDate(updatedRaw)
        : createdFormatted;

    return Order(
      id: (json['id'] ?? '').toString(),
      orderNumber: (json['orderNumber'] ?? json['id'] ?? '').toString(),
      items: '$totalQty Item',
      price: json['total'] is num ? (json['total'] as num).toInt() : 0,
      subtotal: json['subtotal'] is num ? (json['subtotal'] as num).toInt() : 0,
      tax: json['tax'] is num ? (json['tax'] as num).toInt() : 0,
      discount: json['discount'] is num ? (json['discount'] as num).toInt() : 0,
      date: createdFormatted,
      updatedAt: updatedFormatted,
      status: statusLabel(backendStatus),
      backendStatus: backendStatus,
      orderType: orderTypeLabel(backendOrderType),
      tableNumber: (json['tableNumber'] ?? '').toString(),
      paymentMethod: paymentMethodLabel(backendPaymentMethod),
      note: (json['notes'] ?? '').toString(),
      paymentStatus: paymentStatusLabel(backendPaymentStatus),
      backendPaymentStatus: backendPaymentStatus,
      etaLabel: etaMap?['label']?.toString(),
      etaMinMinutes: etaMap?['minMinutes'] is num
          ? (etaMap!['minMinutes'] as num).toInt()
          : null,
      etaMaxMinutes: etaMap?['maxMinutes'] is num
          ? (etaMap!['maxMinutes'] as num).toInt()
          : null,
      etaQueuePosition: etaMap?['queuePosition'] is num
          ? (etaMap!['queuePosition'] as num).toInt()
          : null,
      details: details,
      payment: payment,
    );
  }
}
