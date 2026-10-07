import 'package:flutter/material.dart';

import '../../data/models/campaign_model.dart';
import '../../data/services/firestore_service.dart';
import '../widgets/campaign_card.dart';
import '../widgets/iletisim_sheet.dart';
import '../widgets/tasarim.dart';

/// Alt menüdeki "Kampanyalar" sekmesi.
///
/// Diğer sekmelerle aynı iskelet (SekmeIskeleti): mavi başlığa ilk
/// kampanya büyük fotoğraflı kart olarak biner, diğerleri altta liste
/// satırı. Dokunulan her kampanya aynı ayrıntı penceresini açar.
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
    return StreamBuilder<List<Campaign>>(
      stream: _akis,
      builder: (context, snapshot) {
        final yukleniyor = snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData;
        final liste = snapshot.data ?? const <Campaign>[];
        final bos = !yukleniyor && (snapshot.hasError || liste.isEmpty);

        final Widget kart;
        if (yukleniyor) {
          kart = const SizedBox(
              height: 220, child: Center(child: CircularProgressIndicator()));
        } else if (bos) {
          kart = BosDurum(
            ikon: snapshot.hasError
                ? Icons.cloud_off_rounded
                : Icons.local_offer_outlined,
            baslik: snapshot.hasError
                ? 'Kampanyalar yüklenemedi'
                : 'Şu an aktif kampanya yok',
            aciklama: snapshot.hasError
                ? 'İnternet bağlantınızı kontrol edip tekrar deneyin.'
                : 'Yeni fırsatlar eklendiğinde burada göreceksiniz.',
          );
        } else {
          kart = CampaignCard(
              campaign: liste.first, oneCikan: true, height: 230);
        }

        return SekmeIskeleti(
          baslik: 'Kampanyalar',
          aciklama: 'Şenbayrak müşterilerine özel fırsatlar.',
          binenKart: kart,
          binenKartBoslugu:
              yukleniyor || bos ? const EdgeInsets.all(16) : EdgeInsets.zero,
          binenKartSuslemesi: yukleniyor || bos,
          slivers: [
            if (liste.length > 1) ...[
              const SliverToBoxAdapter(child: BolumBasligi('Tüm fırsatlar')),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Tasarim.kenar),
                sliver: SliverList.separated(
                  itemCount: liste.length - 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => KampanyaSatiri(kampanya: liste[i + 1]),
                ),
              ),
            ],
            if (!yukleniyor)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                    Tasarim.kenar, 24, Tasarim.kenar, 0),
                sliver: SliverToBoxAdapter(
                  child: MenuGrubu(satirlar: [
                    MenuSatiri(
                      ikon: Icons.support_agent_rounded,
                      baslik: 'Kurumsal ve uzun dönem kiralama',
                      altBaslik: 'Size özel teklif için bize ulaşın',
                      onTap: () => IletisimSheet.goster(context),
                    ),
                  ]),
                ),
              ),
          ],
        );
      },
    );
  }
}
