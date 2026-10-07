import 'package:flutter/material.dart';

import '../../../data/models/blog_post.dart';
import '../../../data/services/firestore_service.dart';
import '../../widgets/blog_karti.dart';
import '../../widgets/tasarim.dart';

/// Alt menüdeki "Blog" sekmesi: yayındaki bilgilendirme yazıları.
///
/// Diğer sekmelerle aynı iskelet: en yeni yazı mavi başlığa binen kart,
/// diğerleri altta.
class BlogListesiScreen extends StatefulWidget {
  const BlogListesiScreen({super.key});

  @override
  State<BlogListesiScreen> createState() => _BlogListesiScreenState();
}

class _BlogListesiScreenState extends State<BlogListesiScreen> {
  late final Stream<List<BlogPost>> _akis =
      FirestoreService().getYayindakiBlogYazilari();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<BlogPost>>(
      stream: _akis,
      builder: (context, snapshot) {
        final yukleniyor = snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData;
        // Okunamayan liste de boş liste gibi gösterilir: blog ikincil
        // içeriktir, müşteriye teknik hata göstermenin bir faydası yok.
        // (07.10.2026: eski projede blog_posts kuralı yüklü değil,
        // sorgu PERMISSION_DENIED dönüyor.)
        final yazilar = snapshot.hasError
            ? const <BlogPost>[]
            : (snapshot.data ?? const <BlogPost>[]);

        final Widget kart;
        if (yukleniyor) {
          kart = const SizedBox(
              height: 200, child: Center(child: CircularProgressIndicator()));
        } else if (yazilar.isEmpty) {
          kart = const BosDurum(
            ikon: Icons.article_outlined,
            baslik: 'Yazılar yakında burada',
            aciklama: 'Araç kiralama, bakım ve yolculuk üzerine rehberleri '
                'bu sayfada paylaşacağız.',
          );
        } else {
          kart = BlogKarti(yazi: yazilar.first);
        }

        return SekmeIskeleti(
          baslik: 'Blog',
          aciklama: 'Araç kiralama üzerine rehberler ve duyurular.',
          binenKart: kart,
          binenKartBoslugu: yazilar.isEmpty
              ? const EdgeInsets.all(16)
              : EdgeInsets.zero,
          binenKartSuslemesi: yazilar.isEmpty,
          slivers: [
            if (yazilar.length > 1) ...[
              const SliverToBoxAdapter(child: BolumBasligi('Diğer yazılar')),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Tasarim.kenar),
                sliver: SliverList.separated(
                  itemCount: yazilar.length - 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (_, i) => BlogKarti(yazi: yazilar[i + 1]),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
