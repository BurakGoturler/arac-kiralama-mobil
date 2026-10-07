import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import 'primary_button.dart';

/// Uygulamanın ortak yapı taşları.
///
/// 07.10.2026 — Ekranlar ayrı ayrı yazıldığı için aynı şey her yerde başka
/// görünüyordu: Ana Sayfa ve Kampanyalar'da mavi başlık farklı yükseklikte
/// bitiyor, Blog / Favoriler / Hesabım'da düz beyaz başlık vardı; bölüm
/// başlıkları, boş durumlar ve bağlantı listeleri her ekranda farklıydı.
/// Kullanıcının gördüğü bütün ana ekranlar artık bu dosyadaki parçalarla
/// kuruluyor. Yeni bir ekran yazarken önce buraya bakın.
class Tasarim {
  Tasarim._();

  // Köşe yarıçapları: küçük öğe / kart / büyük kart ve alt pencere.
  static const double kucukKose = 12;
  static const double kartKose = 20;
  static const double buyukKose = 28;

  static const double kenar = 16;

  /// Bütün beyaz kartların süslemesi.
  static BoxDecoration kart({Color renk = AppColors.surface}) => BoxDecoration(
        color: renk,
        borderRadius: BorderRadius.circular(kartKose),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      );

  /// Mavi başlığın altına binen kartın süslemesi (daha belirgin gölge).
  static BoxDecoration binenKart() => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(kartKose),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      );
}

/// Ana sekmelerin (Ana Sayfa, Kampanyalar, Blog, Favoriler, Hesabım) ortak
/// iskeleti: sabit mavi durum çubuğu şeridi, mavi başlık, başlığın altına
/// binen kart, içerik ve alt menü payı.
class SekmeIskeleti extends StatelessWidget {
  final String baslik;
  final String? aciklama;
  final List<Widget> eylemler;

  /// Mavi alanın içinde, açıklamanın altında (ör. arama kutusu).
  final Widget? altIcerik;

  /// Mavi alanın alt kenarına yarı yarıya binen beyaz kart.
  final Widget binenKart;

  /// Kartın iç boşluğu. Kendi kenarı olan içerik (ör. fotoğraflı kampanya
  /// kartı) için sıfır verilir.
  final EdgeInsets binenKartBoslugu;
  final bool binenKartSuslemesi;

  final List<Widget> slivers;
  final ScrollViewKeyboardDismissBehavior klavye;

  const SekmeIskeleti({
    super.key,
    required this.baslik,
    this.aciklama,
    this.eylemler = const [],
    this.altIcerik,
    required this.binenKart,
    this.binenKartBoslugu = const EdgeInsets.all(16),
    this.binenKartSuslemesi = true,
    this.slivers = const [],
    this.klavye = ScrollViewKeyboardDismissBehavior.manual,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: CustomScrollView(
          keyboardDismissBehavior: klavye,
          slivers: [
            // Durum çubuğunun arkasında sabit mavi şerit. Olmadan aşağı
            // kaydırınca beyaz saat/pil simgeleri açık zeminde kayboluyordu.
            const SliverAppBar(
              pinned: true,
              toolbarHeight: 0,
              elevation: 0,
              scrolledUnderElevation: 0,
              backgroundColor: AppColors.primary,
              systemOverlayStyle: SystemUiOverlayStyle.light,
            ),
            SliverToBoxAdapter(
              child: _MaviBaslik(
                baslik: baslik,
                aciklama: aciklama,
                eylemler: eylemler,
                altIcerik: altIcerik,
                binenKart: Container(
                  margin: const EdgeInsets.symmetric(horizontal: Tasarim.kenar),
                  padding: binenKartBoslugu,
                  decoration: binenKartSuslemesi ? Tasarim.binenKart() : null,
                  child: binenKart,
                ),
              ),
            ),
            ...slivers,
            // Alt menü ve ortadaki yükseltilmiş Araçlar düğmesi için pay.
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
      ),
    );
  }
}

class _MaviBaslik extends StatelessWidget {
  final String baslik;
  final String? aciklama;
  final List<Widget> eylemler;
  final Widget? altIcerik;
  final Widget binenKart;

  const _MaviBaslik({
    required this.baslik,
    required this.aciklama,
    required this.eylemler,
    required this.altIcerik,
    required this.binenKart,
  });

  static const _koyu = AppColors.primaryDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary, _koyu],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Stack(
            children: [
              // Arka plandaki soluk daireler — düz mavi bloğu canlandırır.
              const Positioned(
                  right: -60, top: -40, child: _Daire(boyut: 200, opak: 0.08)),
              const Positioned(
                  left: -40, bottom: -70, child: _Daire(boyut: 160, opak: 0.06)),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(child: MarkaSatiri()),
                        ...eylemler,
                      ],
                    ),
                    const SizedBox(height: 22),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(
                        baslik,
                        style: AppTextStyles.displayMedium.copyWith(
                          color: Colors.white,
                          fontSize: 26,
                          height: 1.2,
                        ),
                      ),
                    ),
                    if (aciklama != null) ...[
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          aciklama!,
                          style: AppTextStyles.bodyMedium.copyWith(
                              color: Colors.white.withValues(alpha: 0.82)),
                        ),
                      ),
                    ],
                    if (altIcerik != null) ...[
                      const SizedBox(height: 18),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: altIcerik!,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        // Kart mavi alanın altına yarı yarıya biner; mavi alan her sekmede
        // kartın üst yarısında, aynı yuvarlaklıkla biter.
        Stack(
          children: [
            Container(
              height: 48,
              decoration: const BoxDecoration(
                color: _koyu,
                borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(Tasarim.buyukKose)),
              ),
            ),
            binenKart,
          ],
        ),
      ],
    );
  }
}

