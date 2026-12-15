import 'package:flutter/material.dart';

import '../../../data/order_store.dart';
import '../../../theme/wkm_style.dart';
import '../../../widgets/wkm_network_image.dart';
import '../../menu/models/promo.dart';
import '../../orders/models/cart_item.dart';
import '../../orders/views/cart_screen.dart';

class PromoDetailScreen extends StatelessWidget {
  final Promo? promo;

  const PromoDetailScreen({super.key, this.promo});

  static const Color orange = WkmColors.orange;
  static const Color bg = WkmColors.background;
  static const Color dark = WkmColors.dark;

  @override
  Widget build(BuildContext context) {
    final activePromo = promo;
    if (activePromo == null) {
      return Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.5,
          leading: wkmBackButton(() => Navigator.pop(context)),
          title: const Text(
            'Detail Promo',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: dark,
            ),
          ),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Promo tidak tersedia atau sudah berakhir.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: WkmColors.muted,
              ),
            ),
          ),
        ),
      );
    }

    final orderViewModel = OrderStore.instance.viewModel;
    final canOrder = activePromo.isAvailable &&
        activePromo.items.isNotEmpty &&
        activePromo.items.every((i) => i.isAvailable && i.stock >= i.quantity);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 240,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          WkmImage(
                            image: activePromo.image,
                            fit: BoxFit.cover,
                            fallbackIcon: Icons.local_offer,
                            fallbackIconSize: 72,
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.65),
                                  Colors.black.withValues(alpha: 0.15),
                                  Colors.black.withValues(alpha: 0.25),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            left: 12,
                            child: IconButton(
                              onPressed: () => Navigator.pop(context),
                              tooltip: 'Kembali',
                              icon: const Icon(
                                Icons.arrow_back_ios_new,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                          const Positioned(
                            top: 20,
                            left: 55,
                            child: Text(
                              'Detail Promo',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(0, -12),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                        decoration: const BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(18),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activePromo.title,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: dark,
                              ),
                            ),
                            if (activePromo.subtitle.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                activePromo.subtitle,
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12.5,
                                  color: WkmColors.muted,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Text(
                                  wkmRupiah(activePromo.promoPrice),
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                    color: orange,
                                  ),
                                ),
                                if (activePromo.normalPrice >
                                    activePromo.promoPrice) ...[
                                  const SizedBox(width: 10),
                                  Text(
                                    wkmRupiah(activePromo.normalPrice),
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      color: WkmColors.muted,
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                ],
                                if (activePromo.discountPercent > 0) ...[
                                  const SizedBox(width: 8),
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
                                      '-${activePromo.discountPercent}%',
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: orange,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (activePromo.description.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                activePromo.description,
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12.5,
                                  color: dark,
                                  height: 1.45,
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            const Text(
                              'Isi Paket Promo',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: dark,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...activePromo.items.map(
                              (item) => Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: WkmColors.border),
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: WkmImage(
                                        image: item.image,
                                        width: 48,
                                        height: 48,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${item.quantity}x ${item.name}',
                                            style: const TextStyle(
                                              fontFamily: 'Poppins',
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: dark,
                                            ),
                                          ),
                                          Text(
                                            item.isAvailable &&
                                                    item.stock >= item.quantity
                                                ? 'Tersedia · stok ${item.stock}'
                                                : 'Stok tidak mencukupi',
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 11,
                                              color: item.isAvailable &&
                                                      item.stock >=
                                                          item.quantity
                                                  ? WkmColors.muted
                                                  : WkmColors.danger,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: WkmColors.border)),
              ),
              child: wkmPrimaryButton(
                label: canOrder ? 'Ambil Promo' : 'Promo Sedang Tidak Tersedia',
                onPressed: canOrder
                    ? () {
                        orderViewModel.addItem(
                          CartItem(
                            promoId: activePromo.id,
                            menuName: activePromo.title,
                            menuImage: activePromo.image,
                            price: activePromo.promoPrice,
                            sugarLevel: '-',
                            extraShot: false,
                            temperature: '-',
                            quantity: 1,
                          ),
                        );
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                '${activePromo.title} ditambahkan ke keranjang.',
                              ),
                              backgroundColor: WkmColors.dark,
                              action: SnackBarAction(
                                label: 'Lihat Keranjang',
                                textColor: orange,
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const CartScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                          );
                      }
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
