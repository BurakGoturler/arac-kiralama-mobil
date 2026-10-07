import 'package:cached_network_image/cached_network_image.dart';
import 'package:car_rental_mvp/data/services/firestore_service.dart';
import 'package:car_rental_mvp/data/models/vehicle.dart';
import 'package:car_rental_mvp/ui/widgets/date_selector.dart';
import 'package:car_rental_mvp/ui/widgets/primary_button.dart';
import 'package:flutter/material.dart';

import 'package:car_rental_mvp/data/models/user_model.dart';
import 'package:car_rental_mvp/data/models/pickup_location_model.dart';
import 'package:car_rental_mvp/data/services/auth_service.dart';
import 'package:car_rental_mvp/ui/screens/auth/login_screen.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/legal_texts.dart';
import '../../core/navigation/app_page_route.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/helpers.dart';

class VehicleDetailScreen extends StatefulWidget {
  final Vehicle vehicle;
  final DateTime? startDate;
  final DateTime? endDate;

  const VehicleDetailScreen({
    super.key,
    required this.vehicle,
    this.startDate,
    this.endDate,
  });

  @override
  State<VehicleDetailScreen> createState() => _VehicleDetailScreenState();
}

class _VehicleDetailScreenState extends State<VehicleDetailScreen> {
  DateTime? _startDate;
  DateTime? _endDate;
  int _activeImageIndex = 0;
  bool _isReserving = false;

  /// Galeri kapanınca üst çubukta araç adı gösterilir.
  final ScrollController _kaydirma = ScrollController();
  bool _baslikGorunur = false;

  Vehicle get v => widget.vehicle;

  @override
  void initState() {
    super.initState();
    _startDate = widget.startDate;
    _endDate = widget.endDate;
    _kaydirma.addListener(() {
      final gorunur = _kaydirma.offset > 260;
      if (gorunur != _baslikGorunur) setState(() => _baslikGorunur = gorunur);
    });
  }

  @override
  void dispose() {
    _kaydirma.dispose();
    super.dispose();
  }

  int get _totalDays => _startDate != null && _endDate != null
      ? AppHelpers.daysBetween(_startDate!, _endDate!)
      : 0;

  double get _totalPrice => _totalDays * v.dailyPrice;

  /// Yönetim panelindeki "Müsait — Kiralamaya açık mı?" anahtarı.
  /// Eskiden yalnızca kaydediliyor, müşteri tarafında hiç okunmuyordu;
  /// kiralamaya kapatılmış araç için de talep gönderilebiliyordu.
  bool get _canReserve =>
      v.isAvailable && _startDate != null && _endDate != null && _totalDays > 0;

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();

