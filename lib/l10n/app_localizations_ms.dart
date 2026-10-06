// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malay (`ms`).
class AppLocalizationsMs extends AppLocalizations {
  AppLocalizationsMs([String locale = 'ms']) : super(locale);

  @override
  String get appTitle => 'Smart Communication';

  @override
  String get chooseLanguageTitle => 'Pilih bahasa anda';

  @override
  String get chooseLanguageSubtitle =>
      'Anda boleh menukarnya kemudian dalam Tetapan.';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageMalay => 'Bahasa Melayu';

  @override
  String get loginTitle => 'Log masuk';

  @override
  String get emailLabel => 'E-mel';

  @override
  String get passwordLabel => 'Kata laluan';

  @override
  String get loginButton => 'Log masuk';

  @override
  String get noAccountPrompt => 'Pengguna baharu? Daftar akaun';

  @override
  String get registerTitle => 'Daftar akaun';

  @override
  String get nameLabel => 'Nama penuh';

  @override
  String get ageLabel => 'Umur';

  @override
  String get roleLabel => 'Saya ialah';

  @override
  String get roleElderly => 'Warga emas';

  @override
  String get roleCaregiver => 'Penjaga / ahli keluarga';

  @override
  String get registerButton => 'Daftar akaun';

  @override
  String get errorRequired => 'Ruangan ini wajib diisi.';

  @override
  String get errorInvalidEmail => 'Sila masukkan alamat e-mel yang sah.';

  @override
  String get errorWeakPassword =>
      'Kata laluan mesti sekurang-kurangnya 6 aksara.';

  @override
  String get errorInvalidAge => 'Sila masukkan umur yang sah.';

  @override
  String get errorInvalidPhone =>
      'Sila masukkan nombor telefon yang sah, contohnya 012-345 6789.';

  @override
  String get errorEmailInUse => 'E-mel ini telah didaftarkan.';

  @override
  String get errorInvalidCredentials => 'E-mel atau kata laluan salah.';

  @override
  String get errorGeneric => 'Ralat berlaku. Sila cuba lagi.';

  @override
  String get safetySetupTitle => 'Persediaan keselamatan';

  @override
  String get safetySetupIntro =>
      'Tambah sekurang-kurangnya seorang kenalan kecemasan yang dipercayai. Anda boleh menghubungi mereka dengan cepat apabila memerlukan bantuan.';

  @override
  String get addEmergencyContactButton => 'Tambah kenalan kecemasan';

  @override
  String homeGreeting(String name) {
    return 'Helo, $name';
  }

  @override
  String get sosLabel => 'SOS';

  @override
  String get sosHoldHint => 'Tekan dan tahan selama 2 saat';

  @override
  String get sosComingSoon =>
      'Fungsi kecemasan akan ditambah dalam versi akan datang.';

  @override
  String callPrimaryButton(String name) {
    return 'Hubungi $name';
  }

  @override
  String get tileContacts => 'Kenalan';

  @override
  String get tileReminders => 'Peringatan';

  @override
  String get tileSafeZone => 'Zon Selamat';

  @override
  String get tileVoice => 'Pembantu suara';

  @override
  String get comingSoon => 'Akan datang';

  @override
  String get settingsTitle => 'Tetapan';

  @override
  String get languageSetting => 'Bahasa';

  @override
  String get signOut => 'Log keluar';

  @override
  String get caregiverHomeTitle => 'Penjaga';

  @override
  String get caregiverHomeBody =>
      'Warga emas yang dipautkan dan amaran keselamatan mereka akan dipaparkan di sini selepas penyegerakan awan diaktifkan.';

  @override
  String get contactsTitle => 'Kenalan dipercayai';

  @override
  String get addContact => 'Tambah kenalan';

  @override
  String get editContact => 'Sunting kenalan';

  @override
  String get noContacts => 'Belum ada kenalan dipercayai.';

  @override
  String get primaryBadge => 'Utama';

  @override
  String get emergencyBadge => 'Kecemasan';

  @override
  String get phoneOnlyBadge => 'Telefon sahaja';

  @override
  String get callButton => 'Hubungi';

  @override
  String get editButton => 'Sunting';

  @override
  String get removeButton => 'Buang';

  @override
  String get setPrimaryButton => 'Jadikan utama';

  @override
  String get relationshipLabel => 'Hubungan';

  @override
  String get phoneLabel => 'Nombor telefon';

  @override
  String get emergencyContactSwitch => 'Kenalan kecemasan';

  @override
  String get emergencyContactHint => 'Boleh dihubungi semasa kecemasan';

  @override
  String get primaryContactSwitch => 'Kenalan utama';

  @override
  String get primaryContactHint => 'Dihubungi dahulu semasa kecemasan';

  @override
  String get saveButton => 'Simpan';

  @override
  String get cancelButton => 'Batal';

  @override
  String get relDaughter => 'Anak perempuan';

  @override
  String get relSon => 'Anak lelaki';

  @override
  String get relSpouse => 'Pasangan';

  @override
  String get relSibling => 'Adik-beradik';

  @override
  String get relCaregiver => 'Penjaga';

  @override
  String get relFriend => 'Kawan';

  @override
  String get errorDuplicatePhone =>
      'Nombor telefon ini sudah digunakan oleh kenalan dipercayai yang lain.';

  @override
  String get errorLastEmergencyContact =>
      'Anda memerlukan sekurang-kurangnya seorang kenalan kecemasan. Tambah kenalan lain sebelum mengubah kenalan ini.';

  @override
  String get contactSaved => 'Kenalan dipercayai berjaya disimpan.';

  @override
  String get contactRemoved => 'Kenalan dipercayai berjaya dibuang.';

  @override
  String get primaryUpdated => 'Kenalan kecemasan utama berjaya dikemas kini.';

  @override
  String get contactSaveFailed =>
      'Tidak dapat menyimpan kenalan dipercayai. Sila cuba lagi.';

  @override
  String get removeContactTitle => 'Buang kenalan?';

  @override
  String removeContactBody(String name) {
    return '$name akan dibuang daripada senarai kenalan dipercayai anda.';
  }

  @override
  String removePrimaryBody(String name) {
    return '$name ialah kenalan kecemasan utama anda. Pilih kenalan utama yang baharu:';
  }

  @override
  String get dialFailed => 'Tidak dapat membuka pendail telefon.';
}
