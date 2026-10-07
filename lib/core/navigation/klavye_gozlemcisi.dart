import 'package:flutter/widgets.dart';

/// Yeni bir sayfa, pencere ya da alt sayfa açılırken açık metin alanının
/// odağını bırakır.
///
/// Sorun: ana sayfada arama kutusuna dokunup klavyeyi kapatmadan (veya
/// kapatıp odak kutuda kalırken) "Giriş"e gidip geri dönünce Flutter odağı
/// önceki alana geri veriyor ve klavye kendiliğinden yeniden açılıyordu.
/// Aynısı araç detayı, filtre penceresi ve takvim için de geçerliydi.
/// Ekranları tek tek yamamak yerine gezinti katmanında çözülür: odak,
/// açılan rota gelmeden önce bırakıldığı için dönüşte geri yüklenmez.
class KlavyeKapatanGozlemci extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    odagiBirak();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    odagiBirak();
  }

  /// Yalnızca bir metin alanı gibi tekil düğüm odaktaysa bırakır; rota
  /// kapsamlarına (FocusScopeNode) dokunmaz ki yeni açılan sayfanın kendi
  /// otomatik odağı (ör. Şifremi Unuttum'daki e-posta alanı) bozulmasın.
  static void odagiBirak() {
    final odak = FocusManager.instance.primaryFocus;
    if (odak != null && odak is! FocusScopeNode) odak.unfocus();
  }
}