class _Daire extends StatelessWidget {
  final double boyut;
  final double opak;

  const _Daire({required this.boyut, required this.opak});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: boyut,
      height: boyut,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: opak),
      ),
    );
  }
}

/// Mavi zemin üstünde logo + "Şenbayrak / Araç Kiralama".
class MarkaSatiri extends StatelessWidget {
  const MarkaSatiri({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Image.asset('assets/images/logo_isaret.png'),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Şenbayrak',
                  style: AppTextStyles.headingMedium.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w800)),
              Text('Araç Kiralama',
                  style: AppTextStyles.bodySmall
                      .copyWith(color: Colors.white70)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Mavi başlıktaki sağ üst düğme (Giriş, Çıkış, Yönetim…).
class BaslikDugmesi extends StatelessWidget {
  final IconData ikon;
  final String etiket;
  final VoidCallback onTap;

  /// true ise yalnızca simge gösterilir, etiket ipucu olur.
  final bool yalnizSimge;

  const BaslikDugmesi({
    super.key,
    required this.ikon,
    required this.etiket,
    required this.onTap,
    this.yalnizSimge = false,
  });

  @override
  Widget build(BuildContext context) {
    if (yalnizSimge) {
      return IconButton(
        onPressed: onTap,
        tooltip: etiket,
        icon: Icon(ikon, color: Colors.white),
      );
    }
    return TextButton.icon(
      onPressed: onTap,
      style: TextButton.styleFrom(foregroundColor: Colors.white),
      icon: Icon(ikon, size: 18),
      label: Text(etiket),
    );
  }
}

/// Bölüm başlığı: "Kampanyalar · Tümü", "Araçlar (19)", "Özellikler".
class BolumBasligi extends StatelessWidget {
  final String baslik;
  final int? sayi;
  final String? eylem;
  final VoidCallback? onEylem;
  final EdgeInsets bosluk;

  const BolumBasligi(
    this.baslik, {
    super.key,
    this.sayi,
    this.eylem,
    this.onEylem,
    this.bosluk = const EdgeInsets.fromLTRB(Tasarim.kenar, 24, 8, 12),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: bosluk,
      child: SizedBox(
        height: 36,
        child: Row(
          children: [
            Text(baslik, style: AppTextStyles.headingMedium),
            if (sayi != null) ...[
              const SizedBox(width: 6),
              Text('($sayi)', style: AppTextStyles.bodyMedium),
            ],
            const Spacer(),
            if (eylem != null)
              TextButton(
                onPressed: onEylem,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(eylem!),
                    const SizedBox(width: 2),
                    const Icon(Icons.chevron_right_rounded, size: 18),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Boş ya da hata durumu: simge dairesi, başlık, açıklama, isteğe bağlı
/// düğme. Kart içinde ya da sayfa ortasında aynı görünür.
class BosDurum extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String aciklama;
  final String? eylem;
  final VoidCallback? onEylem;

  const BosDurum({
    super.key,
    required this.ikon,
    required this.baslik,
    required this.aciklama,
    this.eylem,
    this.onEylem,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
                color: AppColors.primaryLight, shape: BoxShape.circle),
            child: Icon(ikon, color: AppColors.primary, size: 30),
          ),
          const SizedBox(height: 14),
          Text(baslik,
              style: AppTextStyles.headingMedium, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(aciklama,
              style: AppTextStyles.bodyMedium, textAlign: TextAlign.center),
          if (eylem != null) ...[
            const SizedBox(height: 18),
            PrimaryButton(
              label: eylem!,
              variant: PrimaryButtonVariant.outlined,
              height: 48,
              onTap: onEylem,
            ),
          ],
        ],
      ),
    );
  }
}

/// Başlıklı, beyaz, köşeleri yuvarlak bağlantı grubu (ayarlar listesi).
class MenuGrubu extends StatelessWidget {
  final String? baslik;
  final List<MenuSatiri> satirlar;

  const MenuGrubu({super.key, this.baslik, required this.satirlar});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (baslik != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(baslik!.toUpperCase(),
                style: AppTextStyles.labelMedium.copyWith(letterSpacing: 1)),
          ),
        Container(
          decoration: Tasarim.kart(),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < satirlar.length; i++) ...[
                if (i > 0)
                  const Divider(
                      height: 1, indent: 60, color: AppColors.divider),
                satirlar[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class MenuSatiri extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String? altBaslik;
  final VoidCallback? onTap;
  final bool tehlikeli;
  final Widget? sag;

  const MenuSatiri({
    super.key,
    required this.ikon,
    required this.baslik,
    this.altBaslik,
    this.onTap,
    this.tehlikeli = false,
    this.sag,
  });

  @override
  Widget build(BuildContext context) {
    final renk = tehlikeli ? AppColors.error : AppColors.primary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: renk.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(ikon, size: 19, color: renk),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(baslik,
                        style: AppTextStyles.bodyLarge.copyWith(
                          fontWeight: FontWeight.w600,
                          color: tehlikeli
                              ? AppColors.error
                              : AppColors.textPrimary,
                        )),
                    if (altBaslik != null)
                      Text(altBaslik!, style: AppTextStyles.bodySmall),
                  ],
                ),
              ),
              sag ??
                  (onTap == null
                      ? const SizedBox.shrink()
                      : const Icon(Icons.chevron_right_rounded,
                          color: AppColors.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}
