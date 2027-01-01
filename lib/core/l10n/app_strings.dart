import 'package:flutter/widgets.dart';

/// Very small translation helper for LibraryHub.
///
/// Texts are written in English in the code and wrapped in `context.tr(...)`.
/// When the app language is Turkish (Profile > Language), the Turkish text
/// from [_turkish] is shown instead. A text with no translation stays English.
/// The language itself comes from MaterialApp's `locale` (see main.dart).
extension AppStrings on BuildContext {
  String tr(String english) {
    if (Localizations.localeOf(this).languageCode != 'tr') return english;
    return _turkish[english] ?? english;
  }

  /// Same as [tr] for values that may be null, e.g. a field's error text.
  String? trn(String? english) => english == null ? null : tr(english);
}

const _turkish = <String, String>{
  'Saved room data may be out of date. Reconnect to change bookings.':
      'Kaydedilen oda bilgileri güncel olmayabilir. Rezervasyonu değiştirmek için internete bağlanın.',
  // Login, sign up, splash
  'Your campus library, in your pocket': 'Kampüs kütüphanen cebinde',
  'Welcome back': 'Tekrar hoş geldin',
  'Log in to continue to LibraryHub': "LibraryHub'a devam etmek için giriş yap",
  'Email': 'E-posta',
  'Password': 'Şifre',
  'Forgot password?': 'Şifreni mi unuttun?',
  'Log in': 'Giriş yap',
  'Logging in...': 'Giriş yapılıyor...',
  "Don't have an account?": 'Hesabın yok mu?',
  'Sign up': 'Kayıt ol',
  'Create account': 'Hesap oluştur',
  'Join LibraryHub to borrow books and book study rooms':
      "Kitap ödünç almak ve çalışma odası ayırmak için LibraryHub'a katıl",
  'Full name': 'Ad soyad',
  'University email': 'Üniversite e-postası',
  'Student ID': 'Öğrenci numarası',
  'At least 8 characters': 'En az 8 karakter',
  'Confirm password': 'Şifreyi onayla',
  'Repeat your password': 'Şifreni tekrar gir',
  'I agree to the Terms of Service and Privacy Policy':
      'Kullanım Koşulları ve Gizlilik Politikası’nı kabul ediyorum',
  'Creating account...': 'Hesap oluşturuluyor...',
  'Already have an account?': 'Zaten hesabın var mı?',
  'Account created': 'Hesap oluşturuldu',
  'Welcome to LibraryHub, {name}!': "LibraryHub'a hoş geldin, {name}!",
  'Continue': 'Devam',
  'Too short': 'Çok kısa',
  'Weak': 'Zayıf',
  'Medium': 'Orta',
  'Good': 'İyi',
  'Strong': 'Güçlü',

  // Forgot password
  'Reset password': 'Şifre sıfırlama',
  "Enter your email and we'll send you a link to reset your password.":
      'E-postanı gir, şifreni sıfırlaman için sana bir bağlantı gönderelim.',
  'Send reset link': 'Sıfırlama bağlantısı gönder',
  'Sending...': 'Gönderiliyor...',
  'Check your email': 'E-postanı kontrol et',
  "If an account exists for this email, we've sent a link to reset your password.":
      'Bu e-postaya ait bir hesap varsa şifreni sıfırlaman için bir bağlantı gönderdik.',
  'Back to login': 'Girişe dön',

  // Form errors (auth_validators.dart)
  'Full name is required': 'Ad soyad gerekli',
  'Student ID is required': 'Öğrenci numarası gerekli',
  'Password is required': 'Şifre gerekli',
  'Current password is required': 'Mevcut şifre gerekli',
  'Email is required': 'E-posta gerekli',
  'Please enter a valid email': 'Geçerli bir e-posta gir',
  'Please use your university email': 'Üniversite e-postanı kullan',
  'Password must be at least 8 characters': 'Şifre en az 8 karakter olmalı',
  'Please confirm your password': 'Şifreni onayla',
  'Passwords do not match': 'Şifreler eşleşmiyor',
  'New password must be different from the current one':
      'Yeni şifre mevcut şifreden farklı olmalı',
  'Current password is incorrect': 'Mevcut şifre yanlış',

  // Firebase errors (auth_service.dart, auth_provider.dart)
  'Email or password is incorrect.': 'E-posta veya şifre yanlış.',
  'No account found with this email.': 'Bu e-postaya ait hesap bulunamadı.',
  'An account already exists with this email.':
      'Bu e-postayla zaten bir hesap var.',
  'Password is too weak. Use at least 8 characters.':
      'Şifre çok zayıf. En az 8 karakter kullan.',
  'Please enter a valid email.': 'Geçerli bir e-posta gir.',
  'This account has been disabled.': 'Bu hesap devre dışı bırakılmış.',
  'Too many attempts. Please wait a moment and try again.':
      'Çok fazla deneme yapıldı. Biraz bekleyip tekrar dene.',
  'No internet connection. Please try again.':
      'İnternet bağlantısı yok. Lütfen tekrar dene.',
  'Please log in again to change your password.':
      'Şifreni değiştirmek için tekrar giriş yap.',
  'Please log in again.': 'Lütfen tekrar giriş yap.',
  'Something went wrong. Please try again.':
      'Bir şeyler ters gitti. Lütfen tekrar dene.',
  'Something went wrong. Check your connection and try again.':
      'Bir şeyler ters gitti. Bağlantını kontrol edip tekrar dene.',
  'Could not load your profile. Please try again.':
      'Profilin yüklenemedi. Lütfen tekrar dene.',
  'Offline. Data may be out of date (saved {time}).':
  'Çevrimdışı. Veriler eski olabilir (kayıt: {time}).',
  // Profile
  'Profile': 'Profil',
  'Edit': 'Düzenle',
  'Add your name': 'Adını ekle',
  "You're offline. Showing your profile saved on {time}.":
      'Çevrimdışısın. {time} tarihinde kaydedilen profilin gösteriliyor.',
  'Try Again': 'Tekrar dene',
  'Account': 'Hesap',
  'My Borrowings': 'Ödünç aldıklarım',
  'My Room Reservations': 'Oda rezervasyonlarım',
  'Change Password': 'Şifre değiştir',
  'Preferences': 'Tercihler',
  'Notifications': 'Bildirimler',
  'Due date reminders': 'Teslim tarihi hatırlatıcıları',
  'Dark mode': 'Karanlık mod',
  'Language': 'Dil',
  'Language set to {language}.': 'Dil {language} olarak ayarlandı.',
  'Support': 'Destek',
  'Help & FAQ': 'Yardım ve SSS',
  'About LibraryHub': 'LibraryHub hakkında',
  'Log out': 'Çıkış yap',
  'Log out?': 'Çıkış yapılsın mı?',
  'You will need to log in again to use LibraryHub.':
      "LibraryHub'ı kullanmak için tekrar giriş yapman gerekecek.",
  'Cancel': 'İptal',
  'Delete account': 'Hesabı sil',
  'Delete account?': 'Hesap silinsin mi?',
  'Your profile and saved data will be permanently deleted. '
          'Enter your password to confirm.':
      'Profilin ve kayıtlı verilerin kalıcı olarak silinecek. '
          'Onaylamak için şifreni gir.',
  'Delete': 'Sil',
  'Your account has been deleted.': 'Hesabın silindi.',

  // Edit profile
  'Edit Profile': 'Profili düzenle',
  'Your full name': 'Adın ve soyadın',
  'Email is your login and cannot be changed.':
      'E-posta giriş bilgin olduğu için değiştirilemez.',
  'Phone number': 'Telefon numarası',
  'Save changes': 'Değişiklikleri kaydet',
  'Saving...': 'Kaydediliyor...',
  'Profile updated.': 'Profil güncellendi.',
  "Saved on this device. It will sync when you're back online.":
      'Bu cihaza kaydedildi. İnternete bağlanınca senkronize edilecek.',

  // Change password
  'Your new password must be at least 8 characters.':
      'Yeni şifren en az 8 karakter olmalı.',
  'Current password': 'Mevcut şifre',
  'New password': 'Yeni şifre',
  'Confirm new password': 'Yeni şifreyi onayla',
  'Repeat the new password': 'Yeni şifreyi tekrar gir',
  'Update password': 'Şifreyi güncelle',
  'Updating...': 'Güncelleniyor...',
  'Password updated': 'Şifre güncellendi',
  'Your password has been changed successfully.':
      'Şifren başarıyla değiştirildi.',
  'OK': 'Tamam',

  // Notifications
  'Due date reminders are off. You can turn them on in Profile.':
      "Teslim tarihi hatırlatıcıları kapalı. Profil'den açabilirsin.",

  // Help & FAQ
  'How long can I borrow a book?': 'Bir kitabı ne kadar süre ödünç alabilirim?',
  'When you reserve a book you choose the duration, from 1 to 30 days. '
          'You can see the due date in My Borrowings.':
      'Kitap ayırırken süreyi 1 ile 30 gün arasında seçersin. '
          "Teslim tarihini Ödünç aldıklarım'da görebilirsin.",
  'Can I extend a borrowing?': 'Ödünç süresini uzatabilir miyim?',
  'Yes. Open My Borrowings and tap Extend to add 7 more days to the due date.':
      "Evet. Ödünç aldıklarım'ı aç ve teslim tarihine 7 gün eklemek için "
          'Uzat’a dokun.',
  'How do I book a study room?': 'Çalışma odasını nasıl ayırırım?',
  'Go to the Rooms tab, choose a room and pick a free time slot.':
      'Odalar sekmesine git, bir oda seç ve boş bir saat aralığı belirle.',
  'How do I cancel a room reservation?': 'Oda rezervasyonunu nasıl iptal ederim?',
  'Open My Room Reservations from your Profile and cancel the booking there.':
      "Profil'den Oda rezervasyonlarım'ı aç ve rezervasyonu oradan iptal et.",
  'How do due date reminders work?': 'Teslim tarihi hatırlatıcıları nasıl çalışır?',
  'When Due date reminders is on, books that are due appear on Home and '
          'in Notifications. You can turn it off in Profile.':
      'Teslim tarihi hatırlatıcıları açıkken teslim zamanı gelen kitaplar '
          "Ana sayfa'da ve Bildirimler'de görünür. Profil'den kapatabilirsin.",
  'Can I use the app without internet?': 'Uygulamayı internetsiz kullanabilir miyim?',
  'Yes. Your profile and recently loaded data stay visible offline. '
          'To make, edit or cancel a room booking, you need a connection.':
      'Evet. Profilini ve son verileri internetsiz görebilirsin. Oda rezervasyonu yapmak, değiştirmek veya iptal etmek için internet gerekir.',
  'I forgot my password. What should I do?': 'Şifremi unuttum. Ne yapmalıyım?',
  'Tap Forgot password? on the Login screen and we will email you a reset link.':
      'Giriş ekranında "Şifreni mi unuttun?"a dokun, sana bir sıfırlama '
          'bağlantısı gönderelim.',
  'Still need help? Ask at the library front desk.':
      'Hâlâ yardıma mı ihtiyacın var? Kütüphane danışmasına sorabilirsin.',
};
