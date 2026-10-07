import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Araç (ve kampanya) görselini çizer: ağ adresi ya da `assets/` yolu.
///
/// Uygulamada görsel dört ayrı yerde, her birinde farklı yer tutucu ve
/// hata görünümüyle çiziliyordu. Tek bileşen: yüklenirken soluk zemin,
/// görsel yoksa ya da açılamazsa aynı araba simgesi.
class AracGorseli extends StatelessWidget {
  final String kaynak;
  final BoxFit fit;
  final double? width;
  final double? height;

  const AracGorseli(
    this.kaynak, {
    super.key,
    this.fit = BoxFit.cover,
    this.width = double.infinity,
    this.height = double.infinity,
  });

  @override
  Widget build(BuildContext context) {
    if (kaynak.trim().isEmpty) return _yerTutucu();
    if (kaynak.startsWith('assets/')) {
      return Image.asset(
        kaynak,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, __, ___) => _yerTutucu(),
      );
    }
    return CachedNetworkImage(
      imageUrl: kaynak,
      fit: fit,
      width: width,
      height: height,
      fadeInDuration: const Duration(milliseconds: 200),
      placeholder: (_, __) => Container(
        width: width,
        height: height,
        color: AppColors.inputFill,
      ),
      errorWidget: (_, __, ___) => _yerTutucu(),
    );
  }

  Widget _yerTutucu() => Container(
        width: width,
        height: height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primaryLight, AppColors.inputFill],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: Icon(Icons.directions_car_rounded,
              size: 56, color: AppColors.primary.withValues(alpha: 0.3)),
        ),
      );
}
