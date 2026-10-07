import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/helpers.dart';
import '../../data/models/campaign_model.dart';
import '../../data/services/firestore_service.dart';
import '../widgets/iletisim_sheet.dart';
import '../widgets/primary_button.dart';

/// Alt menüdeki "Kampanyalar" sekmesi.
///
/// 07.10.2026 — Eskiden kartlar alt alta tam metin sıralanıyordu; sayfa bir
/// duyuru listesi gibi duruyordu. Sektördeki uygulamaların "Fırsatlar"
/// sayfalarındaki düzene geçildi: markalı başlık, büyük öne çıkan kampanya,
/// diğerleri için taranabilir kısa kartlar, ayrıntı ise dokununca açılan
/// pencerede (tam metin, varsa kod ve WhatsApp düğmesi).
class KampanyalarScreen extends StatefulWidget {
  const KampanyalarScreen({super.key});

  @override
  State<KampanyalarScreen> createState() => _KampanyalarScreenState();
}

class _KampanyalarScreenState extends State<KampanyalarScreen> {
  late final Stream<List<Campaign>> _akis =
      FirestoreService().getCampaignsStream();

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: StreamBuilder<List<Campaign>>(
          stream: _akis,
          builder: (context, snapshot) {
            final yukleniyor =
                snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData;
            final liste = snapshot.data ?? const <Campaign>[];

            return CustomScrollView(
              slivers: [
                const SliverAppBar(
                  pinned: true,
                  toolbarHeight: 0,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  backgroundColor: AppColors.primary,
                  systemOverlayStyle: SystemUiOverlayStyle.light,
                ),
                SliverToBoxAdapter(
                  child: _Baslik(adet: yukleniyor ? null : liste.length),
                ),
                if (yukleniyor)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (snapshot.hasError || liste.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _BosDurum(hata: snapshot.hasError),
                  )
                else ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: _OneCikanKart(
                        kampanya: liste.first,
                        onTap: () => _ayrintiAc(context, liste.first),
                      ),
                    ),
                  ),
                  if (liste.length > 1) ...[
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                      sliver: SliverToBoxAdapter(
                        child: Text('Tüm fırsatlar',
                            style: AppTextStyles.headingMedium),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverList.separated(
                        itemCount: liste.length - 1,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => _KampanyaSatiri(
                          kampanya: liste[i + 1],
                          onTap: () => _ayrintiAc(context, liste[i + 1]),
                        ),
                      ),
                    ),
                  ],
                  const SliverPadding(
                    // Alt menü ve ortadaki yükseltilmiş düğme için pay.
                    padding: EdgeInsets.fromLTRB(16, 28, 16, 120),
                    sliver: SliverToBoxAdapter(child: _IletisimKarti()),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  void _ayrintiAc(BuildContext context, Campaign k) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _KampanyaAyrintisi(kampanya: k),
    );
  }
}

/// Başlığa göre simge. Modelde simge alanı yok; panelden girilen
/// kampanyalar başlıktaki anahtar sözcüğe göre eşlenir.
IconData _simge(Campaign k) {
  // toLowerCase Türkçe değil: "AKARYAKIT" → "akaryakit" olur, "ı" aranınca
  // eşleşmez. Büyük I/İ önce elle çevrilir.
  final t = '${k.title} ${k.description}'
      .replaceAll('I', 'ı')
      .replaceAll('İ', 'i')
      .toLowerCase();
  // Sıra önemli: "Arkadaşını getir, akaryakıt kazan" gibi metinlerde
  // kampanyanın türünü belirleyen sözcük önce aranır.
  if (t.contains('arkadaş') || t.contains('davet')) {
    return Icons.group_add_rounded;
  }
  if (t.contains('yakıt') || t.contains('benzin') || t.contains('motorin')) {
    return Icons.local_gas_station_rounded;
  }
  if (t.contains('kış') || t.contains('lastik')) return Icons.ac_unit_rounded;
  if (t.contains('aylık') || t.contains('yıllık') || t.contains('uzun')) {
    return Icons.calendar_month_rounded;
  }
  if (t.contains('hafta')) return Icons.weekend_rounded;
  return Icons.local_offer_rounded;
}

Future<void> _whatsapp(BuildContext context, Campaign k) async {
  final ok = await AppHelpers.openWhatsAppWithMessage(k.whatsappMessage);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('WhatsApp bulunamadı veya açılamadı.')),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  Parçalar
// ═══════════════════════════════════════════════════════════

class _Baslik extends StatelessWidget {
  final int? adet;

