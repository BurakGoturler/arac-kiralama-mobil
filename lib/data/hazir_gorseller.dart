import 'models/campaign_model.dart';

/// Uygulamayla birlikte gelen araç ve kampanya görselleri.
///
/// 07.10.2026 — Filodaki 19 aracın hiçbirinde fotoğraf yoktu; kartlar ve
/// detay sayfası gri bir araba simgesiyle açılıyordu. Gerçek fotoğraflar
/// çekilene kadar her model için aynı modelin lisansı serbest bir
/// fotoğrafı kullanılıyor. Yönetim panelinden fotoğraf yüklenen araçta
/// yüklenen fotoğraf gösterilir; bunlar yalnızca yedektir.
///
/// Eşleme belge kimliğine değil marka + model adına göre yapılır: araçlar
/// yeni Firebase projesine taşındığında ya da panelden yeniden eklendiğinde
/// de görsel bulunur.
class HazirGorseller {
  HazirGorseller._();

  static const Map<String, String> _araclar = {
    'fiatlinea': 'assets/araclar/linea.jpg',
    'fordtransit': 'assets/araclar/transit.jpg',
    'fiatdoblo': 'assets/araclar/doblo.jpg',
    'fiatdoblocargo': 'assets/araclar/doblocargo.jpg',
    'hyundaiaccentblue': 'assets/araclar/accent.jpg',
    'hyundaiaccent': 'assets/araclar/accent.jpg',
    'renaulttaliant': 'assets/araclar/taliant.jpg',
    'renaultclio': 'assets/araclar/clio.jpg',
    'renaultmegane': 'assets/araclar/megane.jpg',
    'renaultfluence': 'assets/araclar/fluence.jpg',
    'skodascala': 'assets/araclar/scala.jpg',
    'skodaoctavia': 'assets/araclar/octavia.jpg',
    'daciaduster': 'assets/araclar/duster.jpg',
    'dacialodgy': 'assets/araclar/lodgy.jpg',
    'citroenjumpy': 'assets/araclar/jumpy.jpg',
    'mitsubishil200': 'assets/araclar/l200.jpg',
    'opelastra': 'assets/araclar/astra.jpg',
    'opelcorsa': 'assets/araclar/corsa.jpg',
    'fordtourneocourier': 'assets/araclar/courier.jpg',
    'bmw520i': 'assets/araclar/bmw520.jpg',
  };

  /// Marka ve model adına uyan hazır görsel; yoksa null.
  static String? arac(String marka, String model) =>
      _araclar[_anahtar('$marka $model')];

  /// Kampanya metnine göre görsel. Her kampanya bir görselle gösterilir;
  /// özel bir eşleşme yoksa anahtar teslimi fotoğrafı kullanılır.
  static String kampanya(Campaign k) {
    final t = _kucukHarf('${k.title} ${k.description}');
    // Sıra önemli: "Arkadaşını getir, akaryakıt kazan" kampanyasının türü
    // arkadaş davetidir.
    if (t.contains('arkadaş') || t.contains('davet')) {
      return 'assets/images/kampanya/yolculuk.jpg';
    }
    if (t.contains('yakıt') || t.contains('benzin') || t.contains('motorin')) {
      return 'assets/images/kampanya/yakit.jpg';
    }
    if (t.contains('lüks') || t.contains('premium')) {
      return 'assets/images/kampanya/luks.jpg';
    }
    return 'assets/images/kampanya/anahtar.jpg';
  }

  /// Dart'ın toLowerCase'i Türkçe değil: "AKARYAKIT" → "akaryakit".
  static String _kucukHarf(String s) =>
      s.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();

  static String _anahtar(String s) => _kucukHarf(s)
      .replaceAll('ë', 'e')
      .replaceAll('ò', 'o')
      .replaceAll('ı', 'i')
      .replaceAll(RegExp(r'[^a-z0-9]'), '');

