import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_theme.dart';

/// Giriş, üyelik, şifre sıfırlama ve e-posta doğrulama ekranlarının ortak
/// iskeleti: arkada sessiz, döngülü video; üstte marka ve başlık; altta
/// beyaz, yuvarlak köşeli form kartı.
///
/// Sektördeki uygulamaların (Turo, Getaround, Sixt) karşılama ekranlarındaki
/// düzen: tam ekran görsel/video, üstünde koyu degrade ve markalı başlık,
/// form ise alttan çıkan bir kartta. Klavye açılınca kart yukarı kayar,
/// video yerinde kalır.
class GirisKabugu extends StatelessWidget {
  /// Koyu alanda, kartın üstünde duran içerik (başlık, alt başlık).
  final Widget baslik;

  /// Beyaz kartın içeriği.
  final Widget icerik;

  /// Sol üstte geri düğmesi gösterilsin mi (yalnızca geri gidilebiliyorsa).
  final bool geriDugmesi;

  /// Marka satırı (logo + Şenbayrak) gösterilsin mi.
  final bool marka;

  const GirisKabugu({
    super.key,
    required this.baslik,
    required this.icerik,
    this.geriDugmesi = true,
    this.marka = true,
  });

  @override
  Widget build(BuildContext context) {
    final geriGidebilir = geriDugmesi && Navigator.of(context).canPop();
    final altBosluk = MediaQuery.of(context).padding.bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Video üzerinde saat ve pil simgeleri beyaz olsun.
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.surface,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: Stack(
          children: [
            const Positioned.fill(child: GirisArkaplani()),
            SafeArea(
              bottom: false,
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 20, 0),
                          child: Row(
                            children: [
                              if (geriGidebilir) ...[
                                _CamDugme(
                                  simge: Icons.arrow_back_rounded,
                                  ipucu: 'Geri',
                                  onTap: () => Navigator.of(context).maybePop(),
                                ),
                                const SizedBox(width: 12),
                              ] else
                                const SizedBox(width: 8),
                              if (marka) const Expanded(child: GirisMarkasi()),
                            ],
                          ),
                        ),
                        // Başlık, kartın hemen üstüne yaslanır; ekran
                        // uzunsa aradaki boşluğu video doldurur.
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomLeft,
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(24, 28, 24, 24),
                              child: baslik,
                            ),
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.fromLTRB(
                              24, 12, 24, altBosluk + 20),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(32)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.18),
                                blurRadius: 30,
                                offset: const Offset(0, -6),
                              ),
                            ],
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Center(
                                    child: Container(
                                      width: 40,
                                      height: 4,
                                      margin:
                                          const EdgeInsets.only(bottom: 20),
                                      decoration: BoxDecoration(
                                        color: AppColors.divider,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ),
                                  icerik,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Koyu zemin üstünde logo + "Şenbayrak / Araç Kiralama".
class GirisMarkasi extends StatelessWidget {
  const GirisMarkasi({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Image.asset('assets/images/logo_isaret_beyaz.png',
            width: 40, height: 40),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Şenbayrak',
                style: AppTextStyles.headingMedium.copyWith(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                )),
            Text('ARAÇ KİRALAMA',
                style: AppTextStyles.caption.copyWith(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.6,
                  fontSize: 10,
                )),
          ],
        ),
      ],
    );
  }
}

/// Koyu alandaki büyük başlık + açıklama.
class GirisBasligi extends StatelessWidget {
  final String baslik;
  final String? aciklama;

  const GirisBasligi({super.key, required this.baslik, this.aciklama});

  static const _golge = [
    Shadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 2)),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(baslik,
            style: AppTextStyles.displayLarge.copyWith(
              color: Colors.white,
              fontSize: 30,
              height: 1.15,
              shadows: _golge,
            )),
        if (aciklama != null) ...[
          const SizedBox(height: 8),
          Text(aciklama!,
              style: AppTextStyles.bodyMedium.copyWith(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 14.5,
                shadows: _golge,
              )),
        ],
      ],
    );
  }
}

/// Kartın içindeki hata kutusu.
class GirisHataKutusu extends StatelessWidget {
  final String mesaj;

  const GirisHataKutusu({super.key, required this.mesaj});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded,
              size: 18, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(mesaj,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                )),
          ),
        ],
      ),
    );
  }
}

/// Şifre alanı: göster/gizle düğmeli.
class SifreAlani extends StatefulWidget {
  final TextEditingController kontrolcu;
  final String etiket;
  final String? Function(String?)? dogrulayici;
  final TextInputAction eylem;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? otomatikDoldurma;

  const SifreAlani({
    super.key,
    required this.kontrolcu,
    this.etiket = 'Şifre',
    this.dogrulayici,
    this.eylem = TextInputAction.done,
    this.onSubmitted,
    this.otomatikDoldurma = const [AutofillHints.password],
  });

  @override
  State<SifreAlani> createState() => _SifreAlaniState();
}

class _SifreAlaniState extends State<SifreAlani> {
  bool _gizli = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.kontrolcu,
      obscureText: _gizli,
      textInputAction: widget.eylem,
      onFieldSubmitted: widget.onSubmitted,
      autofillHints: widget.otomatikDoldurma,
      validator: widget.dogrulayici,
      decoration: InputDecoration(
        labelText: widget.etiket,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          tooltip: _gizli ? 'Şifreyi göster' : 'Şifreyi gizle',
          onPressed: () => setState(() => _gizli = !_gizli),
          icon: Icon(_gizli
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined),
        ),
      ),
    );
  }
}

