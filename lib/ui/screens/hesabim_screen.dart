import 'package:flutter/material.dart';

import '../../core/navigation/app_page_route.dart';
import '../../data/services/auth_service.dart';
import '../widgets/giris_gerekli.dart';
import '../widgets/iletisim_sheet.dart';
import '../widgets/tasarim.dart';
import 'faq_screen.dart';
import 'legal/gorsel_kaynaklari_screen.dart';
import 'legal/legal_document_screen.dart';
import 'profile/profile_screen.dart';

/// Alt menüdeki "Hesabım" sekmesi.
///
/// Üye için profil ekranıdır; misafir için giriş/üyelik kartı ve herkese
/// açık bağlantılar (iletişim, SSS, yasal metinler). Yasal metinler
/// misafire de ulaşılabilir olmalı: üye olmadan önce okunabilmeleri gerekir.
class HesabimScreen extends StatelessWidget {
  const HesabimScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (AuthService().isLoggedIn) return const ProfileScreen();

    return SekmeIskeleti(
      baslik: 'Hesabım',
      aciklama: 'Üyelik, destek ve yasal bilgiler.',
      binenKart: const GirisGerekli(
        ikon: Icons.person_outline_rounded,
        baslik: 'Şenbayrak\'a hoş geldiniz',
        aciklama: 'Rezervasyon talebi göndermek ve favori araçlarınızı '
            'kaydetmek için giriş yapın ya da üye olun.',
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
          sliver: SliverList.list(children: [
            const DestekGrubu(),
            const SizedBox(height: 24),
            YasalGrup(satirlar: [
              YasalGrup.aydinlatma(context),
              YasalGrup.gizlilik(context),
              YasalGrup.kullanim(context),
              YasalGrup.gorselKaynaklari(context),
            ]),
          ]),
        ),
      ],
    );
  }
}

/// Destek bağlantıları: misafirde ve profilde aynı grup.
class DestekGrubu extends StatelessWidget {
  const DestekGrubu({super.key});

  @override
  Widget build(BuildContext context) {
    return MenuGrubu(baslik: 'Destek', satirlar: [
      MenuSatiri(
        ikon: Icons.support_agent_rounded,
        baslik: 'Bize Ulaşın',
        altBaslik: 'Telefon ve WhatsApp hatlarımız',
        onTap: () => IletisimSheet.goster(context),
      ),
      MenuSatiri(
        ikon: Icons.help_outline_rounded,
        baslik: 'Sıkça Sorulan Sorular',
        onTap: () => context.sayfayaGit(const FaqScreen()),
      ),
    ]);
  }
}

/// Yasal metin bağlantıları: misafirde ve profilde aynı biçim.
class YasalGrup extends StatelessWidget {
  final List<MenuSatiri> satirlar;

  const YasalGrup({super.key, required this.satirlar});

  static MenuSatiri aydinlatma(BuildContext c) => MenuSatiri(
        ikon: Icons.privacy_tip_outlined,
        baslik: 'KVKK Aydınlatma Metni',
        onTap: () =>
            LegalDocumentScreen.ac(c, LegalDocumentScreen.aydinlatma()),
      );

  static MenuSatiri acikRiza(BuildContext c) => MenuSatiri(
        ikon: Icons.campaign_outlined,
        baslik: 'Açık Rıza Metni (Kampanya İletişimi)',
        onTap: () => LegalDocumentScreen.ac(c, LegalDocumentScreen.acikRiza()),
      );

  static MenuSatiri gizlilik(BuildContext c) => MenuSatiri(
        ikon: Icons.shield_outlined,
        baslik: 'Gizlilik Politikası',
        onTap: () => LegalDocumentScreen.ac(c, LegalDocumentScreen.gizlilik()),
      );

  static MenuSatiri kullanim(BuildContext c) => MenuSatiri(
        ikon: Icons.description_outlined,
        baslik: 'Kullanım Koşulları',
        onTap: () => LegalDocumentScreen.ac(
            c, LegalDocumentScreen.kullanimKosullari()),
      );

  static MenuSatiri gorselKaynaklari(BuildContext c) => MenuSatiri(
        ikon: Icons.photo_library_outlined,
        baslik: 'Görsel Kaynakları',
        onTap: () => c.sayfayaGit(const GorselKaynaklariScreen()),
      );

  @override
  Widget build(BuildContext context) =>
      MenuGrubu(baslik: 'Yasal Metinler', satirlar: satirlar);
}
