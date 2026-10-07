import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/hazir_gorseller.dart';
import '../../widgets/tasarim.dart';

/// Uygulamayla gelen fotoğrafların yazarları ve lisansları.
///
/// CC BY ve CC BY-SA lisanslı fotoğraflar, fotoğrafçının adının ve lisansın
/// görülebilir biçimde belirtilmesi şartıyla ticari kullanıma açıktır. Bu
/// sayfa o şartı karşılar; görsel eklenip çıkarıldıkça
/// HazirGorseller.kaynaklar güncellenir.
class GorselKaynaklariScreen extends StatelessWidget {
  const GorselKaynaklariScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Görsel Kaynakları')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            'Araç fotoğrafları, filomuzdaki modellerin örnek görselleridir. '
            'Aşağıdaki fotoğraflar belirtilen lisanslarla kullanılmaktadır.',
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(height: 16),
          MenuGrubu(
            satirlar: [
              for (final k in HazirGorseller.kaynaklar)
                MenuSatiri(
                  ikon: Icons.photo_outlined,
                  baslik: k.konu,
                  altBaslik: '${k.yazar} · ${k.lisans}',
                  onTap: () => launchUrl(Uri.parse(k.adres),
                      mode: LaunchMode.externalApplication),
                  sag: const Icon(Icons.open_in_new_rounded,
                      size: 18, color: AppColors.textMuted),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
