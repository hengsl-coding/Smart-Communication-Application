// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malay (`ms`).
class AppLocalizationsMs extends AppLocalizations {
  AppLocalizationsMs([String locale = 'ms']) : super(locale);

  @override
  String get appTitle => 'PulseChat';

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
  String get errorPhoneInUse =>
      'Nombor telefon ini sudah digunakan oleh akaun PulseChat lain. Setiap akaun perlu nombornya sendiri.';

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
  String get careChatButtonHint =>
      'Tanya tentang menjaga ahli keluarga anda atau menggunakan PulseChat';

  @override
  String get careChatWelcome =>
      'Hai! Tanya saya tentang menjaga ahli keluarga anda (contohnya jatuh, makanan, ubat atau penipuan) atau cara menggunakan PulseChat. Dalam kecemasan, hubungi 999.';

  @override
  String get careChatSuggestFalls => 'Bagaimana mencegah jatuh di rumah?';

  @override
  String get careChatSuggestSafeZone =>
      'Bagaimana amaran Zon Selamat berfungsi?';

  @override
  String get careChatSuggestScams =>
      'Apakah penipuan yang menyasarkan warga emas?';

  @override
  String get careChatHint => 'Tanya apa sahaja';

  @override
  String get careChatSend => 'Hantar';

  @override
  String get careChatThinking => 'Sedang berfikir...';

  @override
  String careChatContact(String name) {
    return 'Ini cara menghubungi $name:';
  }

  @override
  String careChatOpenChat(String name) {
    return 'Sembang dengan $name';
  }

  @override
  String get careSetSpeechRate => 'Kelajuan bercakap';

  @override
  String get careSetTextSize => 'Saiz teks';

  @override
  String careSetEmergencyAlerts(String name) {
    return 'Amaran kecemasan $name';
  }

  @override
  String careSetSafeZoneAlerts(String name) {
    return 'Amaran Zon Selamat $name';
  }

  @override
  String get careValueOn => 'hidup';

  @override
  String get careValueOff => 'tutup';

  @override
  String careSettingDone(String setting, String value) {
    return 'Siap: $setting kini $value.';
  }

  @override
  String careSettingFailed(String setting) {
    return 'Maaf, saya tidak dapat menukar $setting. Anda boleh menukarnya dalam Tetapan.';
  }

  @override
  String careSettingConfirmOff(String setting, String name) {
    return 'Tutup $setting? Anda tidak akan diberitahu jika sesuatu berlaku kepada $name.';
  }

  @override
  String get careSettingTurnOff => 'Tutup';

  @override
  String get careSettingUndo => 'Buat asal';

  @override
  String careChatVideoCall(String name) {
    return 'Panggilan video $name';
  }

  @override
  String careDoingCall(String name) {
    return 'Memanggil $name...';
  }

  @override
  String careDoingVideoCall(String name) {
    return 'Memulakan panggilan video dengan $name...';
  }

  @override
  String careDoingChat(String name) {
    return 'Membuka sembang anda dengan $name...';
  }

  @override
  String careDoingReport(String name) {
    return 'Membuka laporan $name...';
  }

  @override
  String careDoingDetails(String name) {
    return 'Membuka amaran dan butiran $name...';
  }

  @override
  String careDoingAskOk(String name) {
    return 'Bertanya kepada $name: Anda OK?';
  }

  @override
  String get careAssistantActsSwitch =>
      'Benarkan ia melakukan apa yang saya minta';

  @override
  String get careAssistantActsHint =>
      'Memanggil, panggilan video, membuka sembang dan laporan apabila anda meminta dengan jelas. Tutup: ia hanya menunjukkan butang.';

  @override
  String get careAssistantAloudSwitch => 'Bacakan jawapan';

  @override
  String careChatOpenReport(String name) {
    return 'Buka laporan $name';
  }

  @override
  String careChatOpenDetails(String name) {
    return '$name: amaran dan butiran';
  }

  @override
  String get careChatListening => 'Sedang mendengar... tanya soalan anda';

  @override
  String get careChatFailed => 'Maaf, saya tidak dapat menjawab sekarang.';

  @override
  String get careChatRetry => 'Cuba lagi';

  @override
  String get careChatClear => 'Kosongkan sembang';

  @override
  String get careChatUnavailable => 'Pembantu AI tidak tersedia sekarang.';

  @override
  String get contactAccountDeleted => 'Telah memadam akaun PulseChat';

  @override
  String get linkErrorNotCaregiver => 'Akaun itu bukan akaun penjaga.';

  @override
  String get linkErrorNotAllowed =>
      'PulseChat tidak dapat melakukan ini sekarang. Sila kemas kini aplikasi, atau cuba lagi nanti.';

  @override
  String get inviteButton => 'Jemput untuk berhubung';

  @override
  String get inviteNotNow => 'Bukan sekarang';

  @override
  String get inviteCancel => 'Batalkan jemputan';

  @override
  String get inviteSentBadge => 'Jemputan dihantar';

  @override
  String inviteOffer(String name) {
    return '$name menggunakan PulseChat sebagai penjaga. Jemput mereka untuk berhubung: selepas mereka terima, mereka akan menerima amaran keselamatan anda dan boleh bersembang serta menelefon anda dalam aplikasi.';
  }

  @override
  String inviteSentNote(String name) {
    return 'Jemputan dihantar kepada $name. Mereka akan dihubungkan selepas menerimanya dalam aplikasi mereka.';
  }

  @override
  String inviteSent(String name) {
    return 'Jemputan dihantar kepada $name';
  }

  @override
  String inviteAskTitle(String name) {
    return 'Jemput $name untuk berhubung?';
  }

  @override
  String inviteAskBody(String name) {
    return '$name menggunakan PulseChat sebagai penjaga. Selepas mereka terima, mereka akan menerima amaran keselamatan anda dan boleh bersembang serta menelefon anda dalam aplikasi. Anda boleh membuang mereka pada bila-bila masa.';
  }

  @override
  String get invitationsTitle => 'Jemputan';

  @override
  String careInvitedYou(String name) {
    return '$name mahu anda menjadi penjaga mereka';
  }

  @override
  String get invitationDetail =>
      'Terima untuk menerima amaran keselamatan mereka, dan untuk bersembang serta menelefon dalam aplikasi.';

  @override
  String get invitationAccept => 'Terima';

  @override
  String get invitationDecline => 'Tolak';

  @override
  String invitationAccepted(String name) {
    return 'Anda kini berhubung dengan $name';
  }

  @override
  String get invitationFailed =>
      'Jemputan tidak dapat dijawab. Sila cuba lagi.';

  @override
  String get contactAccountMissing => 'Akaun tidak dijumpai';

  @override
  String contactAccountMissingNote(String name) {
    return 'Akaun PulseChat $name tidak lagi dijumpai, mungkin telah dipadam. Jika ya, buang pautan di bawah; anda masih boleh menelefonnya.';
  }

  @override
  String contactAccountDeletedNote(String name) {
    return '$name telah memadam akaun PulseChat, jadi sembang, panggilan aplikasi dan amaran kepadanya telah berhenti. Anda masih boleh menelefonnya, atau membuang kenalan ini.';
  }

  @override
  String careAccountDeleted(String name) {
    return '$name telah memadam akaun PulseChat dan tidak lagi dipautkan.';
  }

  @override
  String get careDismiss => 'OK';

  @override
  String get careNavHome => 'Utama';

  @override
  String get careNavAlerts => 'Amaran';

  @override
  String get careAllWell => 'Semua orang OK';