  /// "Görsel Kaynakları" sayfasında listelenir. CC BY ve CC BY-SA
  /// lisansları fotoğrafçının adının ve lisansın belirtilmesini şart
  /// koşar; kamu malı / CC0 / Unsplash görsellerinde şart yok ama liste
  /// tam olsun diye onlar da yazılır. Görsel değişirse burası da güncellenir.
  static const List<GorselKaynagi> kaynaklar = [
    GorselKaynagi('Fiat Linea', 'Kevauto', 'CC BY-SA 4.0',
        'https://commons.wikimedia.org/wiki/File:2007_Fiat_Linea,_front_8.3.18.jpg'),
    GorselKaynagi('Ford Transit', 'Vauxford', 'CC BY-SA 4.0',
        'https://commons.wikimedia.org/wiki/File:2016_Ford_Transit_350_2.2.jpg'),
    GorselKaynagi('Fiat Doblo', 'Vauxford', 'CC BY-SA 4.0',
        'https://commons.wikimedia.org/wiki/File:2016_Fiat_Doblo_Easy_Multijet_1.6_Front.jpg'),
    GorselKaynagi('Fiat Doblo Cargo', 'Mr.choppers', 'CC BY-SA 3.0',
        'https://commons.wikimedia.org/wiki/File:2012_Fiat_Dobl%C3%B2_Cargo_XL_105_Multijet_Halmstad.jpg'),
    GorselKaynagi('Hyundai Accent Blue',
        'U.S. National Highway Traffic Safety Administration', 'Kamu malı',
        'https://commons.wikimedia.org/wiki/File:2012_Hyundai_Accent_GLS_sedan_--_NHTSA_2.jpg'),
    GorselKaynagi('Renault Taliant', 'Mehmet Akif', 'CC BY 3.0',
        'https://commons.wikimedia.org/wiki/File:2021_Renault_Taliant_1.0_Joy_(Turkey)_front_view.png'),
    GorselKaynagi('Renault Clio', 'Alexander-93', 'CC BY-SA 4.0',
        'https://commons.wikimedia.org/wiki/File:Renault_Clio_V_(2023)_1X7A1577.jpg'),
    GorselKaynagi('Renault Megane', 'Alexander Migl', 'CC BY-SA 4.0',
        'https://commons.wikimedia.org/wiki/File:Renault_Megane_IV_Sedan_1X7A0225.jpg'),
    GorselKaynagi('Renault Fluence', 'KitsuneDP', 'CC0',
        'https://commons.wikimedia.org/wiki/File:Renault_Fluence_001.jpg'),
    GorselKaynagi('Skoda Scala', 'Vauxford', 'CC BY-SA 4.0',
        'https://commons.wikimedia.org/wiki/File:2019_Skoda_Scala_SE_TDi_1.6_Front.jpg'),
    GorselKaynagi('Skoda Octavia', 'Mike-fiesta', 'CC BY-SA 4.0',
        'https://commons.wikimedia.org/wiki/File:Skoda_Octavia_IV_liftback.jpg'),
    GorselKaynagi('Dacia Duster', 'Calreyn88', 'CC BY-SA 4.0',
        'https://commons.wikimedia.org/wiki/File:2019_Dacia_Duster.jpg'),
    GorselKaynagi('Dacia Lodgy', 'Trop86', 'CC0',
        'https://commons.wikimedia.org/wiki/File:Dacia_Lodgy_194851.jpg'),
    GorselKaynagi('Citroën Jumpy', 'Charles from Port Chester, New York',
        'CC BY 2.0',
        'https://commons.wikimedia.org/wiki/File:Citro%C3%ABn_Jumpy_HDi_(2018)_(53483657593).jpg'),
    GorselKaynagi('Mitsubishi L200', 'Alexander Migl', 'CC BY-SA 4.0',
        'https://commons.wikimedia.org/wiki/File:Mitsubishi_L200_(2019)_DSC_9302.jpg'),
    GorselKaynagi('Opel Astra', 'KGC626', 'CC BY-SA 4.0',
        'https://commons.wikimedia.org/wiki/File:Opel_Astra_Sedan_F.jpg'),
    GorselKaynagi('Opel Corsa', 'Alexander Migl', 'CC BY-SA 4.0',
        'https://commons.wikimedia.org/wiki/File:2020_Opel_Corsa_F.jpg'),
    GorselKaynagi('Ford Tourneo Courier',
        'Rutger van der Maar from Leiden, The Netherlands', 'CC BY 2.0',
        'https://commons.wikimedia.org/wiki/File:Ford_Tourneo_Courier_(9775826703).jpg'),
    GorselKaynagi('BMW 520i', 'Dinkun Chen', 'CC BY-SA 4.0',
        'https://commons.wikimedia.org/wiki/File:BMW_5_SERIES_(G30)_HONG_KONG.jpg'),
    GorselKaynagi('Kampanya: akaryakıt', 'engin akyurt', 'Unsplash Lisansı',
        'https://unsplash.com/photos/H4GGjhkhwF0'),
    GorselKaynagi('Kampanya: yolculuk', 'George Chatzhmhtrou', 'Unsplash Lisansı',
        'https://unsplash.com/photos/hlW1CPlyevw'),
    GorselKaynagi('Kampanya: lüks araç', 'Seungmin Yoon', 'Unsplash Lisansı',
        'https://unsplash.com/photos/Y1aznu6hxbE'),
    GorselKaynagi('Kampanya: anahtar teslimi', 'Mehmet Talha Onuk',
        'Unsplash Lisansı', 'https://unsplash.com/photos/aboFF2GXb_0'),
    GorselKaynagi('Giriş ekranı videoları', 'Mixkit', 'Mixkit Lisansı',
        'https://mixkit.co/license/#videoFree'),
  ];
}

class GorselKaynagi {
  final String konu;
  final String yazar;
  final String lisans;
  final String adres;

  const GorselKaynagi(this.konu, this.yazar, this.lisans, this.adres);
}
