import 'package:car_rental_mvp/data/hazir_gorseller.dart';
import 'package:car_rental_mvp/data/models/campaign_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/helpers.dart';
import 'arac_gorseli.dart';
import 'primary_button.dart';
import 'tasarim.dart';

/// Kampanyanın ortak görünümleri: fotoğraflı kart, liste satırı ve
/// ayrıntı penceresi. Ana sayfadaki şerit ile Kampanyalar sekmesi aynı
/// parçaları kullanır.
///
/// 07.10.2026 — Eskiden ana sayfadaki kart dokununca doğrudan WhatsApp'ı
/// açıyor, Kampanyalar sekmesindeki ayrıntı penceresini açıyordu; aynı
/// kampanya iki yerde farklı davranıyordu. Her kampanya da panelde seçilen
/// ayrı bir renkli degradeyle çiziliyordu. Artık her kampanya fotoğraflı
/// ve marka lacivertiyle, dokununca her yerde aynı pencere açılır.
class CampaignCard extends StatelessWidget {
  final Campaign campaign;

  /// Kampanyalar sekmesindeki büyük "öne çıkan" biçim.
  final bool oneCikan;
  final double? width;
  final double height;

  const CampaignCard({
    super.key,
    required this.campaign,
    this.oneCikan = false,
    this.width,
    this.height = 190,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Tasarim.kartKose),
        child: Material(
          color: AppColors.primaryDark,
          child: InkWell(
            onTap: () => KampanyaAyrintisi.goster(context, campaign),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AracGorseli(HazirGorseller.kampanya(campaign)),
                // Yazının okunması için alttan koyulaşan lacivert.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.15, 1],
                      colors: [Color(0x00001A4D), Color(0xE6001A4D)],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(oneCikan ? 18 : 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Rozet(metin: oneCikan ? 'ÖNE ÇIKAN' : 'KAMPANYA'),
                      const Spacer(),
                      Text(
                        campaign.title,
                        style: (oneCikan
                                ? AppTextStyles.headingLarge
                                : AppTextStyles.headingMedium)
                            .copyWith(color: Colors.white, height: 1.2),
                        maxLines: oneCikan ? 3 : 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        campaign.description,
                        style: AppTextStyles.bodySmall.copyWith(
                            color: Colors.white.withValues(alpha: 0.85)),
                        maxLines: oneCikan ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (oneCikan) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text('Ayrıntıları gör',
                                style: AppTextStyles.bodyMedium.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(width: 4),
                            const Icon(Icons.arrow_forward_rounded,
                                size: 18, color: Colors.white),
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
}

class _Rozet extends StatelessWidget {
  final String metin;

  const _Rozet({required this.metin});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(metin,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
            fontSize: 10,
          )),
    );
  }
}

/// Kampanyalar sekmesindeki liste satırı: küçük fotoğraf + başlık + özet.
class KampanyaSatiri extends StatelessWidget {
  final Campaign kampanya;

  const KampanyaSatiri({super.key, required this.kampanya});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: Tasarim.kart(),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => KampanyaAyrintisi.goster(context, kampanya),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(Tasarim.kucukKose),
                  child: SizedBox(
                    width: 84,
                    height: 72,
                    child: AracGorseli(HazirGorseller.kampanya(kampanya)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(kampanya.title,
                          style: AppTextStyles.bodyLarge
                              .copyWith(fontWeight: FontWeight.w800),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(kampanya.description,
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.textSecondary),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kampanyaya dokununca açılan pencere: fotoğraf, tam metin, kod, WhatsApp.
class KampanyaAyrintisi extends StatelessWidget {
  final Campaign kampanya;

  const KampanyaAyrintisi({super.key, required this.kampanya});

  static Future<void> goster(BuildContext context, Campaign k) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      clipBehavior: Clip.antiAlias,
      builder: (_) => KampanyaAyrintisi(kampanya: k),
    );
  }

  Future<void> _whatsapp(BuildContext context) async {
    final ok = await AppHelpers.openWhatsAppWithMessage(kampanya.whatsappMessage);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('WhatsApp bulunamadı veya açılamadı.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final kod = kampanya.code?.trim() ?? '';
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, kaydirma) => ListView(
        controller: kaydirma,
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 210,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AracGorseli(HazirGorseller.kampanya(kampanya)),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x66000000), Color(0x00000000)],
                      stops: [0, 0.4],
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
                20, 20, 20, MediaQuery.of(context).padding.bottom + 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(kampanya.title, style: AppTextStyles.displayMedium),
                const SizedBox(height: 10),
                Text(kampanya.description,
                    style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimary, height: 1.6)),
                if (kod.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _KodKutusu(kod: kod),
                ],
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'WhatsApp\'tan Bilgi Al',
                  icon: Icons.chat_rounded,
                  variant: PrimaryButtonVariant.whatsapp,
                  onTap: () => _whatsapp(context),
                ),
                const SizedBox(height: 10),
                Text(
                  'Kampanya koşulları ve geçerlilik için ekibimiz size '
                  'WhatsApp\'tan bilgi verir.',
                  style: AppTextStyles.caption,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KodKutusu extends StatelessWidget {
  final String kod;

  const _KodKutusu({required this.kod});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(Tasarim.kucukKose),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('KAMPANYA KODU', style: AppTextStyles.labelMedium),
                Text(kod,
                    style: AppTextStyles.headingMedium
                        .copyWith(letterSpacing: 1.5)),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: kod));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Kod kopyalandı.')),
                );
              }
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Kopyala'),
          ),
        ],
      ),
    );
  }
}
