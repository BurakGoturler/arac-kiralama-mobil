import 'package:car_rental_mvp/data/services/auth_service.dart';
import 'package:car_rental_mvp/ui/screens/auth/register_screen.dart';
import 'package:car_rental_mvp/ui/screens/auth/email_verification_screen.dart';
import 'package:car_rental_mvp/ui/screens/auth/mfa_challenge_screen.dart';
import 'package:car_rental_mvp/ui/screens/ana_kabuk.dart';
import 'package:car_rental_mvp/ui/screens/admin/admin_dashboard_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/navigation/app_page_route.dart';
import '../../../core/theme/app_theme.dart';
import '../../widgets/giris_kabugu.dart';
import '../../widgets/primary_button.dart';
import 'sifremi_unuttum_screen.dart';

class LoginScreen extends StatefulWidget {
  /// true ise geri butonu ile önceki ekrana dönebilir (misafir → login)
  /// false ise geri butonu yok (splash → login zorunlu)
  final bool canGoBack;

  const LoginScreen({super.key, this.canGoBack = true});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _authService = AuthService();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      setState(() => _errorMessage = 'Lütfen tüm alanları doldurun.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      try {
        await _authService.signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
      } on FirebaseAuthMultiFactorException catch (e) {
        // Parola doğru ama hesapta ikinci faktör kayıtlı. Firebase bu durumda
        // oturumu AÇMAZ, bu istisnayı fırlatır. Bunu dıştaki genel catch'e
        // bırakırsak kullanıcı "e-posta veya şifre hatalı" mesajı görür ve
        // hesabına hiç giremez; bu yüzden burada ayrıca yakalanıyor.
        if (!mounted) return;
        final dogrulandi = await context.sayfayaGit<bool>(
          MfaChallengeScreen(resolver: e.resolver),
        );
        if (dogrulandi != true) {
          if (mounted) {
            setState(() => _errorMessage =
                'Giriş tamamlanmadı. Doğrulama kodu girilmesi gerekiyor.');
          }
          return;
        }
      }

      // Email doğrulanmamışsa doğrulama ekranına gönder
      await _authService.reloadUser();
      if (!_authService.isEmailVerified) {
        if (mounted) {
          context.sayfayiDegistir(const EmailVerificationScreen());
        }
        return;
      }

      // Role'e göre yönlendir
      final isAdmin = await _authService.isCurrentUserAdmin();
      if (!mounted) return;

      context.sayfayaSifirla(
        isAdmin ? const AdminDashboardScreen() : const AnaKabuk(),
      );
    } catch (e) {
      if (!mounted) return;
      // Her hata eskiden "şifre hatalı" diye gösteriliyordu; internet yokken
      // ya da çok sayıda denemeden sonra kullanıcı doğru şifresini boşuna
      // değiştirmeye çalışıyordu.
      final kod = e is FirebaseAuthException ? e.code : '';
      setState(() {
        _errorMessage = switch (kod) {
          'network-request-failed' =>
            'Bağlantı kurulamadı. İnternetinizi kontrol edip tekrar deneyin.',
          'too-many-requests' =>
            'Çok fazla deneme yapıldı. Lütfen biraz sonra tekrar deneyin.',
          'user-disabled' => 'Bu hesap devre dışı bırakılmış.',
          _ => 'Giriş başarısız. E-posta veya şifre hatalı.',
        };
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Ayrı ekranda açılır; eskiden yalnızca bir SnackBar gösteriliyordu ve
  /// e-posta alanı boşsa kullanıcı ne yapacağını anlamıyordu. Ekran
  /// kapanınca yazılan adres buraya geri taşınır.
  Future<void> _forgotPassword() async {
    final eposta = await context.sayfayaGit<String>(
      SifremiUnuttumScreen(eposta: _emailController.text.trim()),
    );
    if (eposta != null && eposta.isNotEmpty && mounted) {
      _emailController.text = eposta;
    }
  }

  void _goToRegister() {
    context.sayfayaGit(const RegisterScreen(giristenGeldi: true));
  }

  void _continueAsGuest() {
    context.sayfayaSifirla(const AnaKabuk());
  }

  @override
  Widget build(BuildContext context) {
    return GirisKabugu(
      geriDugmesi: widget.canGoBack,
      baslik: const GirisBasligi(
        baslik: 'Aracını seç,\nyola çık.',
        aciklama: 'Günlük, aylık ve yıllık kiralama. '
            'Rezervasyon WhatsApp\'tan, dakikalar içinde.',
      ),
      icerik: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Giriş yap', style: AppTextStyles.headingLarge),
            const SizedBox(height: 4),
            Text('Rezervasyon ve favorileriniz için hesabınıza girin.',
                style: AppTextStyles.bodyMedium),
            const SizedBox(height: 20),

            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'E-posta',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),

            SifreAlani(
              kontrolcu: _passwordController,
              onSubmitted: (_) => _login(),
            ),

            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _forgotPassword,
                child: const Text('Şifremi unuttum'),
              ),
            ),

            if (_errorMessage != null) ...[
              GirisHataKutusu(mesaj: _errorMessage!),
              const SizedBox(height: 14),
            ] else
              const SizedBox(height: 4),

            PrimaryButton(
              label: 'Giriş Yap',
              isLoading: _isLoading,
              onTap: _isLoading ? null : _login,
            ),
            const SizedBox(height: 8),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Hesabınız yok mu?', style: AppTextStyles.bodyMedium),
                TextButton(
                  onPressed: _goToRegister,
                  child: const Text('Üye olun'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const VeyaAyraci(),
            const SizedBox(height: 12),

            PrimaryButton(
              label: 'Üye Olmadan Göz At',
              icon: Icons.directions_car_outlined,
              variant: PrimaryButtonVariant.ghost,
              height: 50,
              onTap: _continueAsGuest,
            ),
          ],
        ),
      ),
    );
  }
}