  const _Baslik({required this.adet});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -30,
            child: Icon(Icons.local_offer_rounded,
                size: 170, color: Colors.white.withValues(alpha: 0.07)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Kampanyalar',
                        style: AppTextStyles.displayMedium
                            .copyWith(color: Colors.white)),
                    const SizedBox(width: 10),
                    if (adet != null && adet! > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('$adet aktif',
                            style: AppTextStyles.caption.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Şenbayrak müşterilerine özel fırsatlar. Ayrıntı için '
                  'kampanyaya dokunun.',
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Listenin ilk kampanyası: büyük, renkli vitrin kartı.
class _OneCikanKart extends StatelessWidget {
  final Campaign kampanya;
  final VoidCallback onTap;

  const _OneCikanKart({required this.kampanya, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final renkler = kampanya.gradientColors;
    // Gölge dış kapta, dokunma efekti içte ve köşelerden kırpılmış;
    // Ink ile çizildiğinde köşelerde gri dikdörtgen kalıyordu.
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: renkler,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: renkler.first.withValues(alpha: 0.30),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                right: -26,
                bottom: -26,
                child: Icon(_simge(kampanya),
                    size: 150, color: Colors.white.withValues(alpha: 0.12)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star_rounded,
                              size: 14, color: renkler.first),
                          const SizedBox(width: 4),
                          Text('ÖNE ÇIKAN',
                              style: AppTextStyles.caption.copyWith(
                                color: renkler.first,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              )),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      kampanya.title,
                      style: AppTextStyles.displayMedium.copyWith(
                        color: Colors.white,
                        fontSize: 23,
                        height: 1.2,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      kampanya.description,
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: Colors.white.withValues(alpha: 0.9)),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Ayrıntıları gör',
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: renkler.first,
                                    fontWeight: FontWeight.w800,
                                  )),
                              const SizedBox(width: 6),
                              Icon(Icons.arrow_forward_rounded,
                                  size: 18, color: renkler.first),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Diğer kampanyalar: renkli simge kutusu + başlık + kısa açıklama.
class _KampanyaSatiri extends StatelessWidget {
  final Campaign kampanya;
  final VoidCallback onTap;

  const _KampanyaSatiri({required this.kampanya, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    colors: kampanya.gradientColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Icon(_simge(kampanya), color: Colors.white, size: 26),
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
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Listenin sonunda: kampanyada aranan yoksa doğrudan iletişim.
class _IletisimKarti extends StatelessWidget {
  const _IletisimKarti();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
                color: AppColors.surface, shape: BoxShape.circle),
            child: const Icon(Icons.support_agent_rounded,
                color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kurumsal ve uzun dönem kiralama',
                    style: AppTextStyles.bodyLarge
                        .copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('Size özel teklif için bize ulaşın.',
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
          TextButton(
            onPressed: () => IletisimSheet.goster(context),
            child: const Text('Ulaşın'),
          ),
        ],
      ),
    );
  }
}

class _BosDurum extends StatelessWidget {
  final bool hata;

  const _BosDurum({required this.hata});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 12, 32, 48),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
                color: AppColors.primaryLight, shape: BoxShape.circle),
            child: Icon(
                hata ? Icons.cloud_off_rounded : Icons.local_offer_outlined,
                color: AppColors.primary,
                size: 32),
          ),
          const SizedBox(height: 16),
          Text(
            hata ? 'Kampanyalar şu an yüklenemedi' : 'Şu an aktif kampanya yok',
            style: AppTextStyles.headingMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            hata
                ? 'İnternet bağlantınızı kontrol edip tekrar deneyin.'
                : 'Yeni fırsatlar eklendiğinde burada göreceksiniz.',
            style: AppTextStyles.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Kampanyaya dokununca açılan pencere: tam metin, kod, WhatsApp.
class _KampanyaAyrintisi extends StatelessWidget {
  final Campaign kampanya;

  const _KampanyaAyrintisi({required this.kampanya});

  @override
  Widget build(BuildContext context) {
    final kod = kampanya.code?.trim() ?? '';
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, kaydirma) => ListView(
        controller: kaydirma,
        padding: EdgeInsets.zero,
        children: [
          Container(
            height: 150,
            decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              gradient: LinearGradient(
                colors: kampanya.gradientColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Stack(
              children: [
                Center(
                  child: Icon(_simge(kampanya),
                      size: 64, color: Colors.white.withValues(alpha: 0.9)),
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
                        color: Colors.white.withValues(alpha: 0.6),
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
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppColors.textPrimary, height: 1.6)),
                if (kod.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _KodKutusu(kod: kod),
                ],
                const SizedBox(height: 24),
                PrimaryButton(
                  label: kampanya.buttonText.trim().isEmpty
                      ? 'WhatsApp\'tan Bilgi Al'
                      : kampanya.buttonText,
                  icon: Icons.chat_rounded,
                  variant: PrimaryButtonVariant.whatsapp,
                  onTap: () => _whatsapp(context, kampanya),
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
        borderRadius: BorderRadius.circular(14),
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