/// "veya" yazılı ince ayraç.
class VeyaAyraci extends StatelessWidget {
  const VeyaAyraci({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.divider, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('veya', style: AppTextStyles.bodySmall),
        ),
        const Expanded(child: Divider(color: AppColors.divider, thickness: 1)),
      ],
    );
  }
}

/// Video üzerinde yarı saydam yuvarlak düğme.
class _CamDugme extends StatelessWidget {
  final IconData simge;
  final String ipucu;
  final VoidCallback onTap;

  const _CamDugme(
      {required this.simge, required this.ipucu, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.16),
      shape: CircleBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.25))),
      child: IconButton(
        tooltip: ipucu,
        onPressed: onTap,
        icon: Icon(simge, color: Colors.white, size: 22),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  Arka plan videosu
// ═══════════════════════════════════════════════════════════

/// Giriş ekranlarının ortak video denetleyicisi.
///
/// Giriş → Üye Ol → Şifremi Unuttum ekranları üst üste açıldığında her biri
/// kendi videosunu başlatsaydı geçişte video baştan başlar ve aynı anda iki
/// çözücü çalışırdı. Tek denetleyici sayaçla paylaşılır; son ekran
/// kapanınca serbest bırakılır.
class GirisVideosu {
  GirisVideosu._();

  static const String yol = 'assets/video/giris_arkaplan.mp4';
  static const String kapak = 'assets/video/giris_arkaplan_kapak.jpg';

  static VideoPlayerController? _denetleyici;
  static int _kullanan = 0;

  static VideoPlayerController al() {
    _kullanan++;
    final mevcut = _denetleyici;
    if (mevcut != null) return mevcut;

    final yeni = VideoPlayerController.asset(
      yol,
      // Sessiz arka plan videosu kullanıcının dinlediği müziği
      // durdurmasın (Android ses odağı / iOS ses oturumu).
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _denetleyici = yeni;
    yeni.initialize().then((_) async {
      await yeni.setVolume(0);
      await yeni.setLooping(true);
      await yeni.play();
    }).catchError((Object e) {
      // Video çözülemezse kapak görseli kalır; ekran yine kullanılabilir.
      debugPrint('Giriş videosu açılamadı: $e');
    });
    return yeni;
  }

  static void birak() {
    _kullanan--;
    if (_kullanan > 0) return;
    _kullanan = 0;
    final eski = _denetleyici;
    _denetleyici = null;
    eski?.dispose();
  }
}

/// Video + kapak görseli + okunabilirlik için koyu degrade.
class GirisArkaplani extends StatefulWidget {
  const GirisArkaplani({super.key});

  @override
  State<GirisArkaplani> createState() => _GirisArkaplaniState();
}

class _GirisArkaplaniState extends State<GirisArkaplani> {
  VideoPlayerController? _denetleyici;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Sistem ayarlarında "animasyonları kaldır" açıksa video oynatılmaz,
    // yalnızca kapak görseli gösterilir (erişilebilirlik ve pil).
    if (_denetleyici == null && !MediaQuery.of(context).disableAnimations) {
      _denetleyici = GirisVideosu.al();
    }
  }

  @override
  void dispose() {
    if (_denetleyici != null) GirisVideosu.birak();
    super.dispose();
  }

  /// Videonun kapladığı yükseklik (ekranın oranı).
  ///
  /// Eskiden video tüm ekranı kaplıyordu; form kartı alt yarıyı örttüğü
  /// için sahnenin anlamlı kısmı (müşteri, anahtar) kartın arkasında
  /// kalıyor, üstte yalnızca gökyüzü/ağaç görünüyordu. Video artık 4:5,
  /// yalnızca üst bölgede ve konular karenin üst kısmına kesildi
  /// (kaynakta anahtar karenin tam ortasındaydı, başlığın arkasına
  /// düşüyordu).
  static const double _videoOrani = 0.58;

  static const Color _zemin = Color(0xFF001A4D);

  @override
  Widget build(BuildContext context) {
    final d = _denetleyici;
    return LayoutBuilder(builder: (context, kisit) {
      final yukseklik = kisit.maxHeight * _videoOrani;
      return Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: _zemin)),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: yukseklik,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(GirisVideosu.kapak,
                    fit: BoxFit.cover, alignment: Alignment.topCenter),
                if (d != null)
                  ValueListenableBuilder<VideoPlayerValue>(
                    valueListenable: d,
                    builder: (context, deger, _) {
                      final hazir =
                          deger.isInitialized && deger.size.width > 0;
                      return AnimatedOpacity(
                        opacity: hazir && deger.isPlaying ? 1 : 0,
                        duration: const Duration(milliseconds: 400),
                        child: hazir
                            ? FittedBox(
                                fit: BoxFit.cover,
                                alignment: Alignment.topCenter,
                                clipBehavior: Clip.hardEdge,
                                child: SizedBox(
                                  width: deger.size.width,
                                  height: deger.size.height,
                                  child: VideoPlayer(d),
                                ),
                              )
                            : const SizedBox.shrink(),
                      );
                    },
                  ),
                // Üstte marka satırı, altta başlık okunsun; ortası
                // olabildiğince açık kalsın ki sahne görünsün.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      // Video karelerinde sahne üst %72'de, altı _zemin
                      // renginde dolgu. Konu (anahtar teslimi) marka satırı
                      // ile başlık arasında açık kalır; başlığın arkası ve
                      // dolgu sınırı lacivertle örtülür.
                      stops: const [0, 0.18, 0.42, 0.68, 0.74],
                      colors: [
                        Colors.black.withValues(alpha: 0.55),
                        Colors.black.withValues(alpha: 0.05),
                        Colors.transparent,
                        _zemin.withValues(alpha: 0.85),
                        _zemin,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}
