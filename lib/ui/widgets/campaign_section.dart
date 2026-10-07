import 'package:car_rental_mvp/data/models/campaign_model.dart';
import 'package:car_rental_mvp/data/services/firestore_service.dart';
import 'package:flutter/material.dart';

import 'campaign_card.dart';
import 'tasarim.dart';

class CampaignSection extends StatefulWidget {
  final VoidCallback onViewAll;

  const CampaignSection({super.key, required this.onViewAll});

  @override
  State<CampaignSection> createState() => _CampaignSectionState();
}

class _CampaignSectionState extends State<CampaignSection> {
  late final Stream<List<Campaign>> _campaignsStream;

  @override
  void initState() {
    super.initState();
    _campaignsStream = FirestoreService().getCampaignsStream();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Campaign>>(
      stream: _campaignsStream,
      builder: (context, snapshot) {
        final campaigns = snapshot.data ?? const <Campaign>[];
        final yukleniyor = snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData;

        // Hata veya boş liste: bölüm hiç gösterilmez. Eskiden ham hata metni
        // ("Hata: [cloud_firestore/...]") müşteriye gösteriliyordu.
        if (snapshot.hasError || (!yukleniyor && campaigns.isEmpty)) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BolumBasligi('Kampanyalar',
                eylem: 'Tümü', onEylem: widget.onViewAll),
            SizedBox(
              height: 180,
              child: yukleniyor
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding:
                          const EdgeInsets.symmetric(horizontal: Tasarim.kenar),
                      itemCount: campaigns.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, index) => CampaignCard(
                        campaign: campaigns[index],
                        width: 290,
                        height: 180,
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}