  @override
  String careAlertsNeedYou(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count amaran memerlukan anda',
      one: '1 amaran memerlukan anda',
    );
    return '$_temp0';
  }

  @override
  String get careTapToSee => 'Tekan untuk lihat';

  @override
  String get careNeedsAttention => 'Memerlukan perhatian anda';

  @override
  String get careCall => 'Panggil';

  @override
  String get careChat => 'Sembang';

  @override
  String get careDetails => 'Butiran';

  @override
  String get careReportsTitle => 'Laporan';

  @override
  String careAlertsFor(String name) {
    return 'Amaran untuk $name';
  }

  @override
  String get careAlertSettings => 'Amaran yang anda terima';

  @override
  String careNotSharing(String name) {
    return '$name belum berkongsi kesejahteraan mereka dengan anda.';
  }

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

  @override
  String get remindersTitle => 'Peringatan';

  @override
  String get addReminder => 'Tambah peringatan';

  @override
  String get editReminder => 'Sunting peringatan';

  @override
  String get noReminders =>
      'Belum ada peringatan. Tekan \"Tambah peringatan\" untuk mencipta.';

  @override
  String get categoryMedication => 'Ubat';

  @override
  String get categoryAppointment => 'Temu janji';

  @override
  String get categoryDailyTask => 'Tugasan harian';

  @override
  String get reminderTitleLabel => 'Apa yang perlu diingatkan?';

  @override
  String get reminderTitleHint => 'cth. Pil darah tinggi';

  @override
  String get reminderDetailsLabel => 'Butiran (pilihan)';

  @override
  String get reminderDetailsHint => 'cth. 1 biji selepas sarapan';

  @override
  String get reminderDateLabel => 'Tarikh';

  @override
  String get reminderTimeLabel => 'Masa';

  @override
  String get repeatLabel => 'Ulang';

  @override
  String get repeatOnce => 'Sekali';

  @override
  String get repeatNone => 'Tidak berulang';

  @override
  String repeatWeeklyOn(Object weekday) {
    return 'Setiap minggu pada hari $weekday';
  }

  @override
  String get calendarToday => 'Hari ini';

  @override
  String get calendarPrevMonth => 'Bulan sebelumnya';

  @override
  String get calendarNextMonth => 'Bulan seterusnya';

  @override
  String get calendarTurnedOff => 'Dimatikan';

  @override
  String get routineWhat => 'Apakah ia?';

  @override
  String get routineFood => 'Makan';

  @override
  String get routineOther => 'Lain-lain';

  @override
  String get routineFoodNote =>
      'Apabila tiba masanya, anda akan diminta mengambil gambar makanan. Gemini AI menambah kalorinya ke tab Kesihatan anda.';

  @override
  String get upcomingTitle => 'Akan datang';

  @override
  String get nextAppointmentTitle => 'Temu janji seterusnya';

  @override
  String get taskDetailsHint => 'cth. Di taman bersama Mei Ling';

  @override
  String get calendarTapHint => 'Tekan satu hari untuk menambah temu janji.';

  @override
  String get calendarTapAdd => 'tambah temu janji';

  @override
  String get addChooserTitle => 'Apa yang anda mahu tambah?';

  @override
  String get appointmentHint =>
      'Berjumpa doktor, bertemu kawan, atau apa sahaja pada hari tertentu.';

  @override
  String get newRoutineTitle => 'Tugas harian baharu';

  @override
  String get newAppointmentTitle => 'Temu janji baharu';

  @override
  String get appointmentTitleHint => 'cth. Jumpa Dr Lim';

  @override
  String get appointmentNotesLabel => 'Di mana, dan nota';

  @override
  String get appointmentNotesHint => 'cth. Klinik Kesihatan Cheras, bawa IC';

  @override
  String get calendarTitle => 'Temu janji';

  @override
  String get appointmentAdd => 'Tambah temu janji';

  @override
  String get routineTitle => 'Rutin harian';

  @override
  String get routineHint =>
      'Ubat, makan, waktu tidur dan apa sahaja yang anda lakukan setiap hari.';

  @override
  String routineProgress(int done, int total) {
    return 'Hari ini: $done daripada $total selesai';
  }

  @override
  String get routineEmpty =>
      'Rutin anda masih kosong. Tambah ubat, makan, waktu tidur atau apa sahaja.';

  @override
  String get routineAdd => 'Tambah ke rutin harian';

  @override
  String get routineMedicine => 'Makan ubat';

  @override
  String get routineBreakfast => 'Sarapan';

  @override
  String get routineLunch => 'Makan tengah hari';

  @override
  String get routineDinner => 'Makan malam';

  @override
  String get routineWalk => 'Berjalan kaki';

  @override
  String get routineSleep => 'Waktu tidur';

  @override
  String get mealPhotoButton => 'Ambil gambar makanan saya';

  @override
  String get mealPhotoAsk => 'Ambil gambar makanan anda?';

  @override
  String get mealPhotoAskBody =>
      'Gemini AI akan mengira kalori dan menambahnya ke tab Kesihatan anda.';

  @override
  String get mealPhotoLater => 'Nanti dahulu';

  @override
  String get mealPhotoNotify => 'Buka untuk mengambil gambar makanan anda';

  @override
  String calendarDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count peringatan',
      one: '1 peringatan',
      zero: 'tiada peringatan',
    );
    return '$_temp0';
  }

  @override
  String get repeatDaily => 'Setiap hari';

  @override
  String get repeatWeekly => 'Setiap minggu';

  @override
  String get snoozeLabel => 'Tunda selama';

  @override
  String minutesLabel(int minutes) {
    return '$minutes minit';
  }

  @override
  String get readAloudSwitch => 'Baca dengan kuat apabila berbunyi';

  @override
  String get alarmSwitch => 'Berbunyi seperti jam loceng';

  @override
  String get alarmHint =>
      'Skrin penuh dengan bunyi loceng, walaupun telefon dalam mod senyap. Berbunyi selama 1 minit sehingga anda menjawab.';

  @override
  String get readAloudHint =>
      'Peringatan akan dibacakan apabila anda membukanya.';

  @override
  String scheduleOnce(String date, String time) {
    return 'Sekali pada $date, $time';
  }

  @override
  String scheduleDaily(String time) {
    return 'Setiap hari, $time';
  }

  @override
  String scheduleWeekly(String weekday, String time) {
    return 'Setiap $weekday, $time';
  }

  @override
  String get nextReminderTitle => 'Peringatan seterusnya';

  @override
  String nextAt(String when) {
    return 'Seterusnya: $when';
  }

  @override
  String todayAt(String time) {
    return 'Hari ini, $time';
  }

  @override
  String tomorrowAt(String time) {
    return 'Esok, $time';
  }

  @override
  String get reminderFinished => 'Selesai';

  @override
  String get dueNowTitle => 'Perlu dibuat sekarang';

  @override
  String get takenButton => 'Sudah makan';

  @override
  String get completedButton => 'Selesai';

  @override
  String snoozeButton(int minutes) {
    return 'Tunda $minutes minit';
  }

  @override
  String get readAloudButton => 'Baca kuat';

  @override
  String get replayButton => 'Ulang';

  @override
  String get stopButton => 'Henti';

  @override
  String get closeButton => 'Tutup';

  @override
  String get reminderSaved => 'Peringatan berjaya disimpan.';

  @override
  String get reminderUpdated => 'Peringatan berjaya dikemas kini.';

  @override
  String get reminderDeleted => 'Peringatan berjaya dipadam.';

  @override
  String get reminderSnoozed => 'Peringatan berjaya ditunda.';

  @override
  String get markedTaken => 'Ditanda sudah dimakan.';

  @override
  String get markedDone => 'Ditanda selesai.';

  @override
  String get reminderScheduleFailed =>
      'Tidak dapat menjadualkan peringatan. Sila cuba lagi.';

  @override
  String get reminderNotFound => 'Peringatan ini tidak lagi wujud.';

  @override
  String get errorPastDateTime => 'Sila pilih tarikh dan masa akan datang.';

  @override
  String get deleteReminderTitle => 'Padam peringatan?';

  @override
  String deleteReminderBody(String title) {
    return '\"$title\" dan pemberitahuan akan datangnya akan dipadam.';
  }

  @override
  String get deleteButton => 'Padam';

  @override
  String get notificationsOffBanner =>
      'Pemberitahuan dimatikan. Peringatan hanya akan dipaparkan dalam aplikasi.';

  @override
  String get allowNotificationsButton => 'Benarkan pemberitahuan';

  @override
  String get reminderActiveLabel => 'Peringatan aktif';

  @override
  String get reminderOffBadge => 'Dimatikan';

  @override
  String get statusTaken => 'Sudah dimakan';

  @override
  String get statusCompleted => 'Selesai';

  @override
  String statusSnoozedUntil(String time) {
    return 'Ditunda hingga $time';
  }

  @override
  String get statusPending => 'Belum dibuat';

  @override
  String reminderSpeech(String category, String title, String time) {
    return 'Peringatan $category: $title, pada $time.';
  }

  @override
  String get voiceSettingsTitle => 'Bantuan suara';

  @override
  String get speechRateLabel => 'Kelajuan pertuturan';

  @override
  String get speechRateSlow => 'Perlahan';

  @override
  String get speechRateNormal => 'Biasa';

  @override
  String get speechRateFast => 'Laju';

  @override
  String get autoReadSwitch => 'Bacaan automatik';

  @override
  String get autoReadHint => 'Bacakan peringatan dan amaran secara automatik';

  @override
  String get testVoiceButton => 'Uji suara';

  @override
  String get testVoicePhrase => 'Helo. Saya pembantu suara anda.';

  @override
  String get speakingNow => 'Sedang bercakap…';

  @override
  String get voiceUnavailable =>
      'Bantuan suara tidak tersedia buat masa ini. Maklumat masih dipaparkan pada skrin.';

  @override
  String get speechRateUpdated => 'Kelajuan pertuturan berjaya dikemas kini.';

  @override
  String get readNameButton => 'Baca nama';

  @override
  String contactSpeech(String name, String relationship) {
    return '$name, $relationship anda.';
  }

  @override
  String get safeZoneIntroTitle => 'Sediakan Zon Selamat?';

  @override
  String get safeZoneIntroBody =>
      'Zon Selamat ialah kawasan seperti rumah anda. Aplikasi boleh memberi amaran apabila anda meninggalkannya. Anda juga boleh melakukannya kemudian.';

  @override
  String get setUpSafeZoneButton => 'Sediakan Zon Selamat';

  @override
  String get skipForNowButton => 'Langkau dahulu';

  @override
  String get editSafeZoneButton => 'Sunting Zon Selamat';

  @override
  String get noSafeZone => 'Belum ada Zon Selamat yang disediakan.';

  @override
  String get safeZoneNameLabel => 'Nama tempat ini';

  @override
  String get safeZoneDefaultName => 'Rumah';

  @override
  String get safeZoneRadiusLabel => 'Saiz kawasan';

  @override
  String get safeZoneCentreLabel => 'Pusat kawasan';

  @override
  String get useCurrentLocationButton => 'Guna lokasi semasa saya';

  @override
  String centreSetAt(String time, int accuracy) {
    return 'Ditetapkan ke lokasi anda pada $time (±$accuracy m)';
  }

  @override
  String get centreAlreadySet =>
      'Pusat sudah ditetapkan. Tekan butang untuk mengalihkannya ke lokasi anda sekarang.';

  @override
  String get centreNotSet => 'Belum ditetapkan';

  @override
  String get errorLocationRequired =>
      'Sila tetapkan pusat menggunakan lokasi semasa anda.';

  @override
  String get startMonitoringSwitch => 'Mula pemantauan sekarang';

  @override
  String get safeZoneSaved => 'Zon Selamat berjaya disimpan.';

  @override
  String get monitoringSwitch => 'Pemantauan Zon Selamat';

  @override
  String get monitoringOnHint =>
      'Menyemak lokasi anda setiap 15 saat, juga semasa anda menggunakan aplikasi lain. Ia berhenti jika anda menutup aplikasi daripada senarai aplikasi terkini.';

  @override
  String get monitoringOffHint => 'Pemantauan dimatikan';

  @override
  String statusInside(String name) {
    return 'Anda berada di dalam $name';
  }

  @override
  String statusLeaving(String name) {
    return 'Anda mungkin meninggalkan $name. Sedang memeriksa…';
  }

  @override
  String statusOutside(String name) {
    return 'Anda berada di luar $name';
  }

  @override
  String get statusWaiting => 'Menunggu lokasi anda…';

  @override
  String mapStatusInside(Object name) {
    return 'Di dalam $name';
  }

  @override
  String mapStatusLeaving(Object name) {
    return 'Meninggalkan $name?';
  }

  @override
  String mapStatusOutside(Object name) {
    return 'Di luar $name';
  }

  @override
  String get mapStatusChecking => 'Memeriksa…';

  @override
  String get mapStatusOff => 'Tidak dipantau';

  @override
  String get mapShowAll => 'Tunjukkan semua pada peta';

  @override
  String zoneFromHome(Object distance, Object name) {
    return '$distance dari $name';
  }

  @override
  String zoneCheckedAt(Object time) {
    return 'Diperiksa $time';
  }

  @override
  String zoneSizeOf(Object size) {
    return 'Saiz zon $size';
  }

  @override
  String get safePlacesTitle => 'Tempat selamat';

  @override
  String get safePlaceMain => 'Zon selamat utama';

  @override
  String get pickerTitle => 'Di manakah tempat ini?';

  @override
  String get addPlaceTitle => 'Tambah tempat selamat';

  @override
  String get pickerSearchLabel => 'Cari alamat atau tempat';

  @override
  String get pickerSearchHint => 'cth. Klinik Kesihatan Setapak';

  @override
  String get pickerSearchButton => 'Cari';

  @override
  String get pickerNothingFound =>
      'Tiada hasil. Cuba nama lain, atau tekan pada peta.';

  @override
  String get pickerTapHint =>
      'Atau tekan pada peta untuk meletakkan pin di tempat itu.';

  @override
  String get pickerHere => 'Lokasi saya sekarang';

  @override
  String get pickerNothingYet => 'Belum ada tempat dipilih';

  @override
  String get pickerUse => 'Guna tempat ini';

  @override
  String get placeWhereLabel => 'Di mana';

  @override
  String get placeChooseButton => 'Cari atau pilih pada peta';

  @override
  String get placeHereOption => 'Lokasi saya sekarang';

  @override
  String centreChosen(Object place) {
    return 'Ditetapkan ke: $place';
  }

  @override
  String get outingShopping => 'Membeli barang';

  @override
  String get outingMeal => 'Makan bersama kawan atau keluarga';

  @override
  String get outingClinic => 'Di klinik atau hospital';

  @override
  String get outingExercise => 'Bersenam atau berjalan';

  @override
  String get outingVisiting => 'Melawat keluarga atau kawan';

  @override
  String get outingPrayer => 'Di masjid, kuil atau gereja';

  @override
  String get outingOther => 'Keluar untuk urusan lain';

  @override
  String get outingTitle => 'Mahu keluar?';

  @override
  String get outingHint =>
      'Beritahu keluarga apa yang anda lakukan. Mereka boleh melihat lokasi anda sehingga anda pulang, supaya mereka tidak risau.';

  @override
  String get outingForLabel => 'Selama kira-kira';

  @override
  String outingHours(int hours) {
    return '$hours jam';
  }

  @override
  String get outingStart => 'Beritahu keluarga saya';

  @override
  String outingNow(Object what) {
    return 'Anda telah memberitahu keluarga: $what';
  }

  @override
  String outingUntil(Object time) {
    return 'Sehingga $time';
  }

  @override
  String get outingSharing =>
      'Keluarga anda boleh melihat lokasi anda sehingga anda pulang.';

  @override
  String get outingBack => 'Saya sudah pulang';

  @override
  String get outingExtend => '1 jam lagi';

  @override
  String zoneAtPlace(Object name) {
    return 'Di tempat selamat anda: $name';
  }

  @override
  String zoneNearest(String name, String distance) {
    return 'Tempat selamat terdekat: $name, $distance dari sini';
  }

  @override
  String get zoneLocationLabel => 'Lokasi anda';

  @override
  String zoneAccuracy(Object metres) {
    return 'ketepatan kira-kira $metres m';
  }

  @override
  String get zoneCopyLocation => 'Salin lokasi';

  @override
  String get zoneLocationCopied => 'Lokasi disalin';

  @override
  String caregiverOutNow(Object name, Object what) {
    return '$name sedang keluar: $what';
  }

  @override
  String caregiverOutDetail(Object until, Object updated) {
    return 'Sehingga $until · dikemas kini $updated';
  }

  @override
  String caregiverAlertSafeZoneOuting(Object name, Object what) {
    return '$name keluar dari Zon Selamat: $what';
  }

  @override
  String distanceFromCentre(String distance) {
    return 'Kira-kira $distance dari pusat';
  }

  @override
  String lastChecked(String time) {
    return 'Kali terakhir diperiksa: $time';
  }

  @override
  String get checkNowButton => 'Periksa sekarang';

  @override
  String get locationPermissionRequired =>
      'Kebenaran lokasi diperlukan untuk menggunakan Pemantauan Zon Selamat.';

  @override
  String get locationServiceOff =>
      'Lokasi dimatikan pada telefon ini. Sila hidupkan.';

  @override
  String get locationUnavailable =>
      'Lokasi semasa anda tidak dapat dikesan. Sila cuba lagi.';

  @override
  String get locationInaccurate =>
      'Lokasi anda belum cukup tepat. Bergerak berhampiran tingkap atau di luar boleh membantu.';

  @override
  String get openSettingsButton => 'Buka tetapan';

  @override
  String get grantPermissionButton => 'Beri kebenaran';

  @override
  String get safeZoneExitWarning =>
      'Amaran. Anda telah bergerak keluar dari Zon Selamat anda.';

  @override
  String safeZoneAlertTitle(String name) {
    return 'Anda telah meninggalkan $name';
  }

  @override
  String get caregiverAlertsPending =>
      'Amaran kepada penjaga akan dihantar selepas akaun penjaga dipautkan (memerlukan penyegerakan awan).';

  @override
  String get safeZoneHistoryTitle => 'Amaran Zon Selamat terkini';

  @override
  String safeZoneExitAt(String when) {
    return 'Keluar dari Zon Selamat: $when';
  }

  @override
  String get emergencyActivatedMessage => 'Tindakan kecemasan diaktifkan.';

  @override
  String get fallEmergencyActivatedMessage =>
      'Kemungkinan jatuh dikesan. Tindakan kecemasan diaktifkan.';

  @override
  String get emergencyCancelledMessage => 'Tindakan kecemasan dibatalkan.';

  @override
  String possibleFallPrompt(int seconds) {
    return 'Kemungkinan jatuh dikesan. Adakah anda OK? Tekan Saya OK untuk membatalkan. Bantuan akan diminta dalam $seconds saat.';
  }

  @override
  String get possibleFallTitle => 'Kemungkinan jatuh dikesan';

  @override
  String get possibleFallQuestion => 'Adakah anda OK?';

  @override
  String get countdownSecondsLabel => 'saat sebelum bantuan diminta';

  @override
  String get iAmOkButton => 'Saya OK';

  @override
  String get sendHelpNowButton => 'Minta Bantuan Sekarang';

  @override
  String get emergencyTitle => 'Kecemasan';

  @override
  String get emergencyProcessing => 'Merekod kecemasan anda…';

  @override
  String emergencyRecordedAt(String time) {
    return 'Kecemasan direkod pada $time';
  }

  @override
  String get emergencyLocationSaved =>
      'Lokasi anda disimpan bersama kecemasan ini.';

  @override
  String get emergencyLocationUnavailable => 'Lokasi anda tidak dapat dikesan.';

  @override
  String get emergencyLocationPermissionMissing =>
      'Kebenaran lokasi tidak diberikan, jadi tiada lokasi disimpan.';

  @override
  String get emergencyLocationServiceOff =>
      'Lokasi dimatikan, jadi tiada lokasi disimpan.';

  @override
  String emergencyCallPrompt(String name) {
    return 'Tekan Panggil untuk menelefon $name.';
  }

  @override
  String get emergencyPrimaryContactTitle => 'Kenalan kecemasan utama anda';

  @override
  String get emergencyOtherContactsTitle => 'Kenalan kecemasan lain';

  @override
  String get emergencyNoContact =>
      'Tiada kenalan kecemasan. Sila hubungi seseorang untuk bantuan.';

  @override
  String get emergencyAlertNotSent =>
      'Tiada amaran aplikasi penjaga dihantar: amaran awan belum disediakan. Sila hubungi kenalan anda.';

  @override
  String get stopAlarmButton => 'Hentikan penggera';

  @override
  String get imSafeNowButton => 'Saya sudah selamat';

  @override
  String get tileFallDetection => 'Pengesanan jatuh';

  @override
  String get statusOn => 'Hidup';

  @override
  String get statusOff => 'Mati';

  @override
  String get fallDetectionTitle => 'Pengesanan jatuh';

  @override
  String get fallDetectionSwitch => 'Kesan kemungkinan jatuh';

  @override
  String get fallDetectionHint =>
      'Menggunakan penderia gerakan telefon, juga semasa anda menggunakan aplikasi lain (pemberitahuan menunjukkan ia dihidupkan). Ia berhenti jika anda menutup aplikasi daripada senarai aplikasi terkini. Jika kemungkinan jatuh dikesan, anda ada 15 saat untuk menjawab sebelum bantuan diminta.';

  @override
  String get fallDetectionDisclaimer =>
      'Ini ialah bantuan keselamatan, bukan peranti perubatan. Ia mungkin terlepas sesetengah kejadian jatuh atau bertindak balas kepada gerakan lain.';

  @override
  String get motionSensorsUnavailable =>
      'Penderia gerakan tidak tersedia pada telefon ini.';

  @override
  String get motionCheckTitle => 'Semakan gerakan';

  @override
  String get motionCheckHint =>
      'Tahap penderia secara langsung, digunakan semasa menentukur pengesanan jatuh.';

  @override
  String accelerationLevel(String value) {
    return 'Gerakan: $value m/s²';
  }

  @override
  String rotationLevel(String value) {
    return 'Putaran: $value rad/s';
  }

  @override
  String peakLevels(String acceleration, String rotation) {
    return 'Tertinggi setakat ini: $acceleration m/s², $rotation rad/s';
  }

  @override
  String get resetPeaksButton => 'Set semula tertinggi';

  @override
  String get turnOnToSeeLevels =>
      'Hidupkan pengesanan jatuh untuk melihat tahap penderia.';

  @override
  String get commandNotUnderstood =>
      'Maaf, saya tidak faham. Sila cuba lagi atau pilih satu contoh.';

  @override
  String get commandFailed =>
      'Maaf, tindakan itu tidak dapat dilakukan. Sila cuba lagi.';

  @override
  String get commandUnsupported => 'Maaf, tindakan itu tidak disokong.';

  @override
  String get commandIncomplete =>
      'Permintaan tidak lengkap, jadi tiada tindakan diambil.';

  @override
  String get askWhoToCall => 'Siapa yang anda mahu telefon?';

  @override
  String get askWhichContactName => 'Nama kenalan yang mana patut saya baca?';

  @override
  String get askWhichMessage => 'Mesej yang mana patut saya baca?';

  @override
  String get askWhichNotification => 'Pemberitahuan yang mana patut saya baca?';

  @override
  String get askWhichReminder => 'Peringatan yang mana patut saya baca?';

  @override
  String get askSpeechRate =>
      'Patutkah saya bercakap perlahan, biasa atau laju?';

  @override
  String callingContact(String name) {
    return 'Menelefon $name.';
  }

  @override
  String contactNotFound(String name) {
    return 'Saya tidak dapat mencari kenalan bernama \"$name\".';
  }

  @override
  String get contactIdNotFound => 'Kenalan itu tidak dapat dijumpai.';

  @override
  String whichContact(String name) {
    return 'Lebih daripada satu kenalan sepadan dengan \"$name\". Yang mana satu?';
  }

  @override
  String contactNameSpeech(String name, String relationship) {
    return '$name, $relationship anda.';
  }

  @override
  String get openingContacts => 'Membuka kenalan anda.';

  @override
  String get messageNotFound => 'Mesej itu tidak dapat dijumpai.';

  @override
  String get notificationNotFound => 'Pemberitahuan itu tidak dapat dijumpai.';

  @override
  String get openingNewReminder =>
      'Membuka peringatan baharu. Sila semak butirannya dan tekan Simpan.';

  @override
  String get openingReminders => 'Membuka peringatan anda.';

  @override
  String get noRemindersFound => 'Anda tiada peringatan.';

  @override
  String get whichReminder =>
      'Lebih daripada satu peringatan sepadan. Yang mana satu?';

  @override
  String get emergencyAlreadyActive => 'Tindakan kecemasan sudah aktif.';

  @override
  String get emergencyConfirmQuestion =>
      'Adakah anda mahu memulakan tindakan kecemasan? Tekan Ya atau Tidak.';

  @override
  String get emergencyRequestCancelled => 'Permintaan kecemasan dibatalkan.';

  @override
  String get noSafeZoneSetUp => 'Anda belum menyediakan Zon Selamat.';

  @override
  String get openingSafeZone => 'Membuka Zon Selamat anda.';

  @override
  String get speechStopped => 'Berhenti bercakap.';

  @override
  String get nothingToReplay => 'Belum ada apa-apa untuk diulang.';

  @override
  String get replayingSpeech => 'Mengulang.';

  @override
  String speechRateChanged(String rate) {
    return 'Kelajuan pertuturan ditukar kepada $rate.';
  }

  @override
  String get scamWarningAnnounced => 'Amaran penipuan diumumkan.';

  @override
  String get voiceCommandButton => 'Arahan suara';

  @override
  String get voiceAssistantTitle => 'Pembantu suara';

  @override
  String get voiceSimulatorNote =>
      'Tekan mikrofon dan sebut apa yang anda mahu lakukan, atau taip di bawah. Aplikasi hanya mendengar selepas anda menekan.';

  @override
  String get voiceCommandHint => 'Apa yang perlu saya lakukan untuk anda?';

  @override
  String get sendCommandButton => 'Hantar';

  @override
  String get tryExamplesTitle => 'Cuba sebut';

  @override
  String youSaid(String text) {
    return 'Anda berkata: \"$text\"';
  }

  @override
  String get yesGetHelpButton => 'Ya, dapatkan bantuan';

  @override
  String get noCancelButton => 'Tidak, batal';

  @override
  String get integrationDetailsTitle => 'Butiran integrasi';

  @override
  String get requestFromAiLabel => 'Permintaan daripada subsistem AI';

  @override
  String get resultToAiLabel => 'Keputusan dihantar balik';

  @override
  String get exampleCallDaughter => 'Telefon anak perempuan saya';

  @override
  String get exampleCheckSafeZone => 'Adakah saya di zon selamat?';

  @override
  String get exampleCreateReminder => 'Ingatkan saya makan ubat pukul 8 malam';

  @override
  String get exampleNextReminder => 'Baca peringatan seterusnya';

  @override
  String get exampleSpeakSlower => 'Cakap perlahan';

  @override
  String get exampleRepeat => 'Ulang semula';

  @override
  String get exampleOpenContacts => 'Buka kenalan saya';

  @override
  String get exampleHelp => 'Tolong saya';

  @override
  String reminderNamedNotFound(String name) {
    return 'Saya tidak dapat mencari peringatan bernama \"$name\".';
  }

  @override
  String get errorNetwork => 'Tiada sambungan internet. Sila cuba lagi.';

  @override
  String alertAcknowledgedBy(String name) {
    return 'Amaran kecemasan telah diakui oleh $name.';
  }

  @override
  String get alertNoLinkedCaregivers =>
      'Tiada akaun penjaga yang dipautkan menerima amaran ini. Sila hubungi kenalan anda.';

  @override
  String alertStatusPending(String name) {
    return 'Amaran kepada $name sedang menunggu untuk dihantar.';
  }

  @override
  String alertStatusSubmitted(String name) {
    return 'Amaran telah sampai ke telefon $name. Menunggu $name mengakuinya.';
  }

  @override
  String alertStatusFailed(String name) {
    return 'Amaran kepada $name tidak dapat dihantar. Sila telefon mereka.';
  }

  @override
  String alertStatusAcknowledged(String name) {
    return '$name telah mengakui amaran anda.';
  }

  @override
  String caregiverAlertEmergency(String name) {
    return '$name memerlukan bantuan (SOS)';
  }

  @override
  String caregiverAlertFall(String name) {
    return 'Kemungkinan jatuh: $name';
  }

  @override
  String caregiverAlertSafeZone(String name) {
    return '$name telah meninggalkan Zon Selamat';
  }

  @override
  String get caregiverAlertBody =>
      'Buka aplikasi untuk melihat butiran dan mengakui amaran.';

  @override
  String get caregiverNeedsCloud =>
      'Ciri penjaga memerlukan penyegerakan awan (Firebase), yang belum disediakan dalam versi aplikasi ini.';

  @override
  String get pushNotRegistered =>
      'Pemberitahuan dimatikan pada telefon ini, jadi amaran hanya muncul semasa aplikasi dibuka.';

  @override
  String invitationText(String name, String relationship) {
    return '$name mahu memautkan anda sebagai $relationship mereka. Anda akan menerima amaran keselamatan mereka.';
  }

  @override
  String get acceptButton => 'Terima';

  @override
  String get declineButton => 'Tolak';

  @override
  String get safetyAlertsTitle => 'Amaran keselamatan';

  @override
  String get noSafetyAlerts => 'Tiada amaran keselamatan.';

  @override
  String get linkedElderlyTitle => 'Orang yang anda jaga';

  @override
  String get noLinkedElderly =>
      'Belum ada sesiapa dipautkan. Tekan “Pautkan warga emas” dan masukkan e-mel yang mereka daftarkan.';

  @override
  String get acknowledgeButton => 'Akui';

  @override
  String get alertAcknowledgedSnack =>
      'Amaran diakui. Aplikasi mereka akan menunjukkan bahawa anda telah memberi respons.';

  @override
  String acknowledgedAtLabel(String time) {
    return 'Diakui pada $time';
  }

  @override
  String get alertMarkedSafe => 'Mereka telah menandakan diri mereka selamat.';

  @override
  String get openLocationButton => 'Buka lokasi dalam Peta';

  @override
  String get noLocationLabel => 'Lokasi tidak tersedia';

  @override
  String get emergencyAlertsSwitch => 'Amaran kecemasan';

  @override
  String get safeZoneAlertsSwitch => 'Amaran Zon Selamat';

  @override
  String get caregiverLinkedBadge => 'Aplikasi penjaga dipautkan';

  @override
  String get invitationPendingBadge => 'Jemputan belum dijawab';

  @override
  String get linkCaregiverButton => 'Pautkan akaun penjaga';

  @override
  String linkCaregiverIntro(String name) {
    return '$name perlu mempunyai akaun penjaga dalam aplikasi ini. Masukkan alamat e-mel yang mereka daftarkan. Mereka akan diminta untuk menerima.';
  }

  @override
  String get linkCaregiverPrivacy =>
      'Selepas mereka menerima, mereka akan menerima amaran kecemasan dan Zon Selamat anda, termasuk lokasi anda pada masa itu. Anda boleh membuang pautan pada bila-bila masa.';

  @override
  String get caregiverEmailLabel => 'E-mel penjaga';

  @override
  String get sendInvitationButton => 'Hantar jemputan';

  @override
  String get invitationSent => 'Jemputan dihantar. Menunggu mereka menerima.';

  @override
  String get revokeLinkButton => 'Buang pautan penjaga';

  @override
  String revokeLinkConfirm(String name) {
    return '$name tidak lagi akan menerima amaran keselamatan anda. Mereka kekal dalam kenalan anda untuk dihubungi.';
  }

  @override
  String get linkRevoked => 'Pautan penjaga dibuang.';

  @override
  String get linkErrorNotFound => 'Tiada akaun menggunakan alamat e-mel itu.';

  @override
  String get linkErrorOwnAccount =>
      'Anda tidak boleh memautkan akaun anda sendiri.';

  @override
  String get linkErrorAlreadyLinked =>
      'Anda sudah dipautkan, atau permintaan sedang menunggu kelulusan.';

  @override
  String get linkErrorUnavailable =>
      'Tidak dapat melakukannya. Sila semak sambungan internet dan cuba lagi.';

  @override
  String get linkErrorNotElderly => 'Akaun itu bukan akaun warga emas.';

  @override
  String get linkElderlyButton => 'Pautkan warga emas';

  @override
  String get linkElderlyIntro =>
      'Masukkan alamat e-mel yang didaftarkan oleh warga emas itu dalam aplikasi ini, nombor telefon anda dan hubungan anda dengan mereka. Mereka akan diminta untuk meluluskan.';

  @override
  String get elderlyEmailLabel => 'E-mel mereka';

  @override
  String get yourPhoneLabel => 'Nombor telefon anda';

  @override
  String get yourRelationshipLabel => 'Anda ialah';

  @override
  String get sendRequestButton => 'Hantar permintaan';

  @override
  String get requestSent => 'Permintaan dihantar. Menunggu mereka meluluskan.';

  @override
  String get linkElderlyPrivacy =>
      'Selepas mereka meluluskan, anda akan menerima amaran kecemasan dan Zon Selamat mereka, termasuk lokasi mereka pada masa itu, dan anda boleh berbalas mesej. Mereka boleh membuang pautan pada bila-bila masa.';

  @override
  String get pendingRequestsTitle => 'Menunggu kelulusan';

  @override
  String pendingRequestText(String name) {
    return '$name belum meluluskan permintaan anda. Minta mereka membuka Kenalan dalam aplikasi mereka.';
  }

  @override
  String get linkRequestsTitle => 'Permintaan pautan';

  @override
  String linkRequestText(String name, String relationship) {
    return '$name mahu dipautkan sebagai $relationship anda. Mereka akan menerima amaran keselamatan anda dan boleh menghantar mesej kepada anda.';
  }

  @override
  String get approveButton => 'Luluskan';

  @override
  String requestApproved(String name) {
    return '$name kini dipautkan dan ditambah ke kenalan anda.';
  }

  @override
  String get requestDeclined => 'Permintaan ditolak.';

  @override
  String get cloudSyncOn =>
      'Penyegerakan awan dihidupkan. Rekod anda disandarkan ke akaun anda.';

  @override
  String get cloudSyncOff =>
      'Mod peranti. Rekod hanya disimpan pada telefon ini.';

  @override
  String linkedAsRelationship(String relationship) {
    return 'Anda ialah $relationship mereka';
  }

  @override
  String get calibrationTitle => 'Ujian penentukuran';

  @override
  String get calibrationIntro =>
      'Untuk penguji pembangunan sahaja. Pilih set, aktiviti dan kedudukan telefon, tekan Rakam, kemudian lakukan gerakan. Kekalkan model dan kedudukan telefon yang sama. Peserta warga emas tidak boleh melakukan simulasi jatuh.';

  @override
  String get copyCsvButton => 'Salin semua ujian sebagai CSV';

  @override
  String get csvCopied =>
      'Ujian disalin sebagai CSV. Tampalkan ke dalam hamparan.';

  @override
  String get trialSetCalibration => 'Set penentukuran';

  @override
  String get trialSetValidation => 'Set pengesahan';

  @override
  String get trialActivityLabel => 'Aktiviti';

  @override
  String get trialPlacementLabel => 'Kedudukan telefon';

  @override
  String recordTrialButton(int seconds) {
    return 'Rakam ujian ($seconds s)';
  }

  @override
  String trialRecording(int seconds) {
    return 'Merakam… lakukan gerakan sekarang ($seconds)';
  }

  @override
  String get trialDetected => 'Kemungkinan jatuh dikesan';

  @override
  String get trialNotDetected => 'Tiada jatuh dikesan';

  @override
  String trialPeaks(String acceleration, String rotation) {
    return 'Puncak $acceleration m/s², $rotation rad/s';
  }

  @override
  String get trialHistoryTitle => 'Ujian yang dirakam';

  @override
  String summaryDetection(int detected, int total, String rate) {
    return 'Jatuh dikesan: $detected/$total ($rate) — sasaran sekurang-kurangnya 90%';
  }

  @override
  String summaryFalseAlarms(int alarms, int total, String rate) {
    return 'Amaran palsu: $alarms/$total ($rate) — sasaran paling banyak 10%';
  }

  @override
  String summaryTrialCount(int falls, int minFalls, int normal, int minNormal) {
    return 'Ujian: $falls/$minFalls jatuh, $normal/$minNormal aktiviti biasa';
  }

  @override
  String get activityWalking => 'Berjalan';

  @override
  String get activitySittingDown => 'Duduk';

  @override
  String get activityStandingUp => 'Bangun berdiri';

  @override
  String get activityLyingDown => 'Berbaring';

  @override
  String get activityPhoneMoved => 'Menggerakkan telefon';

  @override
  String get activityPhonePutDown => 'Meletakkan telefon';

  @override
  String get activityFallForward => 'Simulasi jatuh (ke hadapan)';

  @override
  String get activityFallBackward => 'Simulasi jatuh (ke belakang)';

  @override
  String get activityFallSideways => 'Simulasi jatuh (ke sisi)';

  @override
  String get placementTrouserPocket => 'Poket seluar';

  @override
  String get placementHand => 'Di tangan';

  @override
  String get placementWaistBag => 'Beg pinggang';

  @override
  String get placementShirtPocket => 'Poket baju';

  @override
  String get backgroundMonitoringTitle => 'Pemantauan keselamatan dihidupkan';

  @override
  String get backgroundMonitoringBoth =>
      'Pengesanan jatuh dan Zon Selamat terus berfungsi semasa anda menggunakan aplikasi lain.';

  @override
  String get backgroundMonitoringFall =>
      'Pengesanan jatuh terus berfungsi semasa anda menggunakan aplikasi lain.';

  @override
  String get backgroundMonitoringSafeZone =>
      'Zon Selamat terus disemak semasa anda menggunakan aplikasi lain.';

  @override
  String get safeZoneNoCaregiverAlerts =>
      'Belum ada penjaga yang menerima amaran Zon Selamat. Pautkan akaun penjaga dari Kenalan anda.';

  @override
  String safeZoneCaregiverAlerts(String names) {
    return 'Jika anda keluar, $names akan menerima amaran dalam aplikasi mereka.';
  }

  @override
  String get profileDetailsTitle => 'Profil saya';

  @override
  String get preferredNameLabel => 'Apakah nama panggilan anda untuk chatbot?';

  @override
  String get preferredNameHint =>
      'Contohnya \"Pak Cik Kow\". Biarkan kosong untuk menggunakan nama anda.';

  @override
  String get profileSaved => 'Profil anda telah berjaya dikemas kini.';

  @override
  String get profileInvalid =>
      'Sila semak maklumat profil dan betulkan butiran yang tidak sah atau tiada.';

  @override
  String get profileSaveFailed =>
      'Tidak dapat menyimpan perubahan profil. Sila cuba lagi.';

  @override
  String get displaySettingsTitle => 'Paparan';

  @override
  String get textSizeLabel => 'Saiz teks';

  @override
  String get textSizeStandard => 'Biasa';

  @override
  String get textSizeLarge => 'Besar';

  @override
  String get textSizeExtraLarge => 'Sangat besar';

  @override
  String get highContrastSwitch => 'Kontras tinggi';

  @override
  String get highContrastHint => 'Warna lebih kuat dan teks lebih gelap';

  @override
  String get chatbotSettingsTitle => 'Pembantu AI';

  @override
  String get chatbotAloudSwitch => 'Bacakan balasan sembang';

  @override
  String get scamSettingsTitle => 'Amaran penipuan';

  @override
  String get scamAloudSwitch => 'Sebut amaran penipuan';

  @override
  String get scamCaregiverSwitch =>
      'Cadangkan menelefon kenalan dipercayai apabila penipuan berkemungkinan';

  @override
  String get commonCommandsTitle => 'Arahan kegemaran saya';

  @override
  String get commonCommandsHint =>
      'Arahan ini dipaparkan sebagai butang pantas dalam Pembantu AI.';

  @override
  String get commonCommandNotAdded =>
      'Arahan ini sudah ada dalam senarai, atau senarai sudah penuh (6).';

  @override
  String get addCommonCommandButton => 'Tambah arahan';

  @override
  String get permissionsTitle => 'Kebenaran telefon';

  @override
  String get permissionNotifications => 'Pemberitahuan';

  @override
  String get permissionLocation => 'Lokasi';

  @override
  String get permissionMicrophone => 'Mikrofon';

  @override
  String get permissionAllowed => 'Dibenarkan';

  @override
  String get permissionNotAllowed => 'Tidak dibenarkan';

  @override
  String get allowButton => 'Benarkan';

  @override
  String get showPassword => 'Tunjukkan kata laluan';

  @override
  String get hidePassword => 'Sembunyikan kata laluan';

  @override
  String get forgotPasswordButton => 'Lupa kata laluan?';

  @override
  String get forgotPasswordTitle => 'Lupa kata laluan';

  @override
  String get forgotPasswordIntro =>
      'Masukkan alamat e-mel akaun anda. Kami akan menghantar pautan untuk memilih kata laluan baharu.';

  @override
  String get sendResetLinkButton => 'Hantar pautan';

  @override
  String get resetLinkSentTitle => 'Semak e-mel anda';

  @override
  String resetLinkSentBody(String email) {
    return 'Jika ada akaun yang menggunakan $email, pautan untuk memilih kata laluan baharu telah dihantar. Buka pautan itu, tetapkan kata laluan baharu, kemudian log masuk di sini. Semak folder spam jika anda tidak menjumpainya.';
  }

  @override
  String get backToSignInButton => 'Kembali ke log masuk';

  @override
  String get resendLinkButton => 'Hantar pautan sekali lagi';

  @override
  String get errorPasswordResetUnavailable =>
      'Ini memerlukan log masuk awan, yang belum disediakan dalam versi aplikasi ini.';

  @override
  String get changePasswordTitle => 'Tukar kata laluan';

  @override
  String get currentPasswordLabel => 'Kata laluan semasa';

  @override
  String get newPasswordLabel => 'Kata laluan baharu';

  @override
  String get confirmPasswordLabel => 'Taip kata laluan baharu sekali lagi';

  @override
  String get passwordsDoNotMatch => 'Kedua-dua kata laluan baharu tidak sama.';

  @override
  String get passwordChanged => 'Kata laluan anda telah ditukar.';

  @override
  String get openingChatbot => 'Membuka sembang kesejahteraan.';

  @override
  String get openingScamCheck => 'Membuka semakan penipuan.';

  @override
  String get openingProfile => 'Membuka profil dan tetapan anda.';

  @override
  String get recognisedIntentLabel => 'Niat yang dikenal pasti (subsistem AI)';

  @override
  String get tapToSpeak => 'Tekan untuk bercakap';

  @override
  String get listeningTapToStop => 'Sedang mendengar… tekan untuk berhenti';

  @override
  String get listeningHint => 'Sila bercakap sekarang…';

  @override
  String get orTypeCommand => 'Atau taip apa yang anda mahu lakukan:';

  @override
  String get speechRecognised => 'Pertuturan berjaya dikenal pasti.';

  @override
  String get micPermissionRequired =>
      'Kebenaran mikrofon diperlukan untuk input suara.';

  @override
  String get micPermissionDenied =>
      'Kebenaran mikrofon ditolak. Sila benarkan akses mikrofon untuk meneruskan.';

  @override
  String get speechUnclear =>
      'Pertuturan tidak dapat dikenal pasti dengan jelas. Sila cuba lagi.';

  @override
  String get micCaptureFailed =>
      'Tidak dapat merakam input suara. Sila semak mikrofon anda dan cuba lagi.';

  @override
  String get speechUnavailable =>
      'Pengecaman pertuturan tidak tersedia buat masa ini. Sila cuba lagi kemudian.';

  @override
  String get noSpeechDetected => 'Tiada pertuturan dikesan. Sila cuba lagi.';

  @override
  String get chatbotTitle => 'Pembantu AI';

  @override
  String get chatbotFab => 'Sembang dengan saya';

  @override
  String get chatbotDisclaimer =>
      'Ceritakan perasaan anda, atau minta saya buat sesuatu, seperti menelefon keluarga atau menetapkan peringatan. Saya sentiasa bertanya dahulu. Saya bukan doktor. Dalam kecemasan, tekan SOS atau telefon 999.';

  @override
  String get chatbotGreeting =>
      'Hai! Saya di sini untuk berbual atau membantu. Bagaimana perasaan anda hari ini?';

  @override
  String chatbotGreetingNamed(String name) {
    return 'Hai $name! Saya di sini untuk berbual atau membantu. Bagaimana perasaan anda hari ini?';
  }

  @override
  String get chatbotHint => 'Taip mesej…';

  @override
  String get chatbotQuickLonely => 'Saya rasa sunyi';

  @override
  String get chatbotQuickWorried => 'Saya risau';

  @override
  String get chatbotQuickHappy => 'Saya gembira hari ini';

  @override
  String get chatbotQuickDay => 'Saya lupa hari apa';

  @override
  String get chatbotNoContact =>
      'Tambah kenalan dipercayai untuk menelefon mereka dari sini.';

  @override
  String get chatbotSupportLinesTitle => 'Talian sokongan';

  @override
  String get chatbotSupportBefrienders =>
      'Befrienders KL (24 jam): 03-7627 2929';

  @override
  String get chatbotSupportTalianKasih => 'Talian Kasih: 15999';

  @override
  String get chatbotSupportEmergency => 'Kecemasan: 999';

  @override
  String get chatbotGoToSos => 'Pergi ke butang SOS';

  @override
  String get chatbotClearTitle => 'Padam perbualan';

  @override
  String get chatbotClearBody => 'Padam semua mesej dalam sembang ini?';

  @override
  String get tileScamCheck => 'Semak penipuan';

  @override
  String get scamCheckTitle => 'Semak penipuan';

  @override
  String get scamCheckIntro =>
      'Semak sembang untuk penipuan, atau biar aplikasi memantau sembang anda. Aplikasi hanya memberi nasihat: ia tidak membalas, menyekat atau membayar bagi pihak anda.';

  @override
  String get scamAnalysisCompleted =>
      'Analisis penipuan selesai. Sila semak tahap risiko yang dikesan.';

  @override
  String get scamRiskHigh => 'Risiko tinggi';

  @override
  String get scamRiskMedium => 'Risiko sederhana';

  @override
  String get scamRiskLow => 'Risiko rendah';

  @override
  String get scamHighWarning =>
      'Risiko penipuan tinggi dikesan. Jangan berikan wang, OTP, kata laluan atau maklumat peribadi.';

  @override
  String get scamMediumWarning =>
      'Mungkin penipuan. Jangan balas, klik pautan atau bayar sehingga anda menyemak dengan orang yang anda percayai.';

  @override
  String get scamLowWarning =>
      'Risiko penipuan rendah dikesan. Sila berhati-hati semasa berhubung dengan kenalan yang tidak dikenali.';

  @override
  String get scamReasonsTitle => 'Sebab:';

  @override
  String get scamReasonSensitive =>
      'Ia meminta OTP, PIN, kata laluan atau maklumat peribadi.';

  @override
  String get scamReasonMoney =>
      'Ia meminta anda membayar atau memindahkan wang.';

  @override
  String get scamReasonUrgent =>
      'Ia mendesak atau mengugut anda (segera, akaun disekat, polis).';

  @override
  String get scamReasonPrize => 'Ia menjanjikan hadiah atau ganjaran.';

  @override
  String get scamReasonLoan =>
      'Ia menawarkan pinjaman, pelaburan atau wang mudah.';

  @override
  String get scamReasonImpersonation =>
      'Ia mengaku daripada bank, agensi atau kurier.';

  @override
  String get scamReasonVerify =>
      'Ia meminta anda klik, log masuk atau mengesahkan akaun.';

  @override
  String get scamReasonLink => 'Ia mengandungi pautan.';

  @override
  String get scamReasonOddLink =>
      'Pautan itu dipendekkan atau kelihatan luar biasa.';

  @override
  String get scamReasonUnknownNumber =>
      'Ia mengandungi nombor telefon yang bukan kenalan anda.';

  @override
  String get scamReasonUnknownSender =>
      'Pengirim atau pemanggil bukan kenalan dipercayai anda.';

  @override
  String get scamReasonForeign => 'Nombor itu dari luar negara.';

  @override
  String get scamReasonHidden => 'Nombor itu tersembunyi atau tidak diketahui.';

  @override
  String scamMatchedWords(String words) {
    return 'Ditemui: $words';
  }

  @override
  String scamTrustedSender(String name) {
    return '$name ialah kenalan dipercayai anda.';
  }

  @override
  String scamAskContact(String name) {
    return 'Minta bantuan $name';
  }

  @override
  String get scamUnavailable =>
      'Pengesanan penipuan tidak tersedia buat masa ini. Sila cuba lagi.';

  @override
  String get scamInsufficient =>
      'Maklumat tidak mencukupi untuk menganalisis komunikasi ini. Sila berikan kandungan tambahan.';

  @override
  String get scamHistoryTitle => 'Semakan terkini';

  @override
  String get scamReasonPersonal =>
      'Ia meminta maklumat peribadi seperti nama, alamat atau tarikh lahir.';

  @override
  String get tileMessages => 'Mesej';

  @override
  String get messagesTitle => 'Mesej';

  @override
  String unreadMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mesej baharu',
      one: '1 mesej baharu',
    );
    return '$_temp0';
  }

  @override
  String get messagesNeedCloud =>
      'Mesej memerlukan akaun dalam talian. Ia tidak tersedia dalam mod peranti sahaja.';

  @override
  String get messagesNoneElderly =>
      'Belum ada sesiapa untuk dihantar mesej. Apabila ahli keluarga atau penjaga menghantar permintaan pautan dari aplikasi mereka, luluskannya di sini, kemudian anda boleh menghantar mesej kepada mereka.';

  @override
  String get messagesNoneCaregiver =>
      'Selepas pengguna warga emas meluluskan permintaan pautan anda, anda boleh menghantar mesej kepada mereka di sini.';

  @override
  String get messagesUnavailable =>
      'Mesej tidak tersedia buat masa ini. Sila semak sambungan internet anda.';

  @override
  String conversationEmpty(String name) {
    return 'Belum ada mesej. Sapa $name!';
  }

  @override
  String get messageHint => 'Taip atau tekan mikrofon';

  @override
  String get messageSendFailed => 'Mesej tidak dapat dihantar. Sila cuba lagi.';

  @override
  String get messagesLinkEnded =>
      'Pautan ini telah tamat, jadi anda tidak lagi boleh menghantar mesej.';

  @override
  String get messageViaVoice => 'Dihantar melalui suara';

  @override
  String get messageSent => 'Dihantar';

  @override
  String get messageRead => 'Dibaca';

  @override
  String get checkForScamButton => 'Semak penipuan';

  @override
  String newMessageTitle(String name) {
    return 'Mesej daripada $name';
  }

  @override
  String newMessageSpoken(String name, String text) {
    return 'Mesej daripada $name: $text';
  }

  @override
  String get scamReasonBlocked =>
      'Anda telah menyekat pengirim ini sebelum ini.';

  @override
  String scamRiskScore(int score) {
    return 'Skor risiko: $score / 100';
  }

  @override
  String get scamActionsTitle => 'Apa yang anda mahu lakukan?';

  @override
  String get scamExplainButton => 'Terangkan kepada saya';

  @override
  String get scamNotifyCaregiverButton => 'Beritahu keluarga atau penjaga saya';

  @override
  String get scamCaregiverNotified =>
      'Keluarga atau penjaga anda telah diberitahu';

  @override
  String get scamBlockButton => 'Sekat pengirim ini';

  @override
  String get scamSenderBlocked =>
      'Pengirim disekat: semakan akan datang akan memberi amaran';

  @override
  String get scamReportButton =>
      'Lapor kepada Pusat Respons Scam Kebangsaan (997)';

  @override
  String get scamReportInfo =>
      'Jika anda telah kehilangan wang atau berkongsi butiran bank, telefon 997 dan bank anda dengan segera. Anda juga boleh menyemak nombor atau akaun di semakmule.rmp.gov.my.';

  @override
  String get scamBlockedTitle => 'Pengirim disekat';

  @override
  String get scamUnblockButton => 'Nyahsekat';

  @override
  String get scamUnknownSender => 'pengirim yang tidak diketahui';

  @override
  String scamCaregiverMessage(String level, String sender, String excerpt) {
    return 'Semakan penipuan: mesej $level daripada $sender. \"$excerpt\" Boleh tolong saya semak?';
  }

  @override
  String get scamTipSensitive =>
      'Bank, polis dan pejabat kerajaan tidak pernah meminta OTP, PIN, kata laluan atau butiran IC anda melalui mesej atau telefon.';

  @override
  String get scamTipMoney =>
      'Jangan bayar atau pindahkan wang kepada orang yang anda tidak kenal atau tidak dapat disahkan.';

  @override
  String get scamTipUrgent =>
      'Penipu mendesak atau menakutkan anda supaya anda tidak berfikir. Ambil masa anda.';

  @override
  String get scamTipPrize =>
      'Anda tidak boleh memenangi hadiah yang anda tidak sertai, dan hadiah sebenar tidak meminta bayaran.';

  @override
  String get scamTipLoan =>
      'Pinjaman mudah, pulangan tinggi dan kerja dari rumah bergaji tinggi yang meminta wang dahulu ialah penipuan biasa.';

  @override
  String get scamTipImpersonation =>
      'Telefon bank, kurier atau agensi melalui nombor di laman web rasmi atau kad anda, bukan nombor dalam mesej.';

  @override
  String get scamTipLink =>
      'Jangan tekan pautan dalam mesej yang tidak dijangka. Buka sendiri aplikasi atau laman web rasmi.';

  @override
  String get scamTipUnknown =>
      'Pengirim ini bukan kenalan dipercayai anda. Semak dengan keluarga sebelum membalas.';

  @override
  String get scamTipBlocked =>
      'Anda telah menyekat pengirim ini kerana amaran penipuan sebelum ini.';

  @override
  String get scamTipNone =>
      'Tiada tanda penipuan biasa ditemui, tetapi berhati-hati dengan orang yang anda tidak kenal.';

  @override
  String get messageScamHigh =>
      'Amaran: mesej ini kelihatan seperti penipuan. Jangan berikan wang atau kod.';

  @override
  String get messageScamMedium =>
      'Mesej ini mungkin penipuan. Semak sebelum bertindak.';

  @override
  String get homeActionsTitle => 'Apa yang anda mahu lakukan?';

  @override
  String get chatbotCardSubtitle =>
      'Bercerita tentang perasaan anda, bila-bila masa';

  @override
  String get loginSubtitle => 'Kekal berhubung dan selamat, setiap hari.';

  @override
  String get openAlertsLabel => 'Amaran terbuka';

  @override
  String get contactFormIntro =>
      'Tambah orang yang anda percayai. Anda boleh menelefon mereka dengan satu tekan, dan kenalan utama ditelefon dahulu semasa kecemasan.';

  @override
  String get contactDetailsSection => 'Butiran';

  @override
  String get contactEmergencySection => 'Semasa kecemasan';

  @override
  String get reminderWhatSection => 'Apa yang perlu diingat';

  @override
  String get reminderWhenSection => 'Bila';

  @override
  String get reminderAlertSection => 'Amaran';

  @override
  String get safeZoneFormIntro =>
      'Berdiri di tengah kawasan, contohnya di dalam rumah anda, kemudian tekan \"Guna lokasi semasa saya\".';

  @override
  String get emergencyStatusTitle => 'Apa yang telah berlaku';

  @override
  String get changePasswordIntro =>
      'Masukkan kata laluan semasa anda, kemudian pilih kata laluan baharu dengan sekurang-kurangnya 6 aksara.';

  @override
  String get chatbotMessageRequired =>
      'Sila masukkan mesej sebelum menghantar.';

  @override
  String fallWillNotify(String relationship) {
    return '$relationship · Kenalan utama akan dimaklumkan';
  }

  @override
  String get navChats => 'Sembang';

  @override
  String get navProfile => 'Profil';

  @override
  String get greetingMorning => 'Selamat pagi,';

  @override
  String get greetingAfternoon => 'Selamat petang,';

  @override
  String get greetingEvening => 'Selamat malam,';

  @override
  String get homeSafeZoneNotSet => 'Tetapkan Zon Selamat anda';

  @override
  String get wellbeingChatLabel => 'Pembantu AI';

  @override
  String get appTagline => 'Sokongan komunikasi dan keselamatan';

  @override
  String get distanceLabel => 'Jarak';

  @override
  String get lastCheckedLabel => 'Terakhir disemak';

  @override
  String get detailPlaceLabel => 'Tempat';

  @override
  String get detailSizeLabel => 'Saiz kawasan';

  @override
  String get chatbotSubtitle =>
      'Berbual, atau minta saya telefon, ingatkan atau semak';

  @override
  String get youSaidLabel => 'Anda berkata';

  @override
  String get profileSettingsTitle => 'Profil & tetapan';

  @override
  String get alertDetailTitle => 'Amaran keselamatan';

  @override
  String get alertNeedsAttention => 'Perlukan perhatian anda sekarang';

  @override
  String get alertDetectedAtLabel => 'Dikesan pada';

  @override
  String get alertLocationLabel => 'Lokasi';

  @override
  String get alertLocationShared => 'Dikongsi bersama amaran';

  @override
  String get noOpenAlerts => 'Tiada amaran terbuka';

  @override
  String get alertSending => 'Menghantar amaran kepada penjaga anda…';

  @override
  String safeZoneCaregiversAlerted(String names) {
    return '$names telah dihantar amaran dalam aplikasi mereka.';
  }

  @override
  String get islandOpen => 'Buka';

  @override
  String get profilePhotoTitle => 'Foto profil';

  @override
  String get profilePhotoGallery => 'Pilih daripada foto';

  @override
  String get profilePhotoCamera => 'Ambil foto';

  @override
  String get profilePhotoRemove => 'Buang foto';

  @override
  String get profilePhotoChange => 'Tukar foto profil';

  @override
  String get profilePhotoFailed => 'Foto tidak dapat disimpan. Sila cuba lagi.';

  @override
  String get voiceUnavailableTitle => 'Suara tidak tersedia';

  @override
  String get voiceUnavailableBody =>
      'Semua maklumat masih dipaparkan pada skrin.';

  @override
  String get attachTooltip => 'Lampirkan foto atau fail';

  @override
  String get cameraTooltip => 'Ambil foto';

  @override
  String get attachSheetTitle => 'Hantar foto atau fail';

  @override
  String get attachPhoto => 'Galeri';

  @override
  String get attachCamera => 'Kamera';

  @override
  String get attachFile => 'Dokumen';

  @override
  String get attachmentTooLarge =>
      'Ini terlalu besar untuk dihantar. Foto dan fail boleh sehingga 500 KB.';

  @override
  String get fileOpenFailed => 'Fail ini tidak dapat dibuka pada telefon ini.';

  @override
  String get photoPreview => '📷 Foto';

  @override
  String filePreview(String name) {
    return '📎 $name';
  }

  @override
  String get photoSpoken => 'Sekeping foto';

  @override
  String fileSpoken(String name) {
    return 'Sebuah fail: $name';
  }

  @override
  String get openPhotoHint => 'Ketik untuk melihat foto';

  @override
  String get closePhoto => 'Tutup foto';

  @override
  String get chatHint => 'Mesej';

  @override
  String get pickFromPhoneContacts => 'Pilih daripada kenalan telefon';

  @override
  String get pickFromPhoneContactsHint =>
      'Pilih seorang daripada telefon anda. Hanya nama dan nombor orang itu digunakan.';

  @override
  String get pickedFromPhoneContacts =>
      'Nama dan nombor telah diisi. Sila pilih hubungan.';

  @override
  String get pickFromPhoneContactsFailed =>
      'Kenalan telefon tidak dapat dibuka. Sila taip butiran.';

  @override
  String get tapToSpeakSubtitle => 'Minta saya buat tugas';

  @override
  String get wellbeingChatSubtitle => 'Berbual, atau minta saya buat sesuatu';

  @override
  String get chatbotSpeakTooltip => 'Sebut mesej anda';

  @override
  String alertMapTitle(String name) {
    return 'Lokasi $name';
  }

  @override
  String alertMapOutsideBy(String distance) {
    return 'Kira-kira $distance di luar Zon Selamat';
  }

  @override
  String get alertMapLegendZone => 'Zon Selamat';

  @override
  String get alertMapLegendCentre => 'Pusat (rumah)';

  @override
  String get callFailed => 'Pendail telefon tidak dapat dibuka.';

  @override
  String get voiceMessageButton => 'Rakam mesej suara';

  @override
  String get dictateButton => 'Cakap untuk menaip';

  @override
  String get recordingVoiceHint =>
      'Sedang merakam. Tekan hantar apabila selesai.';

  @override
  String get holdToTalk => 'Tekan dan cakap';

  @override
  String get holdToTalkHint =>
      'Tekan lama dan bercakap. Lepaskan untuk hantar. Leret ke kiri untuk batal, atau ke kanan untuk tukar kepada teks.';

  @override
  String get releaseToSend => 'Lepaskan untuk hantar';

  @override
  String get releaseToCancel => 'Lepaskan untuk batal';

  @override
  String get releaseToConvert => 'Lepaskan untuk tukar kepada teks';

  @override
  String get convertToText => 'Tukar kepada teks';

  @override
  String get convertingVoice => 'Menukar suara anda kepada teks…';

  @override
  String get convertFailed => 'Tidak dapat menukar kepada teks.';

  @override
  String get convertNothingHeard => 'Tiada perkataan didengar. Sila cuba lagi.';

  @override
  String get sendAsVoice => 'Hantar sebagai suara';

  @override
  String get holdLonger => 'Tekan dan tahan butang semasa bercakap.';

  @override
  String get switchToVoice => 'Tukar kepada tekan dan cakap';

  @override
  String get switchToKeyboard => 'Tukar kepada papan kekunci';

  @override
  String get deleteRecordingButton => 'Padam rakaman';

  @override
  String get sendVoiceMessageButton => 'Hantar mesej suara';

  @override
  String get micPermissionNeeded =>
      'Benarkan akses mikrofon untuk merakam mesej suara.';

  @override
  String get recordingFailed => 'Tidak dapat merakam. Sila cuba lagi.';

  @override
  String voicePreview(String duration) {
    return '🎤 Mesej suara ($duration)';
  }

  @override
  String voiceSpoken(String seconds) {
    return 'Mesej suara selama $seconds saat';
  }

  @override
  String get playVoiceMessage => 'Main mesej suara';

  @override
  String get pauseVoiceMessage => 'Jeda mesej suara';

  @override
  String get voicePlayFailed => 'Mesej suara ini tidak dapat dimainkan.';

  @override
  String get messagePending => 'Menunggu untuk dihantar';

  @override
  String shareWellbeingSwitch(String name) {
    return 'Kongsi ringkasan kesejahteraan saya dengan $name';
  }

  @override
  String get shareWellbeingDetail =>
      'Mood anda daripada Sembang Kesejahteraan (bukan apa yang anda taip), peringatan yang dibuat atau terlepas, dan bila anda terakhir menggunakan aplikasi.';

  @override
  String get wellbeingButton => 'Ringkasan kesejahteraan';

  @override
  String wellbeingTitle(String name) {
    return 'Kesejahteraan $name';
  }

  @override
  String wellbeingNotShared(String name) {
    return '$name belum berkongsi ringkasan kesejahteraan dengan anda.';
  }

  @override
  String wellbeingWaiting(String name) {
    return 'Menunggu telefon $name berkongsi ringkasan pertama.';
  }

  @override
  String get wellbeingActivityTitle => 'Aktiviti';

  @override
  String lastActiveAgo(String time) {
    return 'Kali terakhir guna aplikasi $time yang lalu';
  }

  @override
  String get lastActiveJustNow => 'Sedang menggunakan aplikasi';

  @override
  String get lastActiveUnknown => 'Belum ada penggunaan aplikasi direkodkan';

  @override
  String inactiveWarning(String time, String name) {
    return 'Tiada penggunaan aplikasi selama $time. Pertimbangkan untuk menelefon $name.';
  }

  @override
  String durationMinutes(int count) {
    return '$count minit';
  }

  @override
  String durationHours(int count) {
    return '$count jam';
  }

  @override
  String durationDays(int count) {
    return '$count hari';
  }

  @override
  String get wellbeingMoodTitle => 'Mood minggu ini';

  @override
  String get moodNone => 'Tiada sembang kesejahteraan minggu ini.';

  @override
  String moodPrivacyNote(String name) {
    return 'Hanya mood dikongsi, bukan apa yang $name taip.';
  }

  @override
  String distressWarning(String when) {
    return 'Tekanan dikesan $when';
  }

  @override
  String get moodLonely => 'Sunyi';

  @override
  String get moodSad => 'Sedih';

  @override
  String get moodWorried => 'Risau';

  @override
  String get moodScared => 'Takut';

  @override
  String get moodConfused => 'Keliru';

  @override
  String get moodTired => 'Letih';

  @override
  String get moodHappy => 'Gembira';

  @override
  String get moodDistressed => 'Tertekan';

  @override
  String get moodPhysicalEmergency => 'Rasa tidak sihat';

  @override
  String get wellbeingRemindersTitle => 'Ubat & peringatan minggu ini';

  @override
  String get remindersDone => 'Dibuat';

  @override
  String get remindersMissed => 'Terlepas';

  @override
  String get remindersSnoozed => 'Ditunda';

  @override
  String get remindersNone => 'Tiada peringatan minggu ini.';

  @override
  String missedAt(String title, String when) {
    return 'Terlepas: $title, $when';
  }

  @override
  String get wellbeingSafetyTitle => 'Keselamatan minggu ini';

  @override
  String get safetySos => 'SOS';

  @override
  String get safetyFalls => 'Kemungkinan jatuh';

  @override
  String get safetyZoneExits => 'Keluar Zon Selamat';

  @override
  String wellbeingUpdated(String when) {
    return 'Dikemas kini $when';
  }

  @override
  String linkRequestCallHint(String name, String phone) {
    return '$name boleh menelefon anda di $phone.';
  }

  @override
  String confirmCall(String name) {
    return 'Telefon $name?';
  }

  @override
  String get confirmCallSomeone => 'Telefon salah seorang kenalan anda?';

  @override
  String get confirmCreateReminder => 'Cipta peringatan?';

  @override
  String confirmCreateReminderTitled(String title) {
    return 'Cipta peringatan: $title?';
  }

  @override
  String get confirmReadReminder => 'Baca peringatan seterusnya?';

  @override
  String get confirmOpenReminders => 'Buka peringatan anda?';

  @override
  String get confirmOpenContacts => 'Buka kenalan anda?';

  @override
  String get confirmReadContactName => 'Baca nama kenalan dengan kuat?';

  @override
  String get confirmEmergency =>
      'Mulakan SOS kecemasan? Kenalan kecemasan anda akan dimaklumkan.';

  @override
  String get confirmCheckSafeZone =>
      'Semak sama ada anda berada dalam Zon Selamat?';

  @override
  String get confirmOpenSafeZone => 'Buka Zon Selamat anda?';

  @override
  String get confirmSpeechRate => 'Tukar kelajuan saya bercakap?';

  @override
  String get confirmReadMessage => 'Baca mesej dengan kuat?';

  @override
  String get confirmReadNotification => 'Baca pemberitahuan dengan kuat?';

  @override
  String get confirmStopSpeaking => 'Berhenti bercakap?';

  @override
  String get confirmReplay => 'Ulang sekali lagi?';

  @override
  String get confirmScamCheck => 'Buka semakan penipuan?';

  @override
  String get confirmProfile => 'Buka tetapan profil anda?';

  @override
  String get confirmDoIt => 'Lakukan sekarang?';

  @override
  String get confirmYesButton => 'Ya';

  @override
  String get commandCancelledInChat => 'Baik, saya tidak melakukannya.';

  @override
  String get wakeWordSwitch => 'Dengar \"Hi Po\"';

  @override
  String get wakeWordDetail =>
      'Semasa aplikasi ini dibuka, sebut \"Hi Po\" dan kemudian apa yang anda perlukan. Telefon hanya mendengar perkataan ini; tiada apa yang dirakam.';

  @override
  String get wakeWordNotSetUp => '\"Hi Po\" belum disediakan pada telefon ini.';

  @override
  String get wakeWordNeedsMicrophone =>
      'Benarkan mikrofon untuk menggunakan \"Hi Po\".';

  @override
  String get chatToday => 'Hari ini';

  @override
  String get chatYesterday => 'Semalam';

  @override
  String get videoCallButton => 'Panggilan video';

  @override
  String get callToVideo => 'Video';

  @override
  String get callToVoice => 'Suara sahaja';

  @override
  String callOtherTurnedOnVideo(String name) {
    return '$name menghidupkan video';
  }

  @override
  String callOtherSwitchedToVoice(String name) {
    return '$name bertukar kepada panggilan suara';
  }

  @override
  String get voiceCallButton => 'Panggilan suara';

  @override
  String get callCalling => 'Memanggil…';

  @override
  String get callRinging => 'Berdering…';

  @override
  String get callIncomingVoice => 'Panggilan suara masuk';

  @override
  String get callIncomingVideo => 'Panggilan video masuk';

  @override
  String get callConnecting => 'Menyambung…';

  @override
  String get callEnded => 'Panggilan tamat';

  @override
  String get callDeclined => 'Panggilan ditolak';

  @override
  String get callNoAnswer => 'Tiada jawapan';

  @override
  String get callMissed => 'Panggilan tidak dijawab';

  @override
  String get callConnectFailed =>
      'Panggilan tidak dapat disambungkan. Semak internet dan cuba lagi.';

  @override
  String get callBusy => 'Anda sudah dalam panggilan.';

  @override
  String get callPermissionNeeded =>
      'Benarkan mikrofon (dan kamera untuk panggilan video) untuk membuat panggilan.';

  @override
  String get callAccept => 'Jawab';

  @override
  String get callDecline => 'Tolak';

  @override
  String get callEnd => 'Tamat';

  @override
  String get callMute => 'Senyap';

  @override
  String get callUnmute => 'Nyahsenyap';

  @override
  String get callSpeaker => 'Pembesar suara';

  @override
  String get callCameraOff => 'Tutup kamera';

  @override
  String get callCameraOn => 'Buka kamera';

  @override
  String get callSwitchCamera => 'Tukar kamera';

  @override
  String get callLogVoiceOut => 'Panggilan suara keluar';

  @override
  String get callLogVideoOut => 'Panggilan video keluar';

  @override
  String get callLogVoiceIn => 'Panggilan suara masuk';

  @override
  String get callLogVideoIn => 'Panggilan video masuk';

  @override
  String get callLogVoiceMissed => 'Panggilan suara tidak dijawab';

  @override
  String get callLogVideoMissed => 'Panggilan video tidak dijawab';

  @override
  String get callLogNoAnswer => 'Tiada jawapan';

  @override
  String get callBackHint => 'Panggil semula';

  @override
  String get permissionCamera => 'Kamera';

  @override
  String get confirmWakeWordOn => 'Hidupkan \"Hi Po\"?';

  @override
  String get confirmWakeWordOff => 'Matikan \"Hi Po\"?';

  @override
  String get wakeWordTurnedOn =>
      '\"Hi Po\" dihidupkan. Semasa aplikasi ini dibuka, sebut \"Hi Po\" dan kemudian apa yang anda perlukan.';

  @override
  String get wakeWordTurnedOff =>
      '\"Hi Po\" dimatikan. Anda boleh menghidupkannya semula di sini atau di Profil.';

  @override
  String get chatbotQuickWakeWordOn => 'Hidupkan \"Hi Po\"';

  @override
  String get chatbotQuickWakeWordOff => 'Matikan \"Hi Po\"';

  @override
  String alertMapNowTitle(String name) {
    return 'Lokasi $name sekarang';
  }

  @override
  String liveLocationUpdated(String time) {
    return 'Lokasi langsung, dikemas kini $time yang lalu';
  }

  @override
  String get liveLocationBackInside => 'Sudah kembali dalam Zon Selamat';

  @override
  String get alertMapLegendNow => 'Sekarang';

  @override
  String get alertMapLegendLeftHere => 'Keluar zon di sini';

  @override
  String get phoneCountryTitle => 'Pilih negara';

  @override
  String phoneCountryButton(String name, String code) {
    return 'Negara: $name, tambah $code. Ketik untuk tukar.';
  }

  @override
  String get verifyEmailTitle => 'Sahkan e-mel anda';

  @override
  String verifyEmailBody(String email) {
    return 'Kami telah menghantar pautan ke $email. Buka e-mel anda (contohnya Gmail), ketik pautan itu, kemudian kembali ke sini.';
  }

  @override
  String get verifyEmailSpamHint =>
      'Tiada e-mel? Semak folder Spam atau Promosi.';

  @override
  String get verifyEmailDone => 'Saya sudah sahkan';

  @override
  String get verifyEmailResend => 'Hantar semula e-mel';

  @override
  String verifyEmailResendIn(int seconds) {
    return 'Hantar semula e-mel ($seconds s)';
  }

  @override
  String get verifyEmailOtherAccount => 'Guna akaun lain';

  @override
  String get verifyEmailNotYet =>
      'Belum disahkan. Sila ketik pautan dalam e-mel dahulu.';

  @override
  String get verifyEmailSent => 'E-mel telah dihantar semula.';

  @override
  String get verifyEmailSendFailed =>
      'E-mel tidak dapat dihantar. Sila cuba lagi kemudian.';

  @override
  String get scamChatSectionTitle => 'Semak sembang';

  @override
  String get scamChatSectionHint =>
      'Pilih orang yang anda bersembang. Aplikasi membaca mesej terbaru mereka bersama-sama dan memberitahu peluang ia penipuan.';

  @override
  String get scamNoChats =>
      'Anda belum ada sembang. Pautkan ahli keluarga atau penjaga dahulu.';

  @override
  String get scamNoMessagesYet => 'Belum ada mesej diterima';

  @override
  String get scamWatchTitle => 'Pemantauan penipuan automatik';

  @override
  String get scamWatchHint =>
      'Menyemak setiap mesej sembang baharu untuk anda dan memberi amaran serta-merta.';

  @override
  String scamWatchOnUntil(String time) {
    return 'Hidup hingga $time';
  }

  @override
  String get scamWatchOnAlways => 'Hidup, sentiasa';

  @override
  String get scamWatchOff => 'Mati. Pilih berapa lama untuk memantau:';

  @override
  String get scamWatchHour => '1 jam';

  @override
  String get scamWatchDay => '1 hari';

  @override
  String get scamWatchWeek => '7 hari';

  @override
  String get scamWatchAlways => 'Sentiasa';

  @override
  String get scamWatchStop => 'Matikan';

  @override
  String get scamShieldOn => 'Anda dilindungi';

  @override
  String get scamShieldPartly => 'Dilindungi sebahagian';

  @override
  String get scamShieldOff => 'Perlindungan dimatikan';

  @override
  String get scamShieldWatch => 'Pemantauan mesej';

  @override
  String get scamShieldCalls => 'Amaran panggilan';

  @override
  String get scamStatusOn => 'Hidup';

  @override
  String get scamStatusOff => 'Mati';

  @override
  String get scamCheckChatButton => 'Semak';

  @override
  String get scamCheckThisChat => 'Semak sembang ini untuk penipuan';

  @override
  String get scamVoiceConverting =>
      'Menukar mesej suara kepada teks untuk disemak…';

  @override
  String get scamVoiceFailed =>
      'Mesej suara tidak dapat ditukar kepada teks. Sila cuba lagi.';

  @override
  String get scamSearchChats => 'Cari nama';

  @override
  String scamShowAllChats(int count) {
    return 'Tunjuk semua $count sembang';
  }

  @override
  String get scamShowFewerChats => 'Tunjuk kurang';

  @override
  String get scamNoChatMatch => 'Tiada sesiapa dengan nama itu.';

  @override
  String scamShowAllMessages(int count) {
    return 'Tunjuk semua $count mesej';
  }

  @override
  String get scamCloseResult => 'Tutup keputusan';

  @override
  String scamLastChecked(Object level) {
    return 'Semakan terakhir: $level';
  }

  @override
  String scamWatchAlertTitle(String name) {
    return 'Mungkin penipuan daripada $name';
  }

  @override
  String get scamWatchAlertsTitle => 'Amaran daripada pemantauan penipuan';

  @override
  String scamChance(int percent) {
    return 'Peluang penipuan: $percent%';
  }

  @override
  String scamLooksLike(String type) {
    return 'Kelihatan seperti: $type';
  }

  @override
  String get scamTypeOfficer =>
      'pegawai polis, mahkamah atau LHDN palsu (\"Macau scam\")';

  @override
  String get scamTypeBank => 'amaran bank atau e-dompet palsu';

  @override
  String get scamTypeParcel => 'penipuan bungkusan atau penghantaran';

  @override
  String get scamTypeInvestment => 'penipuan pelaburan';

  @override
  String get scamTypeJob => 'penipuan kerja';

  @override
  String get scamTypeLove => 'penipuan cinta';

  @override
  String get scamTypePrize => 'penipuan hadiah';

  @override
  String get scamTypeFamily => 'penipuan \"kecemasan keluarga\"';

  @override
  String get scamFlaggedTitle => 'Mesej yang menaikkan risiko:';

  @override
  String get scamReasonTrustThenAsk =>
      'Sembang bermula mesra, kemudian meminta wang, kod atau klik.';

  @override
  String get scamReasonRepeated =>
      'Wang, kod atau desakan disebut lebih daripada sekali.';

  @override
  String get scamTipTrustThenAsk =>
      'Penipu sering bersembang dengan baik berhari-hari sebelum meminta wang. Telefon orang itu di nombor yang anda sudah tahu untuk memastikan ia benar-benar mereka.';

  @override
  String get scamSemakMuleTitle =>
      'Semak nombor ini di Semak Mule (senarai polis nombor yang digunakan dalam penipuan):';

  @override
  String scamSemakMuleButton(String number) {
    return 'Salin $number dan buka Semak Mule';
  }

  @override
  String get scamSemakMuleCopied =>
      'Nombor disalin. Tampal dalam kotak carian Semak Mule.';

  @override
  String get scamWebFailed => 'Tidak dapat membuka laman web.';

  @override
  String get scamAiNotice =>
      'Disemak dengan AI Google Gemini: mesej yang anda semak dihantar kepada Google untuk tujuan ini.';

  @override
  String get scamCheckedByAi => 'Disemak oleh AI Gemini';

  @override
  String get scamCheckedOnPhone => 'Disemak pada telefon ini';

  @override
  String get scamAiReasonsTitle => 'Apa yang AI perasan:';

  @override
  String caregiverAlertMedication(String name, String medicine) {
    return '$name belum mengambil ubat: $medicine';
  }

  @override
  String caregiverAlertNoCheckIn(String name, String time) {
    return '$name belum melapor diri hari ini (sebelum $time)';
  }

  @override
  String get checkInTitle => 'Lapor diri harian';

  @override
  String checkInHint(String time) {
    return 'Ketik sekali sehari, sebelum $time, supaya keluarga tahu anda sihat.';
  }

  @override
  String get checkInButton => 'Saya OK hari ini';

  @override
  String checkInDone(String time) {
    return 'Anda telah melapor diri hari ini pada $time. Terima kasih!';
  }

  @override
  String get checkInPromptTitle => 'Selamat sejahtera! Anda OK?';

  @override
  String get checkInPromptBody =>
      'Buka PulseChat dan ketik \"Saya OK hari ini\" supaya keluarga tahu anda sihat.';

  @override
  String get checkInSettingsTitle => 'Lapor diri harian';

  @override
  String get checkInSwitch => 'Lapor diri harian \"Saya OK\"';

  @override
  String get checkInSwitchHint =>
      'Jika anda tidak melapor diri atau membuka aplikasi sebelum masa di bawah, aplikasi bertanya sama ada anda OK, kemudian memberitahu penjaga anda.';

  @override
  String get checkInTimeLabel => 'Lapor diri sebelum';

  @override
  String checkInDoneAt(String time) {
    return 'Telah melapor diri hari ini pada $time';
  }

  @override
  String checkInNotYet(String time) {
    return 'Belum melapor diri hari ini (sebelum $time)';
  }

  @override
  String checkInLate(String time) {
    return 'Belum melapor diri hari ini (sepatutnya sebelum $time)';
  }

  @override
  String get alertMapLegendHelpHere => 'Meminta bantuan di sini';

  @override
  String get liveLocationSosEnded =>
      'Mereka kata mereka selamat: perkongsian telah berhenti';

  @override
  String get escalationTitle => 'Belum ada yang menjawab';

  @override
  String get escalationCall999Button => 'Telefon 999 (polis dan ambulans)';

  @override
  String escalationCallContactSpoken(String name) {
    return 'Belum ada penjaga yang menjawab. Sila telefon $name sekarang.';
  }

  @override
  String get escalationCall999Spoken =>
      'Masih tiada jawapan. Jika anda perlukan bantuan segera, telefon 999 sekarang.';

  @override
  String get caregiverAlertRepeatBody =>
      'Masih belum diakui. Sila periksa keadaan mereka sekarang.';

  @override
  String get medicalCardTitle => 'Kad perubatan';

  @override
  String get medicalSettingsHint =>
      'Jenis darah, alahan, penyakit dan ubat, untuk paramedik';

  @override
  String get medicalEditButton => 'Ubah';

  @override
  String get medicalEmpty =>
      'Belum ada maklumat perubatan. Tambah supaya paramedik tahu tentang alahan dan ubat anda semasa kecemasan.';

  @override
  String get medicalBloodType => 'Jenis darah';

  @override
  String get medicalAllergies => 'Alahan';

  @override
  String get medicalConditions => 'Penyakit dan keadaan';

  @override
  String get medicalMedicines => 'Ubat';

  @override
  String get medicalNotes => 'Nota untuk paramedik';

  @override
  String get medicalNotGiven => 'Tidak dinyatakan';

  @override
  String get medicalNotKnown => 'Tidak diketahui';

  @override
  String get medicalEditTitle => 'Ubah kad perubatan';

  @override
  String get medicalEditIntro =>
      'Ditunjukkan kepada paramedik dari skrin SOS, dan pada skrin kunci semasa kecemasan. Disimpan dalam telefon ini.';

  @override
  String get medicalAllergiesHint => 'Contoh: penisilin, makanan laut';

  @override
  String get medicalConditionsHint => 'Contoh: kencing manis, darah tinggi';

  @override
  String get medicalMedicinesHint => 'Contoh: Amlodipine 5 mg setiap pagi';

  @override
  String get medicalNotesHint => 'Contoh: memakai perentak jantung';

  @override
  String medicalUseReminders(String list) {
    return 'Guna peringatan ubat saya: $list';
  }

  @override
  String get medicalSaved => 'Kad perubatan disimpan.';

  @override
  String medicalBloodTypeLine(String type) {
    return 'Jenis darah: $type';
  }

  @override
  String medicalAllergiesLine(String text) {
    return 'Alahan: $text';
  }

  @override
  String medicalConditionsLine(String text) {
    return 'Penyakit: $text';
  }

  @override
  String medicalMedicinesLine(String text) {
    return 'Ubat: $text';
  }

  @override
  String medicalContactLine(String name, String phone) {
    return 'Kenalan kecemasan: $name $phone';
  }

  @override
  String get medicalLockScreenTitle => 'SOS: maklumat perubatan';

  @override
  String get medicalShowButton => 'Tunjuk kad perubatan saya';

  @override
  String get scamCallTitle => 'Amaran panggilan penipuan';

  @override
  String get scamCallHint =>
      'Semasa telefon berdering, PulseChat memberi amaran tentang nombor tersembunyi, luar negara dan tidak dikenali, serta nombor yang anda sekat. Panggilan tidak pernah disekat.';

  @override
  String get scamCallSwitch =>
      'Beri amaran tentang panggilan yang mungkin penipuan';

  @override
  String get scamCallRefused =>
      'PulseChat tidak dibenarkan menyemak panggilan. Hidupkan semula suis dan pilih PulseChat apabila Android bertanya.';

  @override
  String get scamCallRecentTitle => 'Panggilan yang telah diberi amaran';

  @override
  String get scamCallKindBlocked => 'Nombor yang anda sekat';

  @override
  String get scamCallKindHidden => 'Nombor tersembunyi';

  @override
  String get scamCallKindOverseas => 'Nombor luar negara';

  @override
  String get scamCallKindUnknown => 'Bukan dalam kenalan anda';

  @override
  String get scamCallClear => 'Kosongkan senarai';

  @override
  String get scamCallBlocked =>
      'Amaran: nombor yang anda sekat sedang memanggil';

  @override
  String get scamCallHidden => 'Mungkin panggilan penipuan: nombor tersembunyi';

  @override
  String get scamCallOverseas => 'Mungkin panggilan penipuan dari luar negara';

  @override
  String get scamCallUnknown => 'Pemanggil tidak dikenali: berhati-hati';

  @override
  String get scamCallBody =>
      'Jangan sekali-kali kongsi OTP, PIN, kata laluan atau butiran bank. Jika mereka mengaku polis atau bank anda, letak telefon dan hubungi nombor rasmi sendiri.';

  @override
  String get sosSmsButton => 'Hantar SOS melalui SMS';

  @override
  String sosSmsText(String name) {
    return 'SOS daripada $name (PulseChat): Saya perlukan bantuan.';
  }

  @override
  String get sosSmsSomeone => 'ahli keluarga anda';

  @override
  String sosSmsLocation(String link) {
    return 'Lokasi saya: $link';
  }

  @override
  String get sosSmsFailed => 'Tidak dapat membuka aplikasi SMS.';

  @override
  String caregiverAlertLowMedicine(String name, String medicine) {
    return 'Ubat $name hampir habis: $medicine';
  }

  @override
  String get medicineTrackButton => 'Kira baki tablet (untuk tambah stok)';

  @override
  String medicineLeft(int count) {
    return 'baki $count';
  }

  @override
  String medicineDaysLeft(int days) {
    return 'kira-kira $days hari';
  }

  @override
  String get medicineRefillSoon => 'tambah stok segera';

  @override
  String medicineStockTitle(String medicine) {
    return 'Baki tablet: $medicine';
  }

  @override
  String get medicineLeftLabel => 'Baki tablet sekarang';

  @override
  String get medicinePerDoseLabel => 'Tablet setiap kali';

  @override
  String get medicineStopTracking => 'Berhenti mengira';

  @override
  String medicineLowTitle(String medicine) {
    return 'Hampir habis: $medicine';
  }

  @override
  String medicineLowBodyDays(int days) {
    return 'Tinggal kira-kira $days hari. Minta doktor atau farmasi untuk tambah stok.';
  }

  @override
  String medicineLowBodyDoses(int count) {
    return 'Tinggal $count. Minta doktor atau farmasi untuk tambah stok.';
  }

  @override
  String checkRequestTitle(String name) {
    return '$name bertanya: Anda OK?';
  }

  @override
  String get checkRequestBody =>
      'Buka PulseChat dan jawab dengan satu ketikan.';

  @override
  String checkRequestSpoken(String name) {
    return '$name bertanya sama ada anda OK. Ketik Saya OK, atau Saya perlukan bantuan.';
  }

  @override
  String get checkAnswerOk => 'Saya OK';

  @override
  String get checkAnswerHelp => 'Saya perlukan bantuan';

  @override
  String get checkAskButton => 'Tanya: Anda OK?';

  @override
  String checkAskSent(String name) {
    return 'Telah bertanya kepada $name. Jawapan akan dipaparkan di sini.';
  }

  @override
  String checkWaiting(String time) {
    return 'Ditanya pada $time, menunggu jawapan';
  }

  @override
  String checkAnsweredOk(String name, String time) {
    return '$name kata mereka OK ($time)';
  }

  @override
  String checkAnsweredHelp(String name) {
    return '$name kata mereka perlukan bantuan: SOS telah dihantar';
  }

  @override
  String get healthTitle => 'Bacaan kesihatan saya';

  @override
  String get healthSettingsHint =>
      'Tekanan darah, gula darah, kadar jantung dan berat badan';

  @override
  String get healthIntro =>
      'Catat bacaan anda di sini. Doktor dan, jika anda berkongsi kesejahteraan, keluarga anda boleh melihat perubahannya.';

  @override
  String get healthBloodPressure => 'Tekanan darah';

  @override
  String get healthBloodSugar => 'Gula darah';

  @override
  String get healthHeartRate => 'Kadar jantung';

  @override
  String get healthWeight => 'Berat badan';

  @override
  String get healthAddButton => 'Tambah';

  @override
  String get healthNone => 'Belum ada bacaan';

  @override
  String get healthSystolic => 'Nombor atas (sistolik)';

  @override
  String get healthDiastolic => 'Nombor bawah (diastolik)';

  @override
  String get healthSaved => 'Bacaan disimpan.';

  @override
  String get healthFlagLow =>
      'Lebih rendah daripada biasa. Berehat dan ukur semula; hubungi doktor jika rasa tidak sihat.';

  @override
  String get healthFlagHigh =>
      'Lebih tinggi daripada biasa. Berehat dan ukur semula; beritahu doktor.';

  @override
  String get healthFlagUrgent =>
      'Terlalu tinggi atau terlalu rendah. Jika rasa tidak sihat, hubungi doktor atau 999 sekarang.';

  @override
  String get reportButton => 'Laporan mingguan (PDF)';

  @override
  String reportTitle(String name) {
    return 'Laporan mingguan: $name';
  }

  @override
  String reportPeriod(String from, String to) {
    return '$from hingga $to';
  }

  @override
  String reportFooter(String date) {
    return 'Dibuat dengan PulseChat pada $date. Ringkasan untuk dibincangkan dengan doktor; bukan rekod perubatan.';
  }

  @override
  String get reportReminders => 'Peringatan dan ubat';

  @override
  String reportReminderCounts(int done, int snoozed, int missed) {
    return 'Selesai: $done · Ditunda: $snoozed · Terlepas: $missed';
  }

  @override
  String reportMissed(String title, String when) {
    return 'Terlepas: $title ($when)';
  }

  @override
  String get reportCheckInOff => 'Lapor diri harian dimatikan.';

  @override
  String reportLastCheckIn(String when) {
    return 'Lapor diri terakhir: $when';
  }

  @override
  String get reportNoCheckIn => 'Tiada lapor diri direkodkan.';

  @override
  String get reportMood => 'Emosi (daripada sembang kesejahteraan)';

  @override
  String get reportNoMood => 'Tiada emosi direkodkan minggu ini.';

  @override
  String get reportAlerts => 'Amaran minggu ini';

  @override
  String get reportNoAlerts => 'Tiada amaran minggu ini.';

  @override
  String get zoneScheduleTitle => 'Bila dipantau';

  @override
  String get zoneScheduleAlways => 'Sepanjang masa';

  @override
  String zoneScheduleBetween(String from, String to, String days) {
    return '$from hingga $to, $days';
  }

  @override
  String get zoneEveryDay => 'setiap hari';

  @override
  String get zoneFrom => 'Dari';

  @override
  String get zoneTo => 'Hingga';

  @override
  String get zoneDaysHint => 'Pada hari ini (tiada dipilih: setiap hari):';

  @override
  String get zonePausedNow =>
      'Tidak dipantau sekarang: di luar masa yang dipilih.';

  @override
  String get privacyNoticeTitle => 'Notis privasi';

  @override
  String get privacyIntro =>
      'PulseChat menyimpan sebahagian maklumat peribadi anda supaya anda kekal selamat dan berhubung. Berikut ialah apa, mengapa, dan hak anda di bawah Akta Perlindungan Data Peribadi 2010.';

  @override
  String get privacyWhatTitle => 'Apa yang disimpan';

  @override
  String get privacyWhatBody =>
      'Nama, umur, e-mel dan nombor telefon anda; kenalan dipercayai; peringatan dan sama ada anda mengambilnya; Zon Selamat dan, semasa SOS atau selepas keluar darinya, lokasi anda; mesej dan panggilan dengan keluarga yang dipautkan; emosi sembang kesejahteraan (bukan apa yang anda taip), lapor diri, bacaan kesihatan dan kad perubatan; semakan penipuan; dan tetapan aplikasi.';

  @override
  String get privacyWhoTitle => 'Siapa boleh melihatnya';

  @override
  String get privacyWhoBody =>
      'Hanya anda dan keluarga atau penjaga yang anda pautkan dan luluskan. Anda pilih apa yang mereka terima: amaran SOS dan Zon Selamat, dan ringkasan kesejahteraan hanya jika anda menghidupkannya. Semakan penipuan, dan apa yang anda katakan kepada Pembantu AI (bersama nama kenalan dan tajuk peringatan anda), mungkin dihantar ke Google Gemini untuk memahaminya; anda boleh mematikan penggunaan pembantu dalam Tetapan. Tiada apa-apa dijual atau digunakan untuk iklan.';

  @override
  String get privacyWhereTitle => 'Di mana disimpan';

  @override
  String get privacyWhereBody =>
      'Dalam telefon ini, dan dalam Google Firebase (rantau Malaysia, asia-southeast1) supaya keluarga anda menerima amaran dan data anda kekal apabila anda menukar telefon. Kad perubatan, bacaan kesihatan dan lapor diri kekal dalam telefon ini (bacaan dikongsi hanya dalam ringkasan kesejahteraan anda).';

  @override
  String get privacyRightsTitle => 'Hak anda';

  @override
  String get privacyRightsBody =>
      'Anda boleh melihat dan membetulkan maklumat anda dalam aplikasi, mematikan perkongsian bila-bila masa, memutuskan pautan penjaga, dan memadam akaun serta data anda di Tetapan → Padam akaun dan data saya. Mesej yang telah dihantar kekal dengan penerimanya.';

  @override
  String get privacyAgreeButton => 'Saya setuju';

  @override
  String get privacyDisagreeButton => 'Saya tidak setuju: log keluar';

  @override
  String get privacyAgreeCheckbox =>
      'Saya telah membaca dan bersetuju dengan notis privasi';

  @override
  String get privacyAgreeRequired =>
      'Sila bersetuju dengan notis privasi untuk membuat akaun.';

  @override
  String get privacyReadButton => 'Baca notis privasi';

  @override
  String get deleteAccountTitle => 'Padam akaun dan data saya';

  @override
  String get deleteAccountIntro =>
      'Ini memadam akaun, kenalan, peringatan, Zon Selamat, bacaan kesihatan, kad perubatan, semakan penipuan, amaran dan tetapan anda, daripada telefon ini dan daripada awan. Pautan penjaga anda tamat. Ini tidak boleh dibatalkan.';

  @override
  String get deleteAccountKept =>
      'Mesej yang telah anda hantar kekal dalam sembang penerima.';

  @override
  String get deleteAccountButton => 'Padam semuanya';

  @override
  String get deleteAccountConfirmTitle => 'Padam akaun anda?';

  @override
  String get deleteAccountConfirmBody =>
      'Semua yang disenaraikan akan dipadam dan tidak boleh dikembalikan.';

  @override
  String get deleteAccountDone => 'Akaun dan data anda telah dipadam.';

  @override
  String caregiverAlertLowBattery(String name, String level) {
    return 'Bateri telefon $name lemah ($level)';
  }

  @override
  String caregiverAlertNoMovement(String name, String hours) {
    return 'Telefon $name tidak bergerak selama $hours jam';
  }

  @override
  String lowBatteryTitle(int level) {
    return 'Bateri lemah: $level%';
  }

  @override
  String get lowBatteryBody =>
      'Sila cas telefon anda supaya SOS dan amaran keselamatan terus berfungsi.';

  @override
  String get phoneWatchTitle => 'Semakan telefon';

  @override
  String get lowBatterySwitch => 'Beritahu penjaga apabila bateri saya lemah';

  @override
  String get lowBatterySwitchHint =>
      'Pada 15%, supaya SOS dan amaran keselamatan terus berfungsi.';

  @override
  String get noMovementSwitch =>
      'Beritahu penjaga jika telefon saya tidak bergerak selama 6 jam';

  @override
  String get noMovementSwitchHint =>
      'Antara 8:00 dan 21:00. Hanya berguna jika anda sentiasa membawa telefon.';

  @override
  String get backupCaregiverSwitch => 'Penjaga simpanan';

  @override
  String get backupCaregiverDetail =>
      'Hanya dimaklumkan jika tiada sesiapa menjawab SOS atau jatuh dalam 3 minit.';

  @override
  String get backupCaregiverNote =>
      'Anda penjaga simpanan: anda dimaklumkan jika tiada orang lain menjawab dalam 3 minit.';

  @override
  String get otherPlacesTitle => 'Tempat selamat lain';

  @override
  String get otherPlacesHint =>
      'Seperti rumah anak perempuan anda atau klinik. Anda selamat di mana-mana tempat ini; penjaga dimaklumkan hanya selepas anda meninggalkan semuanya.';

  @override
  String get addPlaceHereButton => 'Tambah tempat saya berada sekarang';

  @override
  String get placeNameLabel => 'Nama tempat ini';

  @override
  String removePlaceTooltip(Object name) {
    return 'Buang $name';
  }

  @override
  String placeAdded(Object name) {
    return '$name ditambah sebagai tempat selamat';
  }

  @override
  String get placeAddFailed =>
      'Tidak dapat mengesan lokasi anda dengan jelas. Cuba lagi dekat tingkap atau di luar.';

  @override
  String briefingGreeting(Object name) {
    return 'Selamat pagi, $name.';
  }

  @override
  String get briefingGreetingNoName => 'Selamat pagi.';

  @override
  String briefingDate(Object date) {
    return 'Hari ini $date.';
  }

  @override
  String briefingItem(String title, String time) {
    return '$title pada $time';
  }

  @override
  String briefingMedicines(Object list) {
    return 'Ubat anda hari ini: $list.';
  }

  @override
  String get briefingNoMedicine => 'Tiada ubat hari ini.';

  @override
  String briefingAppointments(Object list) {
    return 'Temu janji: $list.';
  }

  @override
  String briefingTasks(Object list) {
    return 'Juga hari ini: $list.';
  }

  @override
  String get briefingNothing => 'Tiada apa-apa dirancang hari ini.';

  @override
  String briefingLow(Object names) {
    return 'Hampir habis: $names. Sila minta lagi tidak lama lagi.';
  }

  @override
  String get briefingEnd => 'Semoga hari anda baik.';

  @override
  String get briefingCardTitle => 'Rancangan hari ini';

  @override
  String get briefingCardButton => 'Bacakan untuk saya';

  @override
  String get briefingSettingsTitle => 'Taklimat pagi';

  @override
  String get briefingSwitch => 'Bacakan rancangan saya setiap pagi';

  @override
  String get briefingSwitchHint =>
      'Kali pertama anda membuka aplikasi sebelum tengah hari: tarikh, ubat, temu janji dan tugasan.';

  @override
  String get briefingReadNow => 'Bacakan rancangan hari ini sekarang';

  @override
  String get leaveLabel => 'Ingatkan saya untuk bertolak';

  @override
  String get leaveOff => 'Tidak';

  @override
  String leaveNowTitle(Object title) {
    return 'Masa untuk bertolak ke $title';
  }

  @override
  String leaveNowBody(Object time) {
    return 'Temu janji anda pada $time. Bawa IC dan ubat anda.';
  }

  @override
  String tourStep(int step, int total) {
    return 'Langkah $step daripada $total';
  }

  @override
  String get tourSkip => 'Langkau';

  @override
  String get tourNext => 'Seterusnya';

  @override
  String get tourBack => 'Kembali';

  @override
  String get tourDone => 'Mula menggunakan PulseChat';

  @override
  String get tourReadAloud => 'Bacakan';

  @override
  String get tourOpen => 'Cara menggunakan PulseChat';

  @override
  String get tourWelcomeTitle => 'Selamat datang ke PulseChat';

  @override
  String get tourWelcomeBody =>
      'Lawatan ringkas tentang apa yang aplikasi ini lakukan untuk anda. Ia mengambil kira-kira satu minit.';

  @override
  String get tourSosTitle => 'Bantuan dengan satu butang';

  @override
  String get tourSosBody =>
      'Jika anda perlukan bantuan, tekan dan tahan butang SOS merah selama 2 saat. Keluarga anda dimaklumkan serta-merta dan boleh melihat lokasi anda.';

  @override
  String get tourRemindersTitle => 'Ubat dan temu janji';

  @override
  String get tourRemindersBody =>
      'Peringatan anda berbunyi pada masa yang betul dan boleh dibacakan. Tekan Sudah Diambil atau Selesai apabila sudah.';

  @override
  String get tourVoiceTitle => 'Cakap sahaja';

  @override
  String get tourVoiceBody =>
      'Tekan mikrofon, atau sebut \"Hi Po\", kemudian sebut apa yang anda perlukan, seperti \"telefon anak perempuan saya\".';

  @override
  String get tourSafetyTitle => 'Kekal selamat';

  @override
  String get tourSafetyBody =>
      'Zon Selamat, pengesanan jatuh dan semakan penipuan ada di skrin utama. Anda boleh menukar semuanya, dan lawatan ini, dalam Tetapan.';

  @override
  String get aiAssistantSwitch => 'Pembantu lebih pintar (Gemini)';

  @override
  String get aiAssistantSwitchHint =>
      'Memahami percakapan harian dan beberapa tugasan sekali gus. Apa yang anda katakan, bersama nama kenalan dan tajuk peringatan anda, dihantar ke Google Gemini. Mati: semuanya kekal dalam telefon ini.';

  @override
  String get navHealth => 'Kesihatan';

  @override
  String get healthTabTitle => 'Kesihatan';

  @override
  String get stepsTitle => 'Langkah';

  @override
  String get stepsTodayLabel => 'langkah hari ini';

  @override
  String stepsGoal(Object goal) {
    return 'Sasaran: $goal langkah';
  }

  @override
  String get stepsGoalReached => 'Sasaran dicapai hari ini. Syabas!';

  @override
  String get stepsGoalTitle => 'Sasaran langkah harian';

  @override
  String get stepsEnable => 'Kira langkah saya';

  @override
  String get stepsEnableHint =>
      'Menggunakan pengira langkah telefon sendiri. Bawa telefon bersama anda, contohnya dalam poket.';

  @override
  String get stepsPermissionNeeded =>
      'Benarkan \"Aktiviti fizikal\" untuk PulseChat mengira langkah anda.';

  @override
  String get sleepTitle => 'Tidur';

  @override
  String sleepLength(int hours, int minutes) {
    return '$hours j $minutes min';
  }

  @override
  String sleepLastNight(Object length) {
    return 'Malam tadi: $length';
  }

  @override
  String get sleepNone => 'Tiada rekod tidur untuk malam tadi.';

  @override
  String get sleepLog => 'Rekod tidur saya';

  @override
  String get sleepBedtime => 'Bila anda masuk tidur?';

  @override
  String get sleepWake => 'Bila anda bangun?';

  @override
  String get sleepInvalid =>
      'Sila semak masa: tidur mesti tamat sebelum sekarang dan kurang daripada sehari.';

  @override
  String get foodTitle => 'Makanan dan kalori';

  @override
  String foodEaten(Object kcal) {
    return 'Dimakan hari ini: $kcal kcal';
  }

  @override
  String foodBurned(Object kcal) {
    return 'Dibakar hari ini: $kcal kcal';
  }

  @override
  String get foodNone => 'Tiada apa-apa ditambah hari ini.';

  @override
  String get foodAdd => 'Tambah makanan atau minuman';

  @override
  String get foodQuick =>
      'Pilihan pantas (kcal untuk satu hidangan biasa, sebagai panduan):';

  @override
  String get foodName => 'Makanan atau minuman';

  @override
  String get foodKcal => 'Kalori (kcal)';

  @override
  String foodRemove(Object name) {
    return 'Buang $name';
  }

  @override
  String get foodPhoto => 'Ambil gambar makanan anda';

  @override
  String get foodPhotoGallery => 'Pilih gambar';

  @override
  String get foodPhotoHint =>
      'Gemini AI meneka makanan dan kalori. Anda semak dahulu sebelum disimpan.';

  @override
  String get foodPhotoWorking => 'Gemini sedang melihat makanan anda…';

  @override
  String get foodPhotoReviewTitle => 'Betulkah ini?';

  @override
  String get foodPhotoReviewNote =>
      'Tekaan daripada Gemini AI, bukan tepat. Ubah apa-apa yang salah.';

  @override
  String foodPhotoTotal(Object kcal) {
    return 'Jumlah: $kcal kcal';
  }

  @override
  String get foodPhotoNotFood =>
      'Tiada makanan atau minuman dijumpai dalam gambar. Sila cuba lagi.';

  @override
  String get foodPhotoFailed =>
      'Gambar tidak dapat disemak. Sila cuba lagi, atau tambah makanan sendiri.';

  @override
  String get foodPhotoTryAgain => 'Cuba lagi';

  @override
  String foodCheckMatches(String name, int grams) {
    return 'Disemak dengan pangkalan data makanan: $name, kira-kira $grams g';
  }

  @override
  String foodCheckDiffers(String name, int grams) {
    return 'Gemini dan pangkalan data makanan berbeza ($name, kira-kira $grams g). Pilih satu:';
  }

  @override
  String foodCheckTable(int kcal) {
    return 'Pangkalan data: $kcal kcal';
  }

  @override
  String foodCheckGemini(int kcal) {
    return 'Gemini: $kcal kcal';
  }

  @override
  String get foodCheckAiOnly =>
      'Tiada dalam pangkalan data makanan: anggaran Gemini AI sahaja';

  @override
  String get foodTableSource =>
      'Pangkalan data makanan: Jadual Komposisi Makanan Indonesia (TKPI), kalori setiap 100 g.';

  @override
  String get foodSearchLabel => 'Cari dalam senarai makanan';

  @override
  String get foodGramsLabel => 'Jumlah (g)';

  @override
  String get foodSearchNone =>
      'Tiada dalam senarai makanan. Taip nama dan kalori sendiri.';

  @override
  String foodGuideOf(Object kcal) {
    return 'daripada panduan harian $kcal kcal';
  }

  @override
  String get foodTodayTitle => 'Makanan hari ini';

  @override
  String get foodAddByName => 'Tambah ikut nama';

  @override
  String get foodStatsTitle => 'Semakan pangkalan data makanan';

  @override
  String foodStatsAgree(int matched, int compared, int percent) {
    return 'Gemini sepadan dengan pangkalan data makanan $matched daripada $compared kali ($percent%)';
  }

  @override
  String foodStatsMissing(int count) {
    return '$count makanan tiada dalam pangkalan data (Gemini sahaja)';
  }

  @override
  String foodStatsKept(int count) {
    return 'Anda memilih nilai Gemini sebanyak $count kali';
  }

  @override
  String get foodStatsHint =>
      'Sepadan bermaksud perbezaannya dalam lingkungan 30%.';

  @override
  String foodReviewSave(Object kcal) {
    return 'Simpan $kcal kcal';
  }

  @override
  String foodPhotoSaved(Object kcal) {
    return '$kcal kcal ditambah.';
  }

  @override
  String get fromHealthConnect => 'daripada Health Connect';

  @override
  String get readingsSectionTitle => 'Tekanan darah dan lain-lain';

  @override
  String get hcTitle => 'Health Connect';

  @override
  String get hcIntro =>
      'PulseChat membaca data kesihatan anda daripada Health Connect, tempat aplikasi jam tangan dan aplikasi kesihatan lain menyimpannya. PulseChat hanya membacanya.\n\nUntuk jam tangan Xiaomi (contohnya Watch S4):\n1. Buka Mi Fitness dan pastikan jam tangan telah disegerakkan.\n2. Dalam Mi Fitness, buka Profil, kemudian Data pihak ketiga, kemudian Health Connect, dan benarkan kadar jantung, tidur, oksigen darah dan langkah.\n3. Kembali ke sini, ketik Sambung Health Connect, dan benarkan PulseChat membacanya.\n\nSamsung Health, Fitbit, Google Fit dan aplikasi lain berfungsi dengan cara yang sama. Tiada jam tangan? Taip bacaan anda di halaman ini, atau beritahu pembantu, contohnya \"tekanan darah saya 130 per 85\".';

  @override
  String get hcConnect => 'Sambung Health Connect';

  @override
  String get hcInstall => 'Pasang Health Connect';

  @override
  String get hcUnavailable =>
      'Health Connect tiada pada telefon ini. Langkah anda masih dikira oleh telefon, dan anda boleh merekod tidur dan makanan di sini.';

  @override
  String get healthGuideNote =>
      'Panduan untuk membantu anda kekal aktif, bukan nasihat perubatan.';

  @override
  String careStepsToday(Object steps) {
    return 'Hari ini: $steps langkah';
  }

  @override
  String careSlept(int hours, int minutes) {
    return 'tidur $hours j $minutes min';
  }

  @override
  String get stepsNoSensor =>
      'Telefon ini tiada pengira langkah. Sambung Health Connect di bawah untuk melihat langkah daripada jam pintar atau aplikasi kesihatan lain.';

  @override
  String get feedbackTitle => 'Hantar maklum balas';

  @override
  String get feedbackSettingsHint => 'Beritahu kami apa yang perlu diperbaiki';

  @override
  String get feedbackIntro =>
      'Beritahu kami apa yang tidak berfungsi dengan baik atau apa yang boleh menjadikan PulseChat lebih baik untuk anda. Pasukan kami membaca setiap mesej.';

  @override
  String get feedbackTopicQuestion => 'Tentang apa?';

  @override
  String get feedbackTopicAi => 'Pembantu AI';

  @override
  String get feedbackTopicReminders => 'Peringatan';

  @override
  String get feedbackTopicSafety => 'SOS dan keselamatan';

  @override
  String get feedbackTopicMessages => 'Mesej dan panggilan';

  @override
  String get feedbackTopicHealth => 'Kesihatan';

  @override
  String get feedbackTopicOther => 'Lain-lain';

  @override
  String get feedbackRatingQuestion => 'Sejauh mana anda berpuas hati?';

  @override
  String get feedbackRating1 => 'Sangat tidak puas hati';

  @override
  String get feedbackRating2 => 'Tidak puas hati';

  @override
  String get feedbackRating3 => 'Sederhana';

  @override
  String get feedbackRating4 => 'Puas hati';

  @override
  String get feedbackRating5 => 'Sangat puas hati';

  @override
  String get feedbackMessageQuestion =>
      'Apa yang berlaku, atau apa yang perlu kami perbaiki?';

  @override
  String get feedbackMessageHint =>
      'Contohnya: pembantu tidak faham apabila saya minta telefon anak lelaki saya.';

  @override
  String get feedbackIncludeChat => 'Sertakan mesej sembang AI terakhir saya';

  @override
  String feedbackIncludeChatHint(int count) {
    return '$count baris terakhir, untuk membantu kami melihat apa yang salah.';
  }

  @override
  String get feedbackSend => 'Hantar maklum balas';

  @override
  String get feedbackThanks =>
      'Terima kasih! Maklum balas anda membantu kami memperbaiki PulseChat.';

  @override
  String get feedbackNeedSomething =>
      'Pilih satu muka atau tulis beberapa perkataan dahulu.';

  @override
  String get feedbackPrivacy =>
      'Dihantar bersama akaun anda, bahasa dan sama ada anda warga emas atau penjaga, supaya pasukan dapat memahaminya. Ia tidak sekali-kali dikongsi dengan keluarga anda.';

  @override
  String get confirmFeedback =>
      'Maaf ia tidak berfungsi dengan baik. Mahu beri maklum balas?';

  @override
  String get openingFeedback => 'Membuka borang maklum balas.';

  @override
  String get spokenLast => 'Baru disebut';

  @override
  String get remindersBannerEmpty =>
      'Tiada peringatan akan datang · Ketik untuk menambah';

  @override
  String get messageOptionsHint =>
      'tunjukkan pilihan: reaksi, balas, salin, semak penipuan dan lain-lain';

  @override
  String get messageCopy => 'Salin';

  @override
  String get messageCopied =>
      'Disalin. Untuk tampal, tekan lama kotak mesej, kemudian ketik Tampal.';

  @override
  String get messageSelectText => 'Pilih sebahagian teks';

  @override
  String get messageScamCheckDetail =>
      'Ragu-ragu tentang mesej ini? Semak sekarang.';

  @override
  String get messageReply => 'Balas';

  @override
  String get messageForward => 'Kirim semula';

  @override
  String get messageShare => 'Kongsi';

  @override
  String get messageInfo => 'Maklumat mesej';

  @override
  String get messageDelete => 'Padam';

  @override
  String get messageActionFailed =>
      'Tidak berjaya. Semak internet dan cuba lagi.';

  @override
  String get messageForwardTo => 'Kirim semula kepada';

  @override
  String messageForwarded(String name) {
    return 'Dikirim semula kepada $name';
  }

  @override
  String get messageInfoSent => 'Dihantar';

  @override
  String get messageInfoReceived => 'Diterima';

  @override
  String get messageInfoNotRead => 'Belum dibaca';

  @override
  String get messageDeleteTitle => 'Padam untuk semua?';

  @override
  String get messageDeleteBody =>
      'Mesej akan dibuang untuk anda berdua, dan \"Mesej ini telah dipadam\" akan dipaparkan.';

  @override
  String get messageDeleted => 'Mesej ini telah dipadam';

  @override
  String get messageDeletedByYou => 'Anda telah memadam mesej ini';

  @override
  String get messageForwardedLabel => 'Dikirim semula';

  @override
  String messageReactions(String emojis) {
    return 'Reaksi: $emojis';
  }

  @override
  String get messageRemoveReaction => 'buang reaksi anda';

  @override
  String get replyYou => 'Anda';

  @override
  String replyingTo(String name) {
    return 'Membalas $name';
  }

  @override
  String get cancelReply => 'Batal balas';

  @override
  String get screenTimeTitle => 'Masa skrin';

  @override
  String get screenTimeIntro =>
      'Lihat berapa lama anda menggunakan telefon setiap hari, dan berapa lama anda berehat daripada skrin.';

  @override
  String get screenTimeAllow => 'Hidupkan masa skrin';

  @override
  String get screenTimeAllowHint =>
      'Telefon akan membuka \"Akses penggunaan\". Ketik PulseChat, hidupkannya, kemudian kembali.';

  @override
  String get screenTimeOnToday => 'Di skrin hari ini';

  @override
  String get screenTimeOffToday =>
      'Jauh dari skrin hari ini (7 pagi – 10 malam)';

  @override
  String get screenTimeLegendOn => 'di skrin';

  @override
  String get screenTimeLegendOff => 'jauh dari skrin';

  @override
  String get screenTimeBalanced =>
      'Imbangan yang baik. Teruskan berehat daripada skrin.';

  @override
  String get screenTimeHigh =>
      'Banyak masa di skrin hari ini. Rehatkan mata beberapa minit setiap jam, atau berjalan sebentar.';

  @override
  String get screenTimeLateNight =>
      'Anda menggunakan telefon lewat malam tadi. Simpan telefon sebelum 10 malam supaya tidur lebih lena.';

  @override
  String get screenTimeFailed =>
      'Masa skrin tidak dapat dibaca sekarang. Cuba lagi nanti.';

  @override
  String get screenTimeRefresh => 'Muat semula';

  @override
  String get healthReportTitle => 'Laporan kesihatan';

  @override
  String get healthReportButton => 'Laporan kesihatan saya';

  @override
  String get healthReportButtonHint =>
      'Langkah, tidur, masa skrin, makanan dan bacaan dalam carta, untuk dikongsi dengan keluarga atau doktor.';

  @override
  String get healthReportIntro =>
      'Semua daripada tab Kesihatan anda di satu tempat. Keluarga yang anda kongsikan kesejahteraan anda juga melihat carta ini.';

  @override
  String get healthReportEmpty =>
      'Belum ada data kesihatan. Kira langkah, catat tidur atau tambah bacaan di tab Kesihatan.';

  @override
  String get healthReportHighlights => 'Minggu ini';

  @override
  String get healthReportCharts => 'Carta';

  @override
  String get healthReportShare => 'Kongsi sebagai PDF';

  @override
  String get healthReportPdfName => 'Laporan kesihatan';

  @override
  String get healthReportLast7 => '7 hari lepas';

  @override
  String get healthReportLast14 => '14 hari lepas';

  @override
  String healthReportAvgSteps(String steps) {
    return 'Purata langkah: $steps sehari';
  }

  @override
  String healthReportAvgSleep(String length) {
    return 'Purata tidur: $length semalam';
  }

  @override
  String healthReportAvgScreen(String length) {
    return 'Purata masa skrin: $length sehari';
  }

  @override
  String healthReportLateNight(int count) {
    return 'Hari menggunakan telefon lewat malam: $count';
  }

  @override
  String healthReportOutOfRange(int count) {
    return 'Bacaan di luar julat biasa: $count';
  }

  @override
  String healthReportUrgent(int count) {
    return 'Bacaan yang perlu berjumpa doktor segera: $count';
  }

  @override
  String get healthReportAllNormal =>
      'Semua bacaan kesihatan dalam julat biasa.';

  @override
  String get healthChartSteps => 'Langkah setiap hari';

  @override
  String get healthChartSleep => 'Tidur setiap malam (jam)';

  @override
  String get healthChartScreen => 'Masa skrin setiap hari (jam)';

  @override
  String get healthChartCalories => 'Makanan dimakan setiap hari (kcal)';

  @override
  String healthChartReading(String type, String unit) {
    return '$type ($unit)';
  }

  @override
  String get healthSeriesSystolic => 'Nombor atas';

  @override
  String get healthSeriesDiastolic => 'Nombor bawah';

  @override
  String get healthSeriesKcal => 'kcal dimakan';

  @override
  String healthChartHighFrom(String value) {
    return 'Tinggi dari $value';
  }

  @override
  String get summaryFood => 'Dimakan';

  @override
  String get emptyChatsTitle => 'Belum ada sembang';

  @override
  String get emptyChatsBody =>
      'Minta keluarga anda memaut dengan anda dalam aplikasi PulseChat mereka. Permintaan mereka akan muncul di sini untuk diluluskan.';

  @override
  String get emptyLinkedTitle => 'Belum ada yang dipautkan';

  @override
  String get emptyLinkedBody =>
      'Tekan \"Pautkan warga emas\" dan masukkan e-mel yang mereka daftarkan.';

  @override
  String get emptyAlertsBody =>
      'Amaran SOS, jatuh dan Zon Selamat akan dipaparkan di sini.';

  @override
  String get learnMore => 'Ketahui lanjut';

  @override
  String get openMyProfile => 'Buka profil saya';

  @override
  String get scamCheckIntroShort =>
      'Semak sembang anda untuk penipuan. Aplikasi hanya memberi nasihat.';

  @override
  String get scamChatSectionShort => 'Pilih sembang untuk menyemak penipuan.';

  @override
  String get outingShort => 'Beritahu keluarga apa yang anda lakukan.';

  @override
  String get alarmShort =>
      'Skrin penuh dengan bunyi loceng, walaupun dalam mod senyap.';

  @override
  String get wakeWordShort =>
      'Sebut \"Hi Po\", kemudian apa yang anda perlukan.';

  @override
  String get checkInShort =>
      '\"Saya OK\" setiap hari, supaya keluarga tahu anda baik-baik sahaja.';

  @override
  String get aiAssistantShort => 'Gemini AI memahami pertuturan harian.';

  @override
  String get shareWellbeingShort =>
      'Mood dan peringatan anda, bukan apa yang anda taip.';

  @override
  String get healthIntroShort => 'Catat bacaan anda di sini.';

  @override
  String get healthReportShort =>
      'Semua dari tab Kesihatan anda di satu tempat.';

  @override
  String get hcIntroShort =>
      'Sambung Health Connect untuk melihat kadar jantung, oksigen darah, tidur dan langkah yang direkod oleh jam tangan atau aplikasi kesihatan anda.';

  @override
  String get linkPrivacyShort =>
      'Apa yang anda akan terima selepas mereka meluluskan.';

  @override
  String get showLess => 'Tunjuk kurang';

  @override
  String get fallDetectionShort =>
      'Selepas jatuh dengan kuat, telefon bertanya sama ada anda OK. Jika anda tidak menjawab dalam 15 saat, bantuan diminta.';

  @override
  String get monitoringOnShort => 'Disemak setiap 15 saat';

  @override
  String get otherPlacesShort => 'Anda juga selamat di mana-mana tempat ini.';

  @override
  String get privacyWhatShort =>
      'Butiran, kenalan, peringatan dan maklumat keselamatan anda.';

  @override
  String get privacyWhoShort =>
      'Hanya anda dan keluarga atau penjaga yang anda luluskan.';

  @override
  String get privacyWhereShort =>
      'Dalam telefon ini, dan dalam Google Firebase di Malaysia.';

  @override
  String get privacyRightsShort =>
      'Lihat, betulkan atau padam maklumat anda pada bila-bila masa.';

  @override
  String get loadingLabel => 'Memuatkan';

  @override
  String get callByPhoneInstead => 'Telefon melalui talian biasa';

  @override
  String get feedbackOfferTitle => 'Maaf ia tidak berfungsi dengan baik';

  @override
  String get feedbackOfferBody =>
      'Beritahu kami apa yang salah, dan kami akan menjadikan PulseChat lebih baik.';

  @override
  String get feedbackGive => 'Beri maklum balas';

  @override
  String get feedbackNotNow => 'Bukan sekarang';

  @override
  String get feedbackDeclined =>
      'Tiada masalah. Anda boleh menghantar maklum balas bila-bila masa dari Profil.';

  @override
  String get assistantModeAi => 'Gemini AI · tanya apa sahaja';

  @override
  String get assistantModeBasic => 'Mod asas · jawapan sedia ada';

  @override
  String get checkInHide => 'Sembunyikan hingga esok';

  @override
  String get contactsSearch => 'Cari kenalan';

  @override
  String get contactsSearchClose => 'Tutup carian';

  @override
  String get contactsSearchHint => 'Cari nama atau nombor';

  @override
  String get contactsInviteFriends => 'Jemput rakan';

  @override
  String get contactsInviteFriendsHint =>
      'Ajak keluarga dan rakan menyertai PulseChat';

  @override
  String get contactsInviteMessage =>
      'Hai! Saya guna PulseChat untuk berhubung dengan keluarga dan kekal selamat. Sila pasang PulseChat dan daftar dengan nombor telefon anda, supaya kita boleh bersembang dan membuat panggilan video.';

  @override
  String get contactsAddHint =>
      'Tambah keluarga dan rakan yang menggunakan PulseChat';

  @override
  String get contactsEmptyHint =>
      'Tambah orang yang paling kerap anda hubungi, dan seseorang untuk dihubungi semasa kecemasan.';

  @override
  String get contactsNoResults => 'Tiada kenalan dijumpai';

  @override
  String get contactsNoResultsHint =>
      'Cuba nama atau nombor lain, atau pilih “Semua”.';

  @override
  String get contactsTrustedSection => 'Kenalan dipercayai';

  @override
  String get contactsOtherSection => 'Kenalan lain';

  @override
  String get contactsFilterAll => 'Semua';

  @override
  String get contactsFilterCaregivers => 'Penjaga';

  @override
  String get contactsFilterElderly => 'Warga emas';

  @override
  String get contactsSortAZ => 'A–Z';

  @override
  String contactMessageTooltip(String name) {
    return 'Hantar mesej kepada $name';
  }

  @override
  String contactPhoneTooltip(String name) {
    return 'Telefon $name';
  }

  @override
  String contactOnApp(String role) {
    return 'Dalam PulseChat · $role';
  }

  @override
  String get contactActionMessage => 'Mesej';

  @override
  String get contactActionPhone => 'Telefon';

  @override
  String get contactActionInvite => 'Jemput';

  @override
  String get contactEmailLabel => 'E-mel';

  @override
  String contactLinkedNote(String name) {
    return '$name telah memautkan akaun PulseChat mereka kepada akaun anda: anda boleh menghantar mesej, panggilan suara dan panggilan video di sini. “Telefon” menggunakan talian telefon anda dan berfungsi tanpa internet.';
  }

  @override
  String contactNotOnAppNote(String name) {
    return '$name belum menggunakan PulseChat, jadi panggilan menggunakan talian telefon anda. Jemput mereka untuk bersembang dan panggilan video.';
  }

  @override
  String contactElderlyOnAppNote(String name) {
    return '$name juga menggunakan PulseChat. Panggilan menggunakan talian telefon anda; sembang dan panggilan video dalam PulseChat adalah dengan keluarga dan penjaga yang dipautkan kepada anda.';
  }

  @override
  String contactCaregiverOnAppNote(String name) {
    return '$name mempunyai akaun penjaga PulseChat. Untuk bermesej, panggilan video dan menerima amaran anda, minta mereka menghantar permintaan pautan dari aplikasi mereka.';
  }

  @override
  String get sharingOn => 'Hidup';

  @override
  String get sharingOff => 'Mati';

  @override
  String get sharingWellbeingTitle => 'Ringkasan kesejahteraan';

  @override
  String sharingTitle(String name) {
    return 'Apa yang $name boleh lihat';
  }

  @override
  String get sharingPageTitle => 'Perkongsian dan amaran';

  @override
  String get sharingLinkEnded => 'Penjaga ini tidak lagi dipautkan.';

  @override
  String get sharingSaved => 'Disimpan';

  @override
  String sharingIntro(String name) {
    return 'Pilih amaran yang $name terima dan apa yang mereka boleh lihat. Anda boleh menukarnya bila-bila masa.';
  }

  @override
  String get sharingTheyGet => 'Mereka menerima:';

  @override
  String get sharingEmergencyWhen =>
      'Bila: anda menekan SOS, atau jatuh dikesan dan anda tidak membatalkannya.';

  @override
  String get sharingEmergencyItemAlert =>
      'Amaran segera di telefon mereka, walaupun aplikasi mereka ditutup';

  @override
  String get sharingEmergencyItemLocation =>
      'Lokasi anda pada masa itu, di peta';

  @override
  String get sharingEmergencyItemCall =>
      'Nombor telefon anda, untuk menghubungi anda semula dengan segera';

  @override
  String sharingEmergencyOffNote(String name) {
    return '$name tidak akan diberitahu jika anda memerlukan bantuan. Pastikan ini dihidupkan untuk sekurang-kurangnya seorang ahli keluarga.';
  }

  @override
  String get sharingSafeZoneWhen =>
      'Bila: anda meninggalkan Zon Selamat yang anda tetapkan, contohnya rumah.';

  @override
  String get sharingSafeZoneItemZone =>
      'Zon Selamat yang anda tinggalkan, dan bila';

  @override
  String get sharingSafeZoneItemLocation => 'Lokasi anda, di peta';

  @override
  String get sharingWellbeingWhen =>
      'Bila: dikemas kini sepanjang hari semasa anda menggunakan PulseChat. Mereka juga boleh memuat turun laporan mingguan.';

  @override
  String get sharingItemMood =>
      'Mood anda daripada Sembang Kesejahteraan (bukan apa yang anda taip)';

  @override
  String get sharingItemReminders =>
      'Peringatan dan ubat yang selesai, ditunda atau terlepas';

  @override
  String get sharingItemCheckIn =>
      'Daftar masuk harian anda, dan bila anda kali terakhir menggunakan aplikasi';

  @override
  String get sharingItemActivity =>
      'Langkah, tidur dan makanan (kalori) setiap hari';

  @override
  String get sharingItemScreen => 'Masa skrin dan masa jauh daripada telefon';

  @override
  String get sharingItemHealth =>
      'Bacaan kesihatan: tekanan darah, gula darah, kadar denyutan jantung dan berat badan';

  @override
  String get sharingItemReport =>
      'Carta untuk semua ini, dan laporan PDF mingguan';

  @override
  String get sharingNeverTitle => 'Tidak pernah dikongsi';

  @override
  String get sharingNeverBody =>
      'Mesej anda dengan orang lain, apa yang anda taip kepada Pembantu AI, kenalan dan gambar anda.';

  @override
  String sharingStopAll(String name) {
    return 'Henti berkongsi dengan $name';
  }

  @override
  String get phoneCheckChecking => 'Menyemak PulseChat…';

  @override
  String phoneCheckOnApp(String name, String role) {
    return 'Dalam PulseChat: $name ($role)';
  }

  @override
  String get phoneCheckNotOnApp =>
      'Nombor ini tiada dalam PulseChat. Anda masih boleh menyimpannya dan menelefon, atau menjemput mereka kemudian.';

  @override
  String get phoneCheckUnknown =>
      'Tidak dapat menyemak PulseChat sekarang. Anda masih boleh menyimpan nombor ini.';

  @override
  String phoneCheckUseName(String name) {
    return 'Guna nama “$name”';
  }

  @override
  String get contactUseOtherName => 'Guna nama lain';

  @override
  String get contactAlreadySavedTitle => 'Sudah ada dalam kenalan anda';

  @override
  String contactAlreadySavedBody(String name) {
    return 'Nombor ini sudah disimpan sebagai $name. Buka kenalan itu untuk mengubahnya, atau menjemputnya untuk berhubung.';
  }

  @override
  String get contactOpenExisting => 'Buka kenalan';

  @override
  String get errorUnlikelyPhone => 'Nombor ini nampak tidak sah. Sila semak.';

  @override
  String get errorOwnNumber =>
      'Ini nombor anda sendiri. Masukkan nombor orang yang anda mahu tambah.';

  @override
  String get phoneCheckNotOnAppBlocked =>
      'Nombor ini tiada dalam PulseChat, jadi tidak boleh ditambah. Jemput mereka menyertai dahulu.';

  @override
  String get contactNotOnAppTitle => 'Belum menggunakan PulseChat';

  @override
  String get contactMustBeOnApp =>
      'Hanya pengguna PulseChat boleh ditambah. Minta mereka memasang PulseChat dan mendaftar dengan nombor telefon ini, kemudian tambah semula.';

  @override
  String get contactCheckNeeded =>
      'Tidak dapat menyemak sama ada nombor ini menggunakan PulseChat. Sambung ke internet dan cuba lagi.';

  @override
  String get profileSetPhoto => 'Tetapkan foto';

  @override
  String get profileEditInfo => 'Edit maklumat';

  @override
  String get profileMobile => 'Telefon bimbit';

  @override
  String get profileNoPhone => 'Tambah nombor telefon anda';

  @override
  String get profileCalledBy => 'Panggilan pembantu untuk anda';

  @override
  String get healthAddTitle => 'Tambah ke Kesihatan';

  @override
  String get healthHoursShort => 'j';

  @override
  String get formFixHighlighted =>
      'Sila isi atau betulkan bahagian yang ditanda dahulu.';

  @override
  String get phoneCountrySearch => 'Cari negara atau kod';

  @override
  String get micButton => 'Suara';

  @override
  String get micDictateHint =>
      'Sebut mesej anda: perkataan dipaparkan untuk disemak, kemudian hantar.';

  @override
  String get micVoiceHint => 'Rakam suara anda dan hantar seperti itu.';

  @override
  String get chatKeyboardMode => 'Papan kekunci';

  @override
  String get chatVoiceMode => 'Mod tekan untuk bercakap';

  @override
  String get chatHoldToTalk => 'Tekan dan tahan untuk bercakap';

  @override
  String get chatHoldToTalkHint =>
      'Tahan untuk merakam mesej suara, lepaskan untuk menghantar. Atau ketik sekali untuk merakam, kemudian tekan Hantar.';

  @override
  String get chatReleaseToSend => 'Lepaskan untuk menghantar';

  @override
  String get chatReleaseToCancel => 'Lepaskan untuk membatalkan';

  @override
  String get chatSlideUpToCancel => 'Leret ke atas untuk membatalkan';

  @override
  String get chatMore => 'Lagi';

  @override
  String get healthTipsTitle => 'Tip untuk anda hari ini';

  @override
  String get healthAboutPrompt =>
      'Tambah tinggi anda dalam Profil untuk matlamat yang sesuai';

  @override
  String get healthAboutPrivacy =>
      'Untuk tip, Gemini AI menerima maklumat ini bersama rekod kesihatan anda, tetapi tidak sekali-kali nama anda.';

  @override
  String healthBasedOn(String details) {
    return 'Berdasarkan $details';
  }

  @override
  String healthBasedAge(int age) {
    return '$age tahun';
  }

  @override
  String get healthDetailsTitle => 'Butiran kesihatan saya';

  @override
  String get healthDetailsHint =>
      'Tambah tinggi anda untuk matlamat kesihatan yang sesuai';

  @override
  String get healthDetailsIntro =>
      'Umur, tinggi dan jantina anda membantu tab Kesihatan mencadangkan tip dan matlamat yang sesuai.';

  @override
  String get healthDetailsNoAge => 'Tiada';

  @override
  String get healthDetailsAuto =>
      'Turut digunakan tanpa bertanya: berat daripada bacaan berat terkini, berapa banyak anda bergerak daripada langkah anda, serta penyakit dan alahan daripada kad perubatan anda.';

  @override
  String get healthDetailsSaved => 'Butiran kesihatan disimpan';

  @override
  String get healthGoalsTitle => 'Matlamat dicadangkan untuk anda';

  @override
  String get healthGoalSteps => 'Langkah sehari';

  @override
  String get healthGoalSleep => 'Tidur semalam';

  @override
  String get healthGoalFood => 'Makanan sehari';

  @override
  String healthGoalNow(String value) {
    return 'Kini $value';
  }

  @override
  String get healthGoalsUse => 'Jadikan matlamat saya';

  @override
  String get healthGoalsSet => 'Matlamat anda telah dikemas kini';

  @override
  String get healthGoalsInUse => 'Ini matlamat anda sekarang';

  @override
  String get healthGoalsWhyBasic =>
      'Berdasarkan umur, tinggi, berat dan pergerakan anda, ditingkatkan perlahan-lahan daripada apa yang anda lakukan sekarang. Tanya doktor anda jika tidak pasti.';

  @override
  String get healthAboutAdd => 'Tambah';

  @override
  String get healthAboutEdit => 'Ubah';

  @override
  String get healthAboutHeight => 'Tinggi (cm)';

  @override
  String get healthAboutSex => 'Jantina';

  @override
  String get healthAboutMale => 'Lelaki';

  @override
  String get healthAboutFemale => 'Perempuan';

  @override
  String get healthAboutSave => 'Simpan';

  @override
  String get healthAboutBadHeight =>
      'Masukkan tinggi anda dalam cm, seperti 160';

  @override
  String get healthTipsAiBadge => 'Gemini AI';

  @override
  String get healthTipsLoading => 'Menyediakan tip anda...';

  @override
  String get healthTipsRefresh => 'Tip baharu';

  @override
  String get healthTipsReadAloud => 'Bacakan tip dengan kuat';

  @override
  String get healthTipsNote =>
      'Tip umum daripada AI berdasarkan rekod anda, bukan nasihat perubatan. Tanya doktor anda sebelum memulakan senaman baharu.';

  @override
  String get healthTipsOffline =>
      'Gemini AI tidak dapat dihubungi, jadi ini ialah tip ringkas. Ketik Tip baharu untuk cuba lagi.';

  @override
  String get healthTipsUrgentTitle => 'Sila berehat hari ini';

  @override
  String healthTipsUrgent(String reading, String value) {
    return '$reading anda ($value) sangat tinggi atau sangat rendah. Jangan bersenam hari ini. Duduk, berehat dan hubungi doktor atau keluarga anda sekarang.';
  }

  @override
  String get healthTipCheckTitle => 'Ukur semula nanti';

  @override
  String get healthTipCheckDetail =>
      'Salah satu bacaan anda di luar julat biasa. Berehat, ukur semula nanti dan beritahu keluarga atau doktor anda jika masih sama.';

  @override
  String get healthTipGoalTitle => 'Syabas, langkah anda cukup';

  @override
  String get healthTipGoalDetail =>
      'Anda telah mencapai sasaran langkah. Berehatlah, atau berdiri sambil memegang kerusi dan angkat sebelah kaki selama 10 saat untuk keseimbangan.';

  @override
  String get healthTipWalkTitle => 'Berjalan perlahan sekejap';

  @override
  String get healthTipWalkDetail =>
      'Berjalan perlahan selama 10 minit, contohnya selepas makan, pada waktu pagi atau petang. Berhenti jika berasa pening atau sesak nafas.';

  @override
  String get healthTipStretchTitle => 'Regangan di atas kerusi';

  @override
  String get healthTipStretchDetail =>
      'Duduk di atas kerusi yang kukuh. Luruskan setiap kaki dan putarkan bahu perlahan-lahan, 5 kali setiap satu.';

  @override
  String get healthTipSleepTitle => 'Tidur yang cukup malam ini';

  @override
  String get healthTipSleepDetail =>
      'Anda tidur kurang daripada 6 jam. Tidur pada waktu yang sama setiap malam dan elakkan kopi atau teh selepas makan tengah hari.';

  @override
  String get healthTipFoodTitle => 'Makan pada waktunya';

  @override
  String get healthTipFoodDetail =>
      'Makan tiga kali sehari dengan sedikit sayur, dan pilih minuman yang kurang manis.';

  @override
  String get healthTipWaterTitle => 'Minum air';

  @override
  String get healthTipWaterDetail =>
      'Minum segelas air setiap beberapa jam, lebih banyak pada hari panas, walaupun tidak dahaga.';

  @override
  String get watchTitle => 'Jam tangan pintar';

  @override
  String get watchSync => 'Segerakkan sekarang';

  @override
  String get watchNoData =>
      'Disambung, tetapi belum ada kadar jantung atau oksigen darah. Buka aplikasi jam tangan anda (cth. Mi Fitness) dan segerakkannya, kemudian ketik Segerakkan sekarang. Bacaan baharu mungkin mengambil masa beberapa minit.';

  @override
  String watchFrom(String app, String time) {
    return 'Daripada $app · dikemas kini $time';
  }

  @override
  String watchUpdated(String time) {
    return 'Dikemas kini $time';
  }

  @override
  String get watchHeartRate => 'Denyutan jantung';

  @override
  String watchBpm(String bpm) {
    return '$bpm dsm';
  }

  @override
  String watchMeasuredAt(String time) {
    return 'pada $time';
  }

  @override
  String get watchResting => 'Rehat';

  @override
  String watchRangeToday(String low, String high) {
    return 'Hari ini $low–$high dsm';
  }

  @override
  String get watchOxygen => 'Oksigen darah';

  @override
  String watchPercent(String value) {
    return '$value %';
  }

  @override
  String get watchSleepStages => 'Malam tadi';

  @override
  String get watchStageDeep => 'Nyenyak';

  @override
  String get watchStageLight => 'Ringan';

  @override
  String get watchStageRem => 'REM';

  @override
  String get watchStageAwake => 'Terjaga';

  @override
  String get watchHeartHigh =>
      'Lebih tinggi daripada biasa. Berehat, dan hubungi doktor jika anda berasa tidak sihat.';

  @override
  String get watchHeartLow =>
      'Lebih rendah daripada biasa. Hubungi doktor jika anda berasa pening atau lemah.';

  @override
  String get watchOxygenLow =>
      'Rendah. Duduk tegak, bernafas perlahan, dan hubungi doktor jika kekal di bawah 94 %.';

  @override
  String highHeartRateTitle(int bpm) {
    return 'Denyutan jantung anda sangat tinggi: $bpm dsm';
  }

  @override
  String get highHeartRateBody =>
      'Duduk dan berehat. Keluarga anda telah dimaklumkan. Jika anda sakit dada, pening atau sesak nafas, tekan SOS atau hubungi 999.';

  @override
  String caregiverAlertHighHeartRate(String name, String bpm) {
    return 'Jam tangan $name mengukur denyutan jantung yang sangat tinggi ($bpm)';
  }

  @override
  String lowBloodOxygenTitle(int value) {
    return 'Oksigen darah anda rendah: $value%';
  }

  @override
  String get lowBloodOxygenBody =>
      'Duduk tegak dan bernafas perlahan. Keluarga anda telah dimaklumkan. Jika anda sesak nafas atau keliru, tekan SOS atau hubungi 999.';

  @override
  String caregiverAlertLowOxygen(String name, String value) {
    return 'Jam tangan $name mengukur oksigen darah yang rendah ($value)';
  }

  @override
  String get watchAlertsSwitch =>
      'Maklumkan keluarga tentang bacaan yang membimbangkan';

  @override
  String get watchAlertsSwitchHint =>
      'Denyutan jantung 130 dsm atau lebih, atau oksigen darah 90% atau kurang.';

  @override
  String watchReadingFrom(String time) {
    return 'Daripada jam tangan anda pada $time';
  }

  @override
  String get healthBloodOxygen => 'Oksigen darah';

  @override
  String get askHealthReadingVoice =>
      'Bacaan apa, dan berapa nombornya? Contohnya: tekanan darah saya 130 per 85.';

  @override
  String get askSleepHoursVoice => 'Berapa jam anda tidur?';

  @override
  String get askMessageTextVoice => 'Apakah isi mesej itu?';

  @override
  String readingSavedVoice(String reading, String value) {
    return '$reading anda disimpan: $value.';
  }

  @override
  String sleepSavedVoice(String hours) {
    return '$hours jam tidur malam tadi disimpan.';
  }

  @override
  String get sleepNotSavedVoice =>
      'Saya tidak dapat menyimpan tidur itu. Sila tambahkannya di halaman Kesihatan.';

  @override
  String get openingHealth => 'Membuka halaman kesihatan anda.';

  @override
  String get checkInDoneVoice =>
      'Terima kasih. Keluarga anda tahu anda OK hari ini.';

  @override
  String reminderDoneVoice(String title) {
    return 'Bagus. $title ditandakan selesai.';
  }

  @override
  String get noReminderDueVoice =>
      'Tiada peringatan yang menunggu anda sekarang.';

  @override
  String get emergencyResolvedVoice =>
      'Syukur anda selamat. Kecemasan sudah tamat dan keluarga anda boleh melihatnya.';

  @override
  String messageSentVoice(String names) {
    return 'Mesej dihantar kepada $names.';
  }

  @override
  String get noOneToMessageVoice =>
      'Anda belum dipautkan dengan ahli keluarga, jadi tiada sesiapa untuk dihantar mesej.';

  @override
  String get whoToMessageVoice => 'Kepada siapa saya patut hantar?';

  @override
  String messageRecipientNotFoundVoice(String name) {
    return 'Saya tidak menjumpai $name dalam keluarga anda.';
  }

  @override
  String get messageNotSentVoice =>
      'Mesej tidak dapat dihantar. Sila semak internet dan cuba lagi.';

  @override
  String healthSummarySteps(String steps) {
    return 'Anda telah berjalan $steps langkah hari ini.';
  }

  @override
  String healthSummarySleep(String hours, String minutes) {
    return 'Malam tadi anda tidur $hours jam $minutes minit.';
  }

  @override
  String healthSummaryReading(String reading, String value, String when) {
    return '$reading terakhir anda $value, pada $when.';
  }

  @override
  String healthSummaryWatch(String bpm, String time) {
    return 'Kadar jantung jam tangan anda $bpm pada $time.';
  }

  @override
  String get healthSummaryNothing =>
      'Belum ada rekod kesihatan anda. Anda boleh beritahu saya bacaan, contohnya: tekanan darah saya 130 per 85.';

  @override
  String confirmLogReading(String reading, String value) {
    return 'Simpan $reading anda: $value?';
  }

  @override
  String get confirmLogReadingPlain => 'Simpan bacaan kesihatan anda?';

  @override
  String confirmLogSleep(String hours) {
    return 'Simpan $hours jam tidur malam tadi?';
  }

  @override
  String get confirmLogSleepPlain => 'Simpan tidur anda malam tadi?';

  @override
  String get confirmHealthSummary =>
      'Beritahu anda tentang kesihatan hari ini?';

  @override
  String get confirmOpenHealth => 'Buka halaman kesihatan anda?';

  @override
  String get confirmCheckIn => 'Daftar masuk bahawa anda OK hari ini?';

  @override
  String get confirmReminderDone => 'Tandakan peringatan anda sebagai selesai?';

  @override
  String get confirmDailyPlan => 'Baca rancangan anda hari ini?';

  @override
  String get confirmCancelEmergency =>
      'Batalkan kecemasan kerana anda selamat?';

  @override
  String confirmSendMessage(String text) {
    return 'Hantar \"$text\" kepada keluarga anda?';
  }

  @override
  String confirmSendMessageTo(String text, String name) {
    return 'Hantar \"$text\" kepada $name?';
  }

  @override
  String get confirmSendMessagePlain => 'Hantar mesej kepada keluarga anda?';

  @override
  String get hcAllowReadings =>
      'Langkah dan tidur telah disambung. Benarkan juga kadar jantung dan oksigen darah untuk melihatnya di sini dan memaklumkan keluarga tentang bacaan yang membimbangkan.';

  @override
  String get callSwitchingToPhone =>
      'Tidak dijawab. Memanggil melalui telefon sekarang…';

  @override
  String get appointmentGoingButton => 'OK, saya pergi';

  @override
  String appointmentLaterButton(int minutes) {
    return 'Ingatkan dalam $minutes minit';
  }

  @override
  String callPhoneFailed(String number) {
    return 'Aplikasi telefon tidak dibuka. Sila hubungi $number.';
  }

  @override
  String get callPhoneTryAgain => 'Cuba lagi';

  @override
  String get callSwitchFailed =>
      'Tidak dapat menukar. Sila semak internet dan cuba lagi.';

  @override
  String get checkAnswerSending => 'Menghantar jawapan anda…';

  @override
  String get checkAnswerFailed =>
      'Jawapan anda tidak dihantar. Sila semak internet dan cuba lagi.';

  @override
  String get checkAnswerRetry => 'Hantar semula';

  @override
  String get outingWaitingForLocation =>
      'Mencari lokasi anda untuk dikongsi dengan keluarga…';

  @override
  String stepsFromEarlierSync(String time) {
    return 'Daripada kemas kini terakhir pada $time (tidak dapat dikemas kini sekarang)';
  }

  @override
  String reminderLate(String time) {
    return 'Lewat $time';
  }

  @override
  String hoursLabel(int hours) {
    return '$hours j';
  }
}
