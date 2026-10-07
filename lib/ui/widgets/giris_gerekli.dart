import 'package:flutter/material.dart';

import '../../core/navigation/app_page_route.dart';
import '../../core/theme/app_theme.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import 'primary_button.dart';

/// Misafir kullanıcıya, üyelik gerektiren bir sekmede gösterilen kart.
class GirisGerekli extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String aciklama;

  const GirisGerekli({
    super.key,
    required this.ikon,
    required this.baslik,
    required this.aciklama,
  });

  @override
  Widget build(BuildContext context) {
    // Kutu yok: sekmelerde mavi başlığa binen kartın içinde durur
    // (SekmeIskeleti). Düğmeler uygulamanın ortak düğmesi.
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
                color: AppColors.primaryLight, shape: BoxShape.circle),
            child: Icon(ikon, size: 30, color: AppColors.primary),
          ),
          const SizedBox(height: 14),
          Text(baslik,
              style: AppTextStyles.headingMedium, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(aciklama,
              style: AppTextStyles.bodyMedium, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Giriş Yap',
            onTap: () => context.sayfayaGit(const LoginScreen()),
          ),
          const SizedBox(height: 10),
          PrimaryButton(
            label: 'Üye Ol',
            variant: PrimaryButtonVariant.outlined,
            onTap: () => context.sayfayaGit(const RegisterScreen()),
          ),
        ],
      ),
    );
  }
}
