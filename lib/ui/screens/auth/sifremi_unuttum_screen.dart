import 'dart:async';

import 'package:car_rental_mvp/data/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../widgets/giris_kabugu.dart';
import '../../widgets/primary_button.dart';

/// Şifre sıfırlama bağlantısı isteme ekranı.
///
/// Eskiden giriş ekranındaki "Şifremi Unuttum" düğmesi, e-posta alanında
/// ne yazıyorsa ona doğrudan posta gönderip bir SnackBar gösteriyordu.
/// Alan boşken kullanıcı yalnızca kırmızı bir uyarı görüyor, posta
/// gittiğinde de nereye bakacağı söylenmiyordu.
///
/// Kapanırken yazılan e-posta adresini döndürür; giriş ekranı alanı doldurur.
class SifremiUnuttumScreen extends StatefulWidget {
  final String eposta;

  const SifremiUnuttumScreen({super.key, this.eposta = ''});

  @override
  State<SifremiUnuttumScreen> createState() => _SifremiUnuttumScreenState();
}

class _SifremiUnuttumScreenState extends State<SifremiUnuttumScreen> {
  final _authService = AuthService();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _epostaKontrolcusu;

  bool _gonderiliyor = false;
  bool _gonderildi = false;
  String? _hata;

  /// "Tekrar gönder" için bekleme. Firebase art arda istekleri
  /// too-many-requests ile reddediyor; düğme baştan kilitlenir.
  static const int _beklemeSuresi = 60;
  int _kalan = 0;
  Timer? _sayac;

  @override
  void initState() {
    super.initState();
    _epostaKontrolcusu = TextEditingController(text: widget.eposta);
  }

  @override
  void dispose() {
    _sayac?.cancel();
    _epostaKontrolcusu.dispose();
    super.dispose();
  }

  void _beklemeyiBaslat() {
    _sayac?.cancel();
    setState(() => _kalan = _beklemeSuresi);
    _sayac = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _kalan--);
      if (_kalan <= 0) t.cancel();
    });
  }

  Future<void> _gonder() async {
    // "Tekrar gönder" gönderildi görünümünden çağrılır; o sırada form
    // ağaçta olmadığından doğrulama yalnızca form görünürken yapılır.
    final form = _formKey.currentState;
    if (form != null && !form.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _gonderiliyor = true;
      _hata = null;
    });

    try {
      await _authService.sendPasswordResetEmail(_epostaKontrolcusu.text);
      if (!mounted) return;
      setState(() => _gonderildi = true);
      _beklemeyiBaslat();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      // Kayıtlı olmayan adres için de "gönderildi" gösterilir: aksi hâlde
      // bu ekran, bir e-postanın üye olup olmadığını sorgulamaya yarar.
      if (e.code == 'user-not-found') {
        setState(() => _gonderildi = true);
        _beklemeyiBaslat();
        return;
      }
      setState(() {
        _hata = switch (e.code) {
          'invalid-email' => 'Geçerli bir e-posta adresi girin.',
          'network-request-failed' =>
            'Bağlantı kurulamadı. İnternetinizi kontrol edip tekrar deneyin.',
          'too-many-requests' =>
            'Çok fazla deneme yapıldı. Lütfen biraz sonra tekrar deneyin.',
          _ => 'Bağlantı gönderilemedi. Lütfen tekrar deneyin.',
        };
      });
    } catch (_) {
      if (mounted) {
        setState(() => _hata = 'Bağlantı gönderilemedi. Lütfen tekrar deneyin.');
      }
    } finally {
      if (mounted) setState(() => _gonderiliyor = false);
    }
  }

  void _girisEkraninaDon() {
    Navigator.of(context).pop(_epostaKontrolcusu.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<String>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _girisEkraninaDon();
      },
      child: GirisKabugu(
        baslik: const GirisBasligi(
          baslik: 'Şifrenizi mi\nunuttunuz?',
          aciklama: 'Endişelenmeyin; yeni şifre belirlemeniz bir dakika sürer.',
        ),
        icerik: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _gonderildi ? _gonderildiGorunumu() : _formGorunumu(),
        ),
      ),
    );
  }

  Widget _formGorunumu() {
    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('form'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Şifre sıfırlama', style: AppTextStyles.headingLarge),
          const SizedBox(height: 4),
          Text(
            'Üye olurken kullandığınız e-posta adresini yazın. '
            'Size yeni şifre belirleme bağlantısı gönderelim.',
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _epostaKontrolcusu,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.send,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            autofocus: widget.eposta.isEmpty,
            onFieldSubmitted: (_) => _gonder(),
            decoration: const InputDecoration(
              labelText: 'E-posta',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
            validator: (v) {
              final e = (v ?? '').trim();
              if (e.isEmpty) return 'E-posta adresinizi yazın.';
              if (!e.contains('@') || !e.contains('.')) {
                return 'Geçerli bir e-posta adresi girin.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          if (_hata != null) ...[
            GirisHataKutusu(mesaj: _hata!),
            const SizedBox(height: 14),
          ],
          PrimaryButton(
            label: 'Bağlantıyı Gönder',
            icon: Icons.send_rounded,
            isLoading: _gonderiliyor,
            onTap: _gonderiliyor ? null : _gonder,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _girisEkraninaDon,
            child: const Text('Giriş ekranına dön'),
          ),
        ],
      ),
    );
  }

  Widget _gonderildiGorunumu() {
    final eposta = _epostaKontrolcusu.text.trim();
    return Column(
      key: const ValueKey('gonderildi'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.mark_email_read_outlined,
                size: 34, color: AppColors.primary),
          ),
        ),
        const SizedBox(height: 16),
        Text('E-postanızı kontrol edin',
            style: AppTextStyles.headingLarge, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            style: AppTextStyles.bodyMedium,
            children: [
              TextSpan(
                text: eposta,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const TextSpan(
                text: ' adresiyle kayıtlı bir hesap varsa şifre sıfırlama '
                    'bağlantısını gönderdik. Birkaç dakika içinde gelmezse '
                    'İstenmeyen (Spam) klasörüne de bakın.',
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 22),
        PrimaryButton(
          label: 'Giriş Ekranına Dön',
          onTap: _girisEkraninaDon,
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _kalan > 0 || _gonderiliyor ? null : _gonder,
          child: Text(_kalan > 0
              ? 'Tekrar gönder ($_kalan sn)'
              : 'Bağlantıyı tekrar gönder'),
        ),
        TextButton(
          onPressed: () => setState(() {
            _gonderildi = false;
            _hata = null;
          }),
          child: Text('Farklı bir adres yaz',
              style: AppTextStyles.bodySmall
                  .copyWith(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
