import 'package:car_rental_mvp/data/models/vehicle.dart';
import 'package:car_rental_mvp/data/services/auth_service.dart';
import 'package:car_rental_mvp/data/services/firestore_service.dart';
import 'package:car_rental_mvp/ui/screens/vehicle_detail_screen.dart';
import 'package:car_rental_mvp/ui/widgets/giris_gerekli.dart';
import 'package:car_rental_mvp/ui/widgets/vehicle_card.dart';
import 'package:car_rental_mvp/ui/widgets/tasarim.dart';
import 'package:car_rental_mvp/ui/screens/ana_kabuk.dart';
import 'package:flutter/material.dart';

import '../../../core/navigation/app_page_route.dart';
import '../../../core/theme/app_theme.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _firestoreService = FirestoreService();
  final _authService = AuthService();

  /// Araç sorgusu, favori ID listesi gerçekten değiştiğinde yeniden yapılır.
  /// Daha önce sorgu doğrudan build() içinde oluşturuluyordu; bu yüzden her
  /// yeniden çizimde Firestore'a yeni bir istek gidiyordu.
  Future<List<Vehicle>>? _vehiclesFuture;

  /// Favori kimlikleri akışı bir kez kurulur. Eskiden build() içinde
  /// kuruluyordu; her yeniden çizimde abonelik kapanıp yeniden açılıyor ve
  /// liste bir an yükleme göstergesine dönüyordu.
  late final Stream<List<String>>? _favoriAkisi = _authService.currentUser == null
      ? null
      : _firestoreService.getFavoriteIdsStream(_authService.currentUser!.uid);
  List<String> _sonFavoriIds = const [];

  Future<List<Vehicle>> _araclariGetir(List<String> favoriteIds) {
    final degisti = favoriteIds.length != _sonFavoriIds.length ||
        !favoriteIds.every(_sonFavoriIds.contains);

    if (degisti || _vehiclesFuture == null) {
      _sonFavoriIds = List<String>.from(favoriteIds);
      _vehiclesFuture = _firestoreService.getVehiclesByIds(favoriteIds);
    }
    return _vehiclesFuture!;
  }

  static const _baslik = 'Favorilerim';
  static const _aciklama = 'Beğendiğiniz araçlar tek yerde.';

  @override
  Widget build(BuildContext context) {
    final uid = _authService.currentUser?.uid;

    if (uid == null || _favoriAkisi == null) {
      return const SekmeIskeleti(
        baslik: _baslik,
        aciklama: _aciklama,
        binenKart: GirisGerekli(
          ikon: Icons.favorite_border_rounded,
          baslik: 'Favorilerinizi kaydedin',
          aciklama: 'Beğendiğiniz araçları kalp simgesiyle kaydetmek ve '
              'buradan kolayca ulaşmak için giriş yapın.',
        ),
      );
    }

    return StreamBuilder<List<String>>(
      stream: _favoriAkisi,
      builder: (context, snapshot) {
        final favoriteIds = snapshot.data ?? const <String>[];
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const SekmeIskeleti(
            baslik: _baslik,
            aciklama: _aciklama,
            binenKart: SizedBox(
                height: 120, child: Center(child: CircularProgressIndicator())),
          );
        }
        if (favoriteIds.isEmpty) return _bosSekme(context);

        return FutureBuilder<List<Vehicle>>(
          future: _araclariGetir(favoriteIds),
          builder: (context, vSnapshot) {
            final yukleniyor =
                vSnapshot.connectionState == ConnectionState.waiting;
            final vehicles = vSnapshot.data ?? const <Vehicle>[];

            if (!yukleniyor && vSnapshot.hasError) {
              return const SekmeIskeleti(
                baslik: _baslik,
                aciklama: _aciklama,
                binenKart: BosDurum(
                  ikon: Icons.cloud_off_rounded,
                  baslik: 'Favoriler yüklenemedi',
                  aciklama:
                      'İnternet bağlantınızı kontrol edip tekrar deneyin.',
                ),
              );
            }
            if (!yukleniyor && vehicles.isEmpty) return _bosSekme(context);

            return SekmeIskeleti(
              baslik: _baslik,
              aciklama: _aciklama,
              binenKart: yukleniyor
                  ? const SizedBox(
                      height: 72,
                      child: Center(child: CircularProgressIndicator()))
                  : _Ozet(adet: vehicles.length),
              slivers: [
                const SliverToBoxAdapter(child: SizedBox(height: 8)),
                SliverList.builder(
                  itemCount: vehicles.length,
                  itemBuilder: (context, index) {
                    final vehicle = vehicles[index];
                    return VehicleCard(
                      vehicle: vehicle,
                      onTap: () => context
                          .sayfayaGit(VehicleDetailScreen(vehicle: vehicle)),
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _bosSekme(BuildContext context) {
    return SekmeIskeleti(
      baslik: _baslik,
      aciklama: _aciklama,
      binenKart: BosDurum(
        ikon: Icons.favorite_border_rounded,
        baslik: 'Henüz favori aracınız yok',
        aciklama: 'Araç kartlarındaki kalp simgesine dokunarak '
            'favorilerinize ekleyebilirsiniz.',
        eylem: 'Araçlara Göz At',
        onEylem: () => AnaKabuk.sekmeyeGit(context, AnaKabuk.anaSayfa),
      ),
    );
  }
}

class _Ozet extends StatelessWidget {
  final int adet;

  const _Ozet({required this.adet});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
              color: AppColors.primaryLight, shape: BoxShape.circle),
          child: const Icon(Icons.favorite_rounded, color: AppColors.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$adet kayıtlı araç', style: AppTextStyles.headingMedium),
              Text('Fiyat ve müsaitlik için aracın sayfasına dokunun.',
                  style: AppTextStyles.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}