    // Teslim tarihinin alt sınırı, alım tarihinin ERTESİ günüdür.
    //
    // Eskiden alım günüyle aynı gün seçilebiliyordu; süre 0 gün çıkıyor ve
    // rezervasyon butonu hiçbir açıklama yapmadan kilitli kalıyordu.
    // Kullanıcı nedenini anlayamıyordu. Artık seçilemeyen gün takvimde
    // baştan pasif görünüyor.
    final firstDate =
        isStart ? now : (_startDate?.add(const Duration(days: 1)) ?? now);
    final initialDate = isStart
        ? (_startDate ?? now)
        : (_endDate ?? firstDate.add(const Duration(days: 1)));

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(firstDate)
          ? firstDate.add(const Duration(days: 1))
          : initialDate,
      firstDate: firstDate,
      lastDate: DateTime(now.year + 1),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            surface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null && !_endDate!.isAfter(picked)) {
            _endDate = null;
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _reserve() async {
    if (!v.isAvailable) {
      _uyariGoster('Bu araç şu an kiralamaya kapalı.');
      return;
    }
    if (!_canReserve) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Lütfen kiralama tarihlerini seçin.',
            style: AppTextStyles.bodyMedium.copyWith(color: Colors.white),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      );
      return;
    }

    // ── Login kontrolü ──
    final authService = AuthService();
    if (!authService.isLoggedIn) {
      _showLoginRequiredDialog();
      return;
    }

    // Buradan sonrası ağ çağrısı içerir. Buton kilitlenmezse kullanıcı
    // yavaş bağlantıda üst üste dokunur ve birden fazla onay akışı açılır.
    setState(() => _isReserving = true);
    try {
      // Email doğrulama kontrolü.
      // reloadUser ağ ister; bağlantı yoksa istisna fırlatır. Eskiden
      // yakalanmadığı için buton hiçbir geri bildirim vermeden ölüyordu.
      try {
        await authService.reloadUser();
      } catch (_) {
        if (!mounted) return;
        _uyariGoster(
            'Bağlantı kurulamadı. İnternetinizi kontrol edip tekrar deneyin.');
        return;
      }

      if (!mounted) return;
      if (!authService.isEmailVerified) {
        _uyariGoster(
            'Rezervasyon için e-posta adresinizi doğrulamanız gerekiyor.');
        return;
      }

      // Kullanıcı profil bilgilerini çek
      final AppUser? userProfile;
      try {
        userProfile = await authService.getCurrentUserProfile();
      } catch (_) {
        if (!mounted) return;
        _uyariGoster('Kullanıcı bilgileri alınamadı. Tekrar deneyin.');
        return;
      }

      if (!mounted) return;
      if (userProfile == null) {
        _uyariGoster('Kullanıcı bilgileri alınamadı.');
        return;
      }

      // ── KVKK açık rıza ──
      // 12.09.2026 — Rıza kontrolü BURADAN KALDIRILDI.
      //
      // Eskiden rezervasyon formunu açmanın ön şartıydı; rezervasyonun tek
      // yolu WhatsApp olduğu için bu, hizmeti açık rıza şartına bağlıyordu.
      // KVKK m.3/1-a (özgür irade), m.4/2-a (dürüstlük) ve m.4/2-ç
      // (ölçülülük) bakımından rızayı sakatlayan kurgu buydu.
      //
      // 14.09.2026 — Rezervasyon yalnızca WhatsApp'tan yürüyor ve bu
      // aktarım rızaya değil standart sözleşmeye dayanıyor; rıza hiçbir
      // aşamada sorulmuyor. Bkz. _ReservationFormSheetState._whatsappIleGonder.
      if (!mounted) return;

      // Bottom sheet aç — alım yeri seçimi + onay
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => _ReservationFormSheet(
          vehicleName: v.fullName,
          startDate: _startDate!,
          endDate: _endDate!,
          user: userProfile!,
        ),
      );
    } finally {
      if (mounted) setState(() => _isReserving = false);
    }
  }

  /// Ekranın altında tek tip uyarı gösterir.
  void _uyariGoster(String mesaj) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          mesaj,
          style: AppTextStyles.bodyMedium.copyWith(color: Colors.white),
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }

  void _showLoginRequiredDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Giriş Gerekli'),
        content: const Text(
          'Rezervasyon yapabilmek için üye girişi yapmanız gerekiyor.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.sayfayaGit(const LoginScreen());
            },
            child: const Text('Giriş Yap'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          CustomScrollView(
            controller: _kaydirma,
            slivers: [
              _DetailSliverAppBar(
                vehicle: v,
                activeImageIndex: _activeImageIndex,
                baslikGorunur: _baslikGorunur,
                onImageChange: (i) => setState(() => _activeImageIndex = i),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _VehicleInfoSection(vehicle: v),
                      const SizedBox(height: 18),
                      _FiyatKutulari(vehicle: v),
                      const _Ayrac(),
                      _SpecsGridSection(vehicle: v),
                      if (v.features.isNotEmpty) ...[
                        const _Ayrac(),
                        _FeaturesSection(vehicle: v),
                      ],
                      const _Ayrac(),
                      DateSelector(
                        startDate: _startDate,
                        endDate: _endDate,
                        onSelectStart: () => _pickDate(isStart: true),
                        onSelectEnd: () => _pickDate(isStart: false),
                      ),
                      const _Ayrac(),
                      const _NasilCalisir(),
                      const SizedBox(height: 150), // Alt çubuk için boşluk
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _ReservationBar(
              vehicle: v,
              totalDays: _totalDays,
              totalPrice: _totalPrice,
              canReserve: _canReserve,
              isReserving: _isReserving,
              onReserve: _reserve,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailSliverAppBar extends StatelessWidget {
  final Vehicle vehicle;
  final int activeImageIndex;
  final bool baslikGorunur;
  final void Function(int) onImageChange;

  const _DetailSliverAppBar({
    required this.vehicle,
    required this.activeImageIndex,
    required this.baslikGorunur,
    required this.onImageChange,
  });

  @override
  Widget build(BuildContext context) {
    final ustBosluk = MediaQuery.of(context).padding.top;
    return SliverAppBar(
      expandedHeight: 330 + ustBosluk * 0.3,
      pinned: true,
      stretch: false, // Olası jest çakışmalarını önlemek için false yapıldı
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      // Galeri kaydırılıp kapanınca araç adı başlıkta görünür; açıkken
      // fotoğrafın üstünde yazı durmasın.
      title: AnimatedOpacity(
        opacity: baslikGorunur ? 1 : 0,
        duration: const Duration(milliseconds: 180),
        child: Text(
          vehicle.fullName,
          style: AppTextStyles.headingMedium,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: _YuvarlakDugme(
          simge: Icons.arrow_back_rounded,
          ipucu: 'Geri',
          golge: !baslikGorunur,
          onTap: () => Navigator.pop(context),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: _DetailFavoriteButton(vehicleId: vehicle.id),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [StretchMode.zoomBackground],
        background: Stack(
          children: [
            // Görseli hiç yüklenmemiş araçlar için yer tutucu.
            //
            // İçe aktarma betiği görselleri boş bırakıyor (ilan görselleri
            // dışarıdan çekilemiyor), bu yüzden fotoğraf yüklenene kadar
            // galeri boş kalıyor. Boş bir PageView çökmez ama detay
            // ekranının üst yarısı bomboş bir alan olarak görünür ve
            // uygulama bozuk sanılır.
            if (vehicle.galleryPaths.isEmpty)
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primaryLight, AppColors.background],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.directions_car_rounded,
                          size: 84,
                          color: AppColors.primary.withValues(alpha: 0.35)),
                      const SizedBox(height: 6),
                      Text('Fotoğraf yakında', style: AppTextStyles.bodySmall),
                    ],
                  ),
                ),
              )
            else
              PageView.builder(
                itemCount: vehicle.galleryPaths.length,
                onPageChanged: onImageChange,
                itemBuilder: (_, i) {
                  final imagePath = vehicle.galleryPaths[i];
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => context.sayfayaGit(
                        FullScreenImageViewer(
                          imagePaths: vehicle.galleryPaths,
                          initialIndex: i,
                        ),
                        tamEkranDiyalog: true,
                      ),
                      child: Hero(
                        tag: imagePath,
                        child: CachedNetworkImage(
                          imageUrl: imagePath,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          placeholder: (context, url) => Container(
                            color: AppColors.background,
                            child: const Center(
                                child:
                                    CircularProgressIndicator(strokeWidth: 2)),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: AppColors.background,
                            child: const Icon(Icons.directions_car,
                                size: 64, color: AppColors.textMuted),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            // Üstte geri/favori düğmeleri, altta sayaç okunsun.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, 0.25, 0.7, 1.0],
                      colors: [
                        Colors.black.withValues(alpha: 0.25),
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.35),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Galerinin altındaki yuvarlak köşe: içerik, fotoğrafın
            // üstüne binen beyaz bir kart gibi başlar (ana sayfadaki tarih
            // kartıyla aynı dil). Sabit başlık sonraki içeriğin üstüne
            // çizildiği için köşe içerikte değil burada.
            Positioned(
              left: 0,
              right: 0,
              bottom: -1,
              child: Container(
                height: 28,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
              ),
            ),
            if (vehicle.galleryPaths.length > 1)
              Positioned(
                bottom: 40,
                right: 16,
                child: IgnorePointer(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.photo_library_outlined,
                            size: 13, color: Colors.white),
                        const SizedBox(width: 5),
                        Text(
                          '${activeImageIndex + 1} / ${vehicle.galleryPaths.length}',
                          style: AppTextStyles.caption.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Galerinin üstündeki beyaz yuvarlak düğme.
class _YuvarlakDugme extends StatelessWidget {
  final IconData simge;
  final String ipucu;
  final bool golge;
  final VoidCallback onTap;

  const _YuvarlakDugme({
    required this.simge,
    required this.ipucu,
    required this.golge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: ipucu,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: golge
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Icon(simge, color: AppColors.textPrimary, size: 20),
        ),
      ),
    );
  }
}

class FullScreenImageViewer extends StatefulWidget {
  final List<String> imagePaths;
  final int initialIndex;

  const FullScreenImageViewer({
    super.key,
    required this.imagePaths,
    required this.initialIndex,
  });

  @override
  State<FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<FullScreenImageViewer> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.initialIndex);
    _currentIndex = widget.initialIndex;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.imagePaths.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            itemBuilder: (context, index) {
              return InteractiveViewer(
                panEnabled: true,
                minScale: 1.0,
                maxScale: 4.0,
                boundaryMargin: const EdgeInsets.all(80),
                clipBehavior: Clip.none,
                child: Center(
                  child: Hero(
                    tag: widget.imagePaths[index],
                    child: CachedNetworkImage(
                      imageUrl: widget.imagePaths[index],
                      fit: BoxFit.contain,
                      placeholder: (context, url) =>
                          const Center(child: CircularProgressIndicator()),
                      errorWidget: (context, url, error) => const Icon(
                          Icons.broken_image,
                          color: Colors.white54,
                          size: 48),
                    ),
                  ),
                ),
              );
            },
          ),
          Positioned(
            top: 40,
            right: 20,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 30),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          if (widget.imagePaths.length > 1)
            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(widget.imagePaths.length, (i) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _currentIndex == i ? 12 : 8,
                    height: _currentIndex == i ? 12 : 8,
                    decoration: BoxDecoration(
                      color: _currentIndex == i
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.5),
                      shape: BoxShape.circle,
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}

/// Bölümler arası ince çizgi. Eskiden her bölüm gölgeli ayrı bir karttı;
/// gri zemin üstünde art arda dört kart, sayfayı form gibi gösteriyordu.
class _Ayrac extends StatelessWidget {
  const _Ayrac();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 20),
      child: Divider(height: 1, thickness: 1, color: AppColors.divider),
    );
  }
}

class _VehicleInfoSection extends StatelessWidget {
  final Vehicle vehicle;

  const _VehicleInfoSection({required this.vehicle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppHelpers.buyukHarf(vehicle.brand),
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.6,
          ),
        ),
        const SizedBox(height: 4),
        Text(vehicle.name, style: AppTextStyles.displayMedium),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Etiket(metin: vehicle.category),
            if (vehicle.year > 0) _Etiket(metin: '${vehicle.year} model'),
            _Etiket(
              metin: vehicle.isAvailable ? 'Müsait' : 'Kiralamaya kapalı',
              simge: vehicle.isAvailable
                  ? Icons.check_circle_rounded
                  : Icons.block_rounded,
              renk: vehicle.isAvailable ? AppColors.success : AppColors.error,
            ),
          ],
        ),
      ],
    );
  }
}

class _Etiket extends StatelessWidget {
  final String metin;
  final IconData? simge;
  final Color? renk;

  const _Etiket({required this.metin, this.simge, this.renk});

  @override
  Widget build(BuildContext context) {
    final r = renk ?? AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: renk == null ? AppColors.inputFill : r.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (simge != null) ...[
            Icon(simge, size: 13, color: r),
            const SizedBox(width: 4),
          ],
          Text(metin,
              style: AppTextStyles.bodySmall.copyWith(
                color: r,
                fontWeight: FontWeight.w700,
              )),
        ],
      ),
    );
  }
}

