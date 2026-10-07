import 'package:car_rental_mvp/data/models/user_model.dart';
import 'package:car_rental_mvp/data/services/auth_service.dart';
import 'package:car_rental_mvp/data/services/firestore_service.dart';
import 'package:car_rental_mvp/ui/screens/ana_kabuk.dart';
import 'package:car_rental_mvp/ui/screens/auth/login_screen.dart';
import 'package:car_rental_mvp/ui/screens/profile/change_password_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/legal_texts.dart';
import '../../../core/navigation/app_page_route.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/helpers.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tasarim.dart';
import '../hesabim_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _surnameController;
  late TextEditingController _phoneController;

  AppUser? _user;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _surnameController = TextEditingController();
    _phoneController = TextEditingController();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _surnameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final user = await _authService.getCurrentUserProfile();
    if (!mounted) return;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }
    _nameController.text = user.name;
    _surnameController.text = user.surname;
    _phoneController.text = user.phone;
    setState(() {
      _user = user;
      _isLoading = false;
    });
  }

  void _startEditing() {
    setState(() => _isEditing = true);
  }

  void _cancelEditing() {
    // Orijinal değerlere geri dön
    _nameController.text = _user?.name ?? '';
    _surnameController.text = _user?.surname ?? '';
    _phoneController.text = _user?.phone ?? '';
    setState(() => _isEditing = false);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_user == null) return;

    setState(() => _isSaving = true);

    try {
      await _firestoreService.updateUser(_user!.uid, {
        'name': _nameController.text.trim(),
        'surname': _surnameController.text.trim(),
        'phone': _phoneController.text.trim(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil güncellendi.')),
        );
        setState(() => _isEditing = false);
        _loadProfile(); // güncel veriyi tekrar çek
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _goToChangePassword() {
    context.sayfayaGit(const ChangePasswordScreen());
  }

  /// Kampanya iletişimi onayını verir veya geri alır.
  ///
  /// Uygulamadaki tek açık rıza; isteğe bağlıdır ve her an geri alınabilir.
  /// Verildiği ve geri alındığı an ayrı alanlara yazılır: ispat yükü
  /// Şirket'tedir ve onay/ret İYS'ye bu tarihlerle yüklenir. firestore.rules
  /// tarihlerin sunucu saatiyle yazılmasını zorunlu tutar.
  Future<void> _toggleKampanyaOnayi(bool yeniDeger) async {
    if (_user == null) return;

    setState(() => _isSaving = true);
    try {
      await _firestoreService.updateUser(_user!.uid, {
        'kampanyaOnayi': yeniDeger,
        if (yeniDeger) ...{
          'kampanyaOnayTarihi': FieldValue.serverTimestamp(),
          'kampanyaMetinSurumu': SirketBilgileri.sonGuncelleme,
        } else
          'kampanyaRetTarihi': FieldValue.serverTimestamp(),
      });
      await _loadProfile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(yeniDeger
              ? 'Kampanya onayınız kaydedildi.'
              : 'Kampanya onayınız geri alındı. Kampanya iletisi gönderilmeyecek.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Onay güncellenemedi. Tekrar deneyin.')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Hesap silme akışı — KVKK m.7 ve App Store Guideline 5.1.1(v) gereği.
  Future<void> _deleteAccount() async {
    final passwordController = TextEditingController();

    final onaylandi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hesabınızı silmek istiyor musunuz?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bu işlem geri alınamaz. Aşağıdaki verilerinizin tamamı '
              'kalıcı olarak silinecektir:',
            ),
            const SizedBox(height: 8),
            const Text(
              '•  Hesabınız ve giriş bilgileriniz\n'
              '•  Ad, soyad, telefon ve e-posta bilgileriniz\n'
              '•  Favori araç listeniz\n'
              '•  Uygulama üzerinden ilettiğiniz rezervasyon talepleri',
              style: TextStyle(height: 1.5),
            ),
            const SizedBox(height: 12),
            const Text(
              'Güvenliğiniz için şifrenizi tekrar girin:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: passwordController,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Şifre',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Hesabımı Sil',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );

    if (onaylandi != true) {
      passwordController.dispose();
      return;
    }

    final password = passwordController.text;
    passwordController.dispose();

    if (password.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Şifrenizi girmeniz gerekiyor.')),
        );
      }
      return;
    }

    setState(() => _isSaving = true);

    try {
      await _authService.deleteAccount(currentPassword: password);
      if (!mounted) return;

      // Hesap silindi — tüm gezinme geçmişi temizlenip girişe dönülür.
      context.sayfayaSifirla(const LoginScreen());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hesabınız ve verileriniz silindi.')),
      );
    } catch (e) {
      if (!mounted) return;
      final hata = e.toString();
      String mesaj = 'Hesap silinemedi. Lütfen tekrar deneyin.';
      if (hata.contains('wrong-password') ||
          hata.contains('invalid-credential')) {
        mesaj = 'Şifre hatalı.';
      } else if (hata.contains('auth-kaydi-silinemedi')) {
        mesaj = 'Verileriniz silindi ancak hesap kaydı kapatılamadı. '
            'Lütfen tekrar deneyin.';
      } else if (hata.contains('network')) {
        mesaj = 'Bağlantı hatası. İnternetinizi kontrol edin.';
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mesaj)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Çıkışta misafir olarak ana sayfaya dönülür; giriş ekranına
  /// zorlanmaz, araçlar üyeliksiz de incelenebilir.
  Future<void> _cikisYap() async {
    await _authService.signOut();
    if (mounted) context.sayfayaSifirla(const AnaKabuk());
  }

  @override
  Widget build(BuildContext context) {
    final cikis = BaslikDugmesi(
      ikon: Icons.logout_rounded,
      etiket: 'Çıkış',
      onTap: _isSaving ? () {} : _cikisYap,
    );

    if (_isLoading || _user == null) {
      return SekmeIskeleti(
        baslik: 'Hesabım',
        eylemler: [cikis],
        binenKart: _isLoading
            ? const SizedBox(
                height: 96, child: Center(child: CircularProgressIndicator()))
            : const BosDurum(
                ikon: Icons.cloud_off_rounded,
                baslik: 'Profil yüklenemedi',
                aciklama: 'İnternet bağlantınızı kontrol edip tekrar deneyin.',
              ),
      );
    }

    final u = _user!;
    return SekmeIskeleti(
      baslik: 'Hesabım',
      aciklama: 'Bilgileriniz, tercihleriniz ve yasal metinler.',
      eylemler: [cikis],
      binenKart: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.primaryLight,
            child: Text(
              u.name.isNotEmpty ? AppHelpers.buyukHarf(u.name[0]) : '?',
              style: AppTextStyles.headingLarge
                  .copyWith(color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(u.fullName,
                    style: AppTextStyles.headingMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text(u.email,
                    style: AppTextStyles.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (!_isEditing)
            TextButton(
              onPressed: _startEditing,
              child: const Text('Düzenle'),
            ),
        ],
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
          sliver: SliverList.list(children: [
            if (_isEditing) _duzenlemeFormu() else _bilgiler(u),
            const SizedBox(height: 24),
            MenuGrubu(baslik: 'Güvenlik', satirlar: [
              MenuSatiri(
                ikon: Icons.lock_outline_rounded,
                baslik: 'Şifre Değiştir',
                onTap: _goToChangePassword,
              ),
            ]),
            const SizedBox(height: 24),

            // ── Kampanya iletişimi onayı (isteğe bağlı) ──
            // Uygulamadaki tek açık rıza. Kiralama rızaya dayanmadığı
            // için anahtar kapalıyken hiçbir işlev kısıtlanmaz; alt yazı
            // bunu açıkça söyler.
            MenuGrubu(baslik: 'İletişim Tercihleri', satirlar: [
              MenuSatiri(
                ikon: Icons.campaign_outlined,
                baslik: 'SMS ve WhatsApp ile kampanyalar',
                altBaslik: u.kampanyaOnayi
                    ? LegalTexts.kampanyaProfilAcik
                    : LegalTexts.kampanyaProfilKapali,
                sag: Switch(
                  value: u.kampanyaOnayi,
                  onChanged: _isSaving ? null : _toggleKampanyaOnayi,
                ),
              ),
            ]),
            const SizedBox(height: 24),
            const DestekGrubu(),
            const SizedBox(height: 24),
            YasalGrup(satirlar: [
              YasalGrup.aydinlatma(context),
              YasalGrup.acikRiza(context),
              YasalGrup.gizlilik(context),
              YasalGrup.kullanim(context),
              YasalGrup.gorselKaynaklari(context),
            ]),
            const SizedBox(height: 24),

            // ── Hesap silme (KVKK m.7) ──
            // Açıklama LegalTexts'ten gelir: aydınlatma metninin
            // 6. maddesi ile aynı kapsamı söyler.
            Text(LegalTexts.hesapSilmeBilgisi, style: AppTextStyles.caption),
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Hesabımı Sil',
              icon: Icons.delete_outline_rounded,
              variant: PrimaryButtonVariant.tehlike,
              height: 50,
              onTap: _isSaving ? null : _deleteAccount,
            ),
          ]),
        ),
      ],
    );
  }

  Widget _bilgiler(AppUser u) {
    return MenuGrubu(baslik: 'Kişisel Bilgiler', satirlar: [
      MenuSatiri(
          ikon: Icons.person_outline_rounded,
          baslik: u.fullName,
          altBaslik: 'Ad soyad'),
      MenuSatiri(
          ikon: Icons.phone_iphone_rounded,
          baslik: u.phone.isEmpty ? '—' : u.phone,
          altBaslik: 'Cep telefonu'),
      MenuSatiri(
          ikon: Icons.mail_outline_rounded,
          baslik: u.email,
          altBaslik: 'E-posta (değiştirilemez)'),
    ]);
  }

  Widget _duzenlemeFormu() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: Tasarim.kart(),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Bilgileri düzenle', style: AppTextStyles.headingMedium),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Ad',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Gerekli' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _surnameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Soyad'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Gerekli' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              maxLength: 11,
              decoration: const InputDecoration(
                labelText: 'Cep telefonu',
                prefixIcon: Icon(Icons.phone_iphone_rounded),
                counterText: '',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Gerekli';
                if (v.length < 10) return 'Geçersiz numara';
                return null;
              },
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Kaydet',
              isLoading: _isSaving,
              onTap: _isSaving ? null : _save,
            ),
            const SizedBox(height: 10),
            PrimaryButton(
              label: 'Vazgeç',
              variant: PrimaryButtonVariant.outlined,
              height: 50,
              onTap: _isSaving ? null : _cancelEditing,
            ),
          ],
        ),
      ),
    );
  }
}
