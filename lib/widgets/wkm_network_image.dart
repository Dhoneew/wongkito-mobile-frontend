import 'package:flutter/material.dart';

import '../core/network/app_services.dart';
import '../theme/wkm_style.dart';

/// Menampilkan gambar dari URL/path backend (`http://`, `https://`, `/uploads/...`)
/// atau asset lokal (`assets/...`) dengan fallback aman agar tidak crash.
class WkmImage extends StatelessWidget {
  final String image;
  final double? width;
  final double? height;
  final BoxFit fit;
  final IconData fallbackIcon;
  final double fallbackIconSize;

  const WkmImage({
    super.key,
    required this.image,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackIcon = Icons.local_cafe,
    this.fallbackIconSize = 36,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = image.trim();
    if (trimmed.isEmpty) return _fallback();

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Image.network(
        trimmed,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }

    if (trimmed.startsWith('/')) {
      final resolved = AppServices.config.resolve(trimmed).toString();
      return Image.network(
        resolved,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }

    return Image.asset(
      trimmed,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => _fallback(),
    );
  }

  Widget _fallback() {
    return Container(
      width: width,
      height: height,
      color: WkmColors.softOrange,
      alignment: Alignment.center,
      child: Icon(
        fallbackIcon,
        size: fallbackIconSize,
        color: WkmColors.orange,
      ),
    );
  }
}