/// Günlük / Aylık / Yıllık fiyatlar yan yana. Tanımsız tür "Teklif alın"
/// yazar; başka bir fiyattan hesaplanmaz (bkz. Vehicle.fiyat).
class _FiyatKutulari extends StatelessWidget {
  final Vehicle vehicle;

  const _FiyatKutulari({required this.vehicle});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final tur in FiyatTuru.values) ...[
          if (tur != FiyatTuru.gunluk) const SizedBox(width: 8),
          Expanded(
            child: _FiyatKutusu(
              etiket: tur.etiket,
              fiyat: vehicle.fiyat(tur),
              vurgulu: tur == FiyatTuru.gunluk,
            ),
          ),
        ],
      ],
    );
  }
}

class _FiyatKutusu extends StatelessWidget {
  final String etiket;
  final double fiyat;
  final bool vurgulu;

  const _FiyatKutusu({
    required this.etiket,
    required this.fiyat,
    required this.vurgulu,
  });

  @override
  Widget build(BuildContext context) {
    final tanimli = fiyat > 0;
    final yaziRengi = vurgulu ? Colors.white : AppColors.textPrimary;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 12),
      decoration: BoxDecoration(
        color: vurgulu ? AppColors.primary : AppColors.inputFill,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiket,
              style: AppTextStyles.caption.copyWith(
                color: vurgulu
                    ? Colors.white.withValues(alpha: 0.8)
                    : AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              )),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              tanimli ? AppHelpers.formatPrice(fiyat) : 'Teklif alın',
              style: tanimli
                  ? AppTextStyles.priceSmall.copyWith(color: yaziRengi)
                  : AppTextStyles.bodyMedium
                      .copyWith(color: yaziRengi, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecsGridSection extends StatelessWidget {
  final Vehicle vehicle;

  const _SpecsGridSection({required this.vehicle});

  @override
  Widget build(BuildContext context) {
    // Değeri boş olan özellik gösterilmez.
    //
    // İçe aktarılan filoda "Motor" alanı bilerek boş: kaynak veri gerçek
    // motor hacmi değil, ilan sitesinin arama filtresi aralığıydı ve bazı
    // araçlarda açıkça yanlıştı (BMW 520i ve Mitsubishi L200 için
    // "1.4 - 1.6 L"). Boş bırakılan alanı "Motor: —" diye göstermek yerine
    // kutucuk hiç çizilmiyor. Doğru değer panelden girilirse kendiliğinden
    // görünür hâle gelir.
    final specs = [
      _SpecItem(
          icon: Icons.settings_rounded,
          label: 'Vites',
          value: vehicle.transmission),
      _SpecItem(
          icon: Icons.local_gas_station_rounded,
          label: 'Yakıt',
          value: vehicle.fuelType),
      _SpecItem(
          icon: Icons.airline_seat_recline_normal_rounded,
          label: 'Koltuk',
          value: vehicle.seats > 0 ? '${vehicle.seats} kişilik' : ''),
      _SpecItem(
          icon: Icons.speed_rounded, label: 'Motor', value: vehicle.engineSize),
    ].where((s) => s.value.trim().isNotEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Özellikler', style: AppTextStyles.headingMedium),
        const SizedBox(height: 14),
        // Değer iki satıra inen hücre varsa diğerleri de aynı boyda kalsın.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < specs.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _SpecGridCell(spec: specs[i])),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SpecItem {
  final IconData icon;
  final String label;
  final String value;

  const _SpecItem(
      {required this.icon, required this.label, required this.value});
}

class _SpecGridCell extends StatelessWidget {
  final _SpecItem spec;

  const _SpecGridCell({required this.spec});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.inputBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Icon(spec.icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(height: 8),
          Text(
            spec.value,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          Text(spec.label,
              style: AppTextStyles.caption, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _FeaturesSection extends StatelessWidget {
  final Vehicle vehicle;

  const _FeaturesSection({required this.vehicle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ekipmanlar', style: AppTextStyles.headingMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: vehicle.features
              .map(
                (f) => Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.inputFill,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check_rounded,
                          size: 15, color: AppColors.primary),
                      const SizedBox(width: 6),
                      // Panelden tek satırda uzun metin girilebiliyor;
                      // Flexible olmadan çip ekran dışına taşıyordu.
                      Flexible(
                        child: Text(
                          f,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

/// Kiralamanın üç adımı. Müşteri rezervasyonun uygulama içinde
/// tamamlanmadığını, talebin WhatsApp'tan gittiğini baştan bilsin.
class _NasilCalisir extends StatelessWidget {
  const _NasilCalisir();

  @override
  Widget build(BuildContext context) {
    const adimlar = [
      (
        Icons.event_available_rounded,
        'Tarihleri seçin',
        'Alış ve teslim gününü belirleyin.'
      ),
      (
        Icons.chat_rounded,
        'WhatsApp\'tan talep gönderin',
        'Bilgileriniz mesaja hazır eklenir, siz yalnızca gönderirsiniz.'
      ),
      (
        Icons.key_rounded,
        'Aracınızı teslim alın',
        'Sözleşme, kimlik ve ehliyetinizle teslimde yapılır.'
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Nasıl kiralarım?', style: AppTextStyles.headingMedium),
        const SizedBox(height: 14),
        for (var i = 0; i < adimlar.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == adimlar.length - 1 ? 0 : 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: i == 1
                        ? AppColors.whatsapp.withValues(alpha: 0.12)
                        : AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(adimlar[i].$1,
                      size: 18,
                      color:
                          i == 1 ? AppColors.whatsappDark : AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(adimlar[i].$2,
                          style: AppTextStyles.bodyLarge
                              .copyWith(fontWeight: FontWeight.w700)),
                      Text(adimlar[i].$3, style: AppTextStyles.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ReservationBar extends StatelessWidget {
  final Vehicle vehicle;
  final int totalDays;
  final double totalPrice;
  final bool canReserve;
  final bool isReserving;
  final VoidCallback onReserve;

  const _ReservationBar({
    required this.vehicle,
    required this.totalDays,
    required this.totalPrice,
    required this.canReserve,
    required this.isReserving,
    required this.onReserve,
  });

  @override
  Widget build(BuildContext context) {
    final gunlukTanimli = vehicle.dailyPrice > 0;
    final toplamVar = canReserve && totalDays > 0 && gunlukTanimli;

    final String ustSatir;
    final String anaSatir;
    if (toplamVar) {
      ustSatir =
          '$totalDays gün · ${AppHelpers.formatPrice(vehicle.dailyPrice)} × $totalDays';
      anaSatir = AppHelpers.formatPrice(totalPrice);
    } else if (gunlukTanimli) {
      ustSatir = 'Günlük';
      anaSatir = AppHelpers.formatPrice(vehicle.dailyPrice);
    } else {
      ustSatir = 'Fiyat';
      anaSatir = 'Teklif alın';
    }

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        16,
        MediaQuery.of(context).padding.bottom + 14,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.divider)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(ustSatir,
                        style: AppTextStyles.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(anaSatir,
                          style: AppTextStyles.price.copyWith(fontSize: 22)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              PrimaryButton(
                label: 'WhatsApp ile Kirala',
                icon: Icons.chat_rounded,
                variant: PrimaryButtonVariant.whatsapp,
                isFullWidth: false,
                height: 52,
                isLoading: isReserving,
                onTap: canReserve ? onReserve : null,
              ),
            ],
          ),
          if (!canReserve) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  vehicle.isAvailable
                      ? Icons.info_outline_rounded
                      : Icons.block_rounded,
                  size: 14,
                  color: vehicle.isAvailable
                      ? AppColors.textMuted
                      : AppColors.error,
                ),
                const SizedBox(width: 6),
                Text(
                  vehicle.isAvailable
                      ? 'Devam etmek için kiralama tarihlerini seçin'
                      : 'Bu araç şu an kiralamaya kapalı',
                  style: AppTextStyles.caption.copyWith(
                    color: vehicle.isAvailable
                        ? AppColors.textMuted
                        : AppColors.error,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ReservationFormSheet extends StatefulWidget {
  final String vehicleName;
  final DateTime startDate;
  final DateTime endDate;
  final AppUser user;

  const _ReservationFormSheet({
    required this.vehicleName,
    required this.startDate,
    required this.endDate,
    required this.user,
  });

  @override
  State<_ReservationFormSheet> createState() => _ReservationFormSheetState();
}

class _ReservationFormSheetState extends State<_ReservationFormSheet> {
  final FirestoreService _firestoreService = FirestoreService();
  final _formKey = GlobalKey<FormState>();

  /// T.C. Kimlik No İSTEĞE BAĞLIDIR. Hiçbir yere kaydedilmez; yalnızca
  /// WhatsApp mesajına eklenir.
  ///
  /// Zorunlu olmaktan çıkarılma gerekçesi: sözleşme zaten şubede, kimlik
  /// belgesi ibraz edilerek kurulur. Talep aşamasında kimlik numarası
  /// istemek KVKK m.4/2-ç ölçülülük ilkesiyle bağdaşmaz ve yurt dışına
  /// aktarılan veri kümesini gereksiz büyütür.
  final _tcController = TextEditingController();

  int _selectedNumberIndex = 0;
  PickupLocation? _selectedPickupLocation;
  bool _isSending = false;

  @override
  void dispose() {
    _tcController.dispose();
    super.dispose();
  }

  /// Rezervasyon ekranının ön kontrolü.
  bool _formHazir() {
    if (!_formKey.currentState!.validate()) return false;
    if (_selectedPickupLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen alım yeri seçin.')),
      );
      return false;
    }
    return true;
  }

  /// Talebi yönetim panelinin takip kaydına yazar (T.C. Kimlik No KAYDEDİLMEZ).
  Future<void> _talebiKaydet() {
    final selectedNumber = AppConstants.whatsappNumbers[_selectedNumberIndex];
    return _firestoreService
        .addWhatsAppLog(
          customerName: widget.user.name,
          customerSurname: widget.user.surname,
          customerPhone: widget.user.phone,
          vehicleName: widget.vehicleName,
          startDate: AppHelpers.formatDate(widget.startDate),
          endDate: AppHelpers.formatDate(widget.endDate),
          phoneNumber: selectedNumber['phone']!,
          phoneLabel: selectedNumber['label']!,
          pickupLocation: _selectedPickupLocation!.name,
          userId: widget.user.uid,
        )
        .timeout(const Duration(seconds: 15));
  }

  // ── Rezervasyon: YALNIZCA WhatsApp ──────────────────────────────
  //
  // 14.09.2026 — Şirket kararı: kiralama talepleri yalnızca WhatsApp
  // hattından alınır. 12 Eylül'de eklenen uygulama içi "Talebi Gönder"
  // kanalı ve gönderim anında sorulan açık rıza kaldırıldı.
  //
  // Rıza bilerek SORULMUYOR. WhatsApp tek kanal olunca aktarım rızaya
  // dayanamaz: rıza hizmetin şartı hâline gelir ve geçersiz sayılır (avukat
  // KVKK analizi 02 numaralı bulgu). Dayanak Kurul standart sözleşmesidir,
  // bkz. SirketBilgileri.whatsappAktarimDayanagi. Rızayı "ek güvence" diye
  // yine sormak da yanlış olurdu: başka bir hukuki sebep varken rıza istemek,
  // kişiyi reddederse işlemenin duracağına inandırarak yanıltır.
  Future<void> _whatsappIleGonder() async {
    if (!_formHazir()) return;

    setState(() => _isSending = true);

    final selectedNumber = AppConstants.whatsappNumbers[_selectedNumberIndex];
    final tcNo = _tcController.text.trim();

    try {
      // 1. Talep kaydı (T.C. Kimlik No KAYDEDİLMEZ).
      //
      // Kayıt yönetim panelinin takip listesidir; müşteri açısından asıl
      // işlem WhatsApp'ın açılmasıdır. Bu yüzden kayıt YAZILAMAZSA AKIŞ
      // DURDURULMAZ — aksi hâlde geçici bir bağlantı sorununda müşteri
      // WhatsApp'a hiç ulaşamıyordu.
      bool kayitYazildi = true;
      try {
        await _talebiKaydet();
      } catch (e) {
        kayitYazildi = false;
        debugPrint('Rezervasyon kaydı yazılamadı: $e');
      }

      // 2. WhatsApp aç — kayıt yazılsın ya da yazılmasın.
      final success = await AppHelpers.openWhatsAppWithDetails(
        vehicleName: widget.vehicleName,
        startDate: widget.startDate,
        endDate: widget.endDate,
        customerName: widget.user.name,
        customerSurname: widget.user.surname,
        customerTc: tcNo,
        customerPhone: widget.user.phone,
        pickupLocation: _selectedPickupLocation!.name,
        phoneNumber: selectedNumber['phone']!,
      );

      if (!mounted) return;

      if (success) {
        Navigator.pop(context); // bottom sheet'i kapat
        if (!kayitYazildi) {
          // Müşteri WhatsApp'a ulaştı; yalnızca panel kaydı düşmedi.
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Talebiniz WhatsApp üzerinden iletiliyor.'),
            ),
          );
        }
      } else {
        // Sheet AÇIK BIRAKILIR: kullanıcı yeniden deneyebilsin.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'WhatsApp açılamadı. Rezervasyon talepleri yalnızca WhatsApp '
              'hattımızdan alınır; cihazınızda WhatsApp\'ın yüklü olduğundan '
              'emin olup tekrar deneyin.',
            ),
            duration: Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      // Beklenmeyen durum — ham hata log'a, okunabilir mesaj ekrana.
      debugPrint('Rezervasyon gönderimi başarısız: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Talep gönderilemedi. Lütfen tekrar deneyin.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textMuted.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Rezervasyon Onayı',
                  style: AppTextStyles.headingMedium,
                  textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(widget.vehicleName,
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.primary),
                  textAlign: TextAlign.center),
              const SizedBox(height: 20),

              // ── Kullanıcı Bilgileri (salt okunur) ──
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppConstants.radiusM),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.person_outline,
                            size: 18, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text('Kişi Bilgileri',
                            style: AppTextStyles.labelMedium),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(label: 'Ad Soyad', value: widget.user.fullName),
                    _InfoRow(label: 'Telefon', value: widget.user.phone),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── T.C. Kimlik No (isteğe bağlı) ──
              //
              // Zorunlu değil: sözleşme şubede, kimlik belgesi ibraz edilerek
              // kurulur. Talep aşamasında istemek ölçülülük ilkesine
              // (KVKK m.4/2-ç) aykırı olur ve WhatsApp kanalında yurt dışına
              // aktarılan veri kümesini gereksiz büyütür.
              Row(
                children: [
                  const Icon(Icons.badge_outlined,
                      size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text('T.C. Kimlik No', style: AppTextStyles.labelMedium),
                  const SizedBox(width: 6),
                  Text('(isteğe bağlı)',
                      style: AppTextStyles.caption
                          .copyWith(color: AppColors.textMuted)),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _tcController,
                keyboardType: TextInputType.number,
                maxLength: 11,
                decoration: InputDecoration(
                  hintText: 'Boş bırakabilirsiniz',
                  counterText: '',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusM),
                  ),
                ),
                validator: (v) {
                  final tc = (v ?? '').trim();
                  // Boş geçilebilir; yazıldıysa geçerli olmak zorunda.
                  if (tc.isEmpty) return null;
                  if (!AppHelpers.isValidTcNo(tc)) {
                    return 'Geçersiz T.C. Kimlik Numarası';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline,
                      size: 13, color: AppColors.textMuted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      LegalTexts.tcAlaniBilgisi,
                      style: AppTextStyles.caption
                          .copyWith(color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Alım Yeri Seçimi ──
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text('Alım Yeri', style: AppTextStyles.labelMedium),
                ],
              ),
              const SizedBox(height: 8),
              StreamBuilder<List<PickupLocation>>(
                stream: _firestoreService.getPickupLocationsStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  final locations = snapshot.data ?? [];

                  if (locations.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius:
                            BorderRadius.circular(AppConstants.radiusM),
                      ),
                      child: Text(
                        'Henüz alım yeri tanımlanmamış. Lütfen yönetim ile iletişime geçin.',
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.textMuted),
                      ),
                    );
                  }

                  // İlk yüklendiğinde ilk alım yerini otomatik seç
                  if (_selectedPickupLocation == null) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        setState(
                            () => _selectedPickupLocation = locations.first);
                      }
                    });
                  }

                  // Seçim durumu artık tek bir RadioGroup tarafından
                  // yönetiliyor; RadioListTile'ın kendi groupValue/onChanged
                  // parametreleri Flutter 3.32'de kullanımdan kaldırıldı.
                  return RadioGroup<String>(
                    groupValue: _selectedPickupLocation?.id,
                    onChanged: (secilenId) {
                      if (secilenId == null) return;
                      setState(() {
                        _selectedPickupLocation =
                            locations.firstWhere((l) => l.id == secilenId);
                      });
                    },
                    child: Column(
                      children: locations.map((loc) {
                        final isSelected =
                            _selectedPickupLocation?.id == loc.id;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary.withValues(alpha: 0.08)
                                : AppColors.background,
                            borderRadius:
                                BorderRadius.circular(AppConstants.radiusM),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: RadioListTile<String>(
                            value: loc.id,
                            title: Text(loc.name,
                                style: AppTextStyles.bodyMedium
                                    .copyWith(fontWeight: FontWeight.w600)),
                            subtitle: loc.address.isNotEmpty
                                ? Text(loc.address,
                                    style: AppTextStyles.caption)
                                : null,
                            activeColor: AppColors.primary,
                            dense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 12),
                          ),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // ── İletişim Numarası Seçimi (tek numara varsa göstermiyoruz) ──
              if (AppConstants.whatsappNumbers.length > 1) ...[
                Row(
                  children: [
                    const Icon(Icons.phone_outlined,
                        size: 18, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text('İletişim Numarası', style: AppTextStyles.labelMedium),
                  ],
                ),
                const SizedBox(height: 8),
                RadioGroup<int>(
                  groupValue: _selectedNumberIndex,
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _selectedNumberIndex = v);
                  },
                  child: Column(
                    children: List.generate(
                      AppConstants.whatsappNumbers.length,
                      (index) {
                        final number = AppConstants.whatsappNumbers[index];
                        return RadioListTile<int>(
                          value: index,
                          title: Text(number['label']!,
                              style: AppTextStyles.bodyMedium),
                          subtitle: Text(number['gorunum']!,
                              style: AppTextStyles.bodySmall),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],

              // ── Gönderim ──
              //
              // Tek kanal WhatsApp'tır (bkz. _whatsappIleGonder). Açıklama
              // metni LegalTexts'ten gelir; yasal metinlerle aynı cümledir.
              SizedBox(
                height: AppConstants.buttonHeight,
                child: ElevatedButton.icon(
                  onPressed: _isSending ? null : _whatsappIleGonder,
                  icon: _isSending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.chat_rounded),
                  label:
                      Text(_isSending ? 'Açılıyor...' : 'WhatsApp ile gönder'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.whatsapp,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppConstants.buttonRadius),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                LegalTexts.rezervasyonKanalBilgisi,
                textAlign: TextAlign.center,
                style:
                    AppTextStyles.caption.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Salt okunur bilgi satırı ──
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text('$label:',
                style:
                    AppTextStyles.caption.copyWith(color: AppColors.textMuted)),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style:
                  AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Favori Kalp Butonu (Detail SliverAppBar için) ──
class _DetailFavoriteButton extends StatelessWidget {
  final String vehicleId;

  const _DetailFavoriteButton({required this.vehicleId});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    final firestoreService = FirestoreService();
    final uid = authService.currentUser?.uid;

    // Giriş yapmamışsa gösterme
    if (uid == null) return const SizedBox.shrink();

    return StreamBuilder<List<String>>(
      stream: firestoreService.getFavoriteIdsStream(uid),
      builder: (context, snapshot) {
        final favoriteIds = snapshot.data ?? [];
        final isFavorite = favoriteIds.contains(vehicleId);

        return GestureDetector(
          onTap: () async {
            await firestoreService.toggleFavorite(uid, vehicleId);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(isFavorite
                      ? 'Favorilerden çıkarıldı'
                      : 'Favorilere eklendi'),
                  duration: const Duration(seconds: 1),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
              );
            }
          },
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(
                isFavorite ? Icons.favorite : Icons.favorite_border,
                color: isFavorite ? Colors.red : AppColors.textPrimary,
                size: 20,
              ),
            ),
          ),
        );
      },
    );
  }
}
