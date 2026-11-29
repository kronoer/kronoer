// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get welcomeTitle => 'Ruang rahasiamu untuk bercerita';

  @override
  String get welcomeMessage => 'Tanpa akun, tanpa password.';

  @override
  String get welcomeEncrypted => 'Setiap Entry terenkripsi di perangkat ini';

  @override
  String get welcomeStart => 'Yuk, mulai cerita';

  @override
  String get welcomeHaveArchive => 'Punya arsip?';

  @override
  String get welcomeImport => 'Impor';

  @override
  String get firstBookName => 'Buku Saya';

  @override
  String get settings => 'Pengaturan';

  @override
  String get tabBooks => 'Book';

  @override
  String get timeline => 'Linimasa';

  @override
  String get timelineEmptyTitle => 'Belum ada Entry';

  @override
  String get timelineEmptyMessage =>
      'Tulis Entry pertama di sebuah Book. Entry dari semua Book akan muncul di sini, di bawah harinya.';

  @override
  String get timelineToday => 'Hari ini';

  @override
  String get timelineYesterday => 'Kemarin';

  @override
  String get timelineAllYears => 'Semua tahun';

  @override
  String timelineStripNoEntry(String date) {
    return '$date, tidak ada Entry';
  }

  @override
  String get settingsSecurity => 'Keamanan & privasi';

  @override
  String get settingsSecurityHint =>
      'Kunci aplikasi, kunci lagi, pratinjau tautan';

  @override
  String get linkPreviews => 'Pratinjau tautan';

  @override
  String get linkPreviewsHint =>
      'Judul dan gambar dari tautan pertama, diambil langsung oleh ponsel';

  @override
  String get removeLinkCard => 'Hapus pratinjau tautan';

  @override
  String get openLinkCardHint => 'Buka di browser';

  @override
  String get linkNoBrowser => 'Tidak ada browser untuk membuka tautan';

  @override
  String get appLock => 'Kunci aplikasi';

  @override
  String get appLockHint => 'Sidik jari atau kunci layar perangkat';

  @override
  String get appLockScreenshots =>
      'Di versi Android ini, screenshot Kronoer juga diblokir selama kunci aktif';

  @override
  String get appLockNoScreenLock =>
      'Pasang kunci layar di HP ini dulu untuk memakai Kunci aplikasi';

  @override
  String get lockAgain => 'Kunci lagi';

  @override
  String get lockAgainNote =>
      'Saat Kronoer di latar belakang lebih lama dari ini, sidik jari atau kunci layar diminta lagi.';

  @override
  String get lockAgainImmediately => 'Segera';

  @override
  String get lockAgainImmediatelyHint => 'Setiap kali keluar dari Kronoer';

  @override
  String lockAgainAfter(int minutes) {
    return 'Setelah $minutes menit';
  }

  @override
  String lockAgainHint(int minutes) {
    return 'Setelah $minutes menit di latar belakang';
  }

  @override
  String get lockedTitle => 'Kronoer terkunci';

  @override
  String get lockedMessage =>
      'Buka dengan sidik jari atau kunci layar perangkat.';

  @override
  String get unlock => 'Buka kunci';

  @override
  String get unlockPrompt => 'Buka Kronoer';

  @override
  String get turnOnAppLockPrompt => 'Nyalakan Kunci aplikasi';

  @override
  String get turnOffAppLockPrompt => 'Matikan Kunci aplikasi';

  @override
  String get appLockTurnedOffTitle => 'Kunci aplikasi dimatikan';

  @override
  String get appLockTurnedOffMessage =>
      'HP ini tidak lagi punya kunci layar, jadi Kronoer tidak bisa dikunci. Pasang kunci layar, lalu nyalakan lagi di Pengaturan.';

  @override
  String get appLockSuggestionTitle => 'Kunci Kronoer pakai sidik jari?';

  @override
  String get appLockSuggestionMessage =>
      'Aplikasi terkunci saat dibuka. Bisa diubah kapan saja di Pengaturan.';

  @override
  String get appLockSuggestionLater => 'Nanti';

  @override
  String get appLockSuggestionTurnOn => 'Aktifkan';

  @override
  String exportReminderTitle(int days) {
    return 'Sudah $days hari belum ekspor';
  }

  @override
  String exportReminderText(int count) {
    return 'Ada $count Entry baru sejak ekspor terakhir. Simpan salinan supaya tidak hilang kalau HP rusak atau hilang.';
  }

  @override
  String get exportReminderNeverTitle => 'Belum pernah ekspor';

  @override
  String exportReminderNeverText(int days) {
    return 'Sudah $days hari sejak Entry pertamamu. Simpan salinan supaya tidak hilang kalau HP rusak atau hilang.';
  }

  @override
  String get exportReminderLater => 'Nanti';

  @override
  String get exportReminderExport => 'Ekspor';

  @override
  String updateTitle(String name) {
    return '$name tersedia';
  }

  @override
  String get updateText =>
      'Unduh dari GitHub, lalu pasang di atas yang sekarang. Tulisanmu tetap ada.';

  @override
  String get updateLater => 'Nanti';

  @override
  String get updateDownload => 'Unduh';

  @override
  String get updateNoBrowser => 'Tidak ada browser untuk membuka GitHub';

  @override
  String get lockBook => 'Kunci Book';

  @override
  String get lockBookOff => 'Sembunyikan dari daftar Book';

  @override
  String get lockBookOn =>
      'Tersembunyi dari daftar Book, dibuka dengan sidik jari atau kunci layar';

  @override
  String get lockBookNoScreenLock =>
      'Pasang kunci layar di HP ini dulu untuk mengunci Book';

  @override
  String get lockBooks => 'Kunci';

  @override
  String get lockBookPrompt => 'Kunci Book';

  @override
  String get unlockBookPrompt => 'Buka kunci Book';

  @override
  String booksLocked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Book dikunci',
      one: 'Book dikunci',
    );
    return '$_temp0';
  }

  @override
  String get noScreenLockTitle => 'Pasang kunci layar dulu';

  @override
  String get noScreenLockMessage =>
      'Book terkunci dibuka dengan sidik jari atau kunci layar HP ini, dan HP ini belum punya kunci layar.';

  @override
  String get lockedBooks => 'Book terkunci';

  @override
  String get openLockedBooksPrompt => 'Buka Book terkunci';

  @override
  String get lockedBooksEmptyTitle => 'Tidak ada Book terkunci';

  @override
  String get lockedBooksEmptyMessage =>
      'Kunci Book dari Info Book atau dari daftar Book.';

  @override
  String trashLockedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count item dari Book terkunci',
    );
    return '$_temp0';
  }

  @override
  String get ok => 'Oke';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Ikuti sistem';

  @override
  String get themeLight => 'Terang';

  @override
  String get themeDark => 'Gelap';

  @override
  String get language => 'Bahasa';

  @override
  String get languageDevice => 'Ikuti perangkat';

  @override
  String get languageNameIndonesian => 'Bahasa Indonesia';

  @override
  String get languageNameEnglish => 'Inggris';

  @override
  String get settingsNotifications => 'Notifikasi';

  @override
  String get settingsNotificationsHint => 'Pengingat menulis, jam, nada, getar';

  @override
  String get writingReminder => 'Pengingat menulis';

  @override
  String get reminderShow => 'Tampilkan';

  @override
  String get reminderShowHint => 'Setiap hari, untuk mulai menulis';

  @override
  String get reminderTime => 'Jam';

  @override
  String reminderTimeHint(String time) {
    return '$time · bisa terlambat beberapa menit';
  }

  @override
  String get reminderTimeTitle => 'Jam pengingat';

  @override
  String get skipIfWritten => 'Lewati kalau sudah menulis';

  @override
  String get skipIfWrittenHint =>
      'Tidak muncul di hari kamu sudah menulis Entry';

  @override
  String get reminderSound => 'Nada';

  @override
  String get reminderVibration => 'Getar';

  @override
  String get reminderHighPriority => 'Prioritas tinggi';

  @override
  String get reminderHighPriorityHint => 'Muncul di bagian atas layar';

  @override
  String get soundDeviceDefault => 'Bawaan perangkat';

  @override
  String get soundSilent => 'Senyap';

  @override
  String get vibrationDefault => 'Bawaan';

  @override
  String get vibrationDefaultHint => 'Pola getar perangkat';

  @override
  String get vibrationShort => 'Pendek';

  @override
  String get vibrationLong => 'Panjang';

  @override
  String get vibrationOff => 'Mati';

  @override
  String get vibrationOn => 'Aktif';

  @override
  String get notificationsBlocked =>
      'Izinkan notifikasi Kronoer di pengaturan perangkat';

  @override
  String get openDeviceSettings => 'Buka pengaturan';

  @override
  String get reminderNotificationText => 'Apa yang terjadi hari ini?';

  @override
  String get settingsData => 'Data';

  @override
  String get settingsDataHint => 'Penyimpanan, ekspor, impor, Sampah';

  @override
  String get storage => 'Penyimpanan';

  @override
  String get storageHint => 'Isi Kronoer di HP ini';

  @override
  String get storagePhotos => 'Foto';

  @override
  String get storageWriting => 'Tulisan';

  @override
  String get storageTrash => 'Di Sampah';

  @override
  String storageLabel(
    String total,
    String photos,
    String writing,
    String trash,
  ) {
    return 'Penyimpanan: $total, foto $photos, tulisan $writing, di Sampah $trash';
  }

  @override
  String get export => 'Ekspor';

  @override
  String get exportHint => 'Semua Book dalam satu arsip';

  @override
  String get import => 'Impor';

  @override
  String get importHint => 'Gabungkan dari arsip ekspor';

  @override
  String exportLast(String date) {
    return 'Semua Book · terakhir $date';
  }

  @override
  String get exportLastToday => 'Semua Book · terakhir hari ini';

  @override
  String get exportNoEntries => 'Belum ada Entry';

  @override
  String get exportTitle => 'Ekspor Data';

  @override
  String get exportWarning =>
      'Arsip yang akan dibuat tidak terenkripsi. Siapa pun yang memegang filenya nanti bisa membaca semua Entry kamu, jadi simpan di tempat yang hanya bisa kamu buka.';

  @override
  String get exportPick => 'Pilih lokasi';

  @override
  String get exportPrompt => 'Ekspor semua Book';

  @override
  String get exporting => 'Mengekspor…';

  @override
  String exportProgress(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$doneString dari $totalString item';
  }

  @override
  String exportPercent(int percent) {
    return '$percent%';
  }

  @override
  String get exportKeepOpen =>
      'Biarkan Kronoer tetap terbuka sampai selesai. Layar tidak akan mati.';

  @override
  String get exportFailed => 'Ekspor gagal';

  @override
  String get exportStorageFull =>
      'Lokasi yang dipilih tidak punya cukup ruang. File yang belum selesai sudah dihapus.';

  @override
  String get exportWriteFailed =>
      'Arsip tidak bisa ditulis ke lokasi yang dipilih. File yang belum selesai sudah dihapus.';

  @override
  String get exportStoreFailed =>
      'Kronoer tidak bisa membaca semua yang dibutuhkan arsip. File yang belum selesai sudah dihapus.';

  @override
  String get tryAgain => 'Coba lagi';

  @override
  String archiveSaved(String name) {
    return 'Arsip tersimpan: $name';
  }

  @override
  String get importTitle => 'Impor dari arsip';

  @override
  String get importText =>
      'Pilih file arsip hasil ekspor Kronoer. Entry yang sudah ada akan dilewati, jadi tidak ada yang ditimpa.';

  @override
  String get importPick => 'Pilih file';

  @override
  String get importing => 'Mengimpor…';

  @override
  String get importChecking => 'Memeriksa arsip';

  @override
  String get importChecked => 'Arsip diperiksa';

  @override
  String importContents(String books, String entries, String photos) {
    return '$books, $entries, $photos';
  }

  @override
  String get importAdding => 'Menambahkan yang belum ada';

  @override
  String importNew(String items) {
    return '$items baru';
  }

  @override
  String importProgress(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$doneString dari $totalString Entry';
  }

  @override
  String get importKeepOpen =>
      'Belum ada yang berubah sampai impor selesai. Batal tidak meninggalkan apa pun.';

  @override
  String importBooks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString Book';
  }

  @override
  String importEntries(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString Entry';
  }

  @override
  String importPhotos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString foto';
  }

  @override
  String importAnd(String first, String second) {
    return '$first dan $second';
  }

  @override
  String get importDone => 'Impor selesai';

  @override
  String importAdded(String items) {
    return '$items ditambahkan.';
  }

  @override
  String importSkipped(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString Entry sudah ada, jadi dilewati.';
  }

  @override
  String get importNothingOverwritten => 'Tidak ada yang ditimpa.';

  @override
  String get importNewBook => 'Book baru';

  @override
  String importExisting(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString sudah ada';
  }

  @override
  String get importLockedBooks => 'Book terkunci';

  @override
  String get importNamesHidden => 'Namanya tidak ditampilkan';

  @override
  String get importInTrash => 'Ada di Sampah. Pulihkan dulu, lalu impor lagi.';

  @override
  String importAddedCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+$countString';
  }

  @override
  String importTrashSkipped(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString dilewati';
  }

  @override
  String get importSeeResult => 'Lihat hasilnya';

  @override
  String get importAllThere => 'Semua sudah ada';

  @override
  String importAllThereText(String items) {
    return 'Semua $items di arsip ini sudah ada di HP ini. Tidak ada yang ditambahkan atau diubah.';
  }

  @override
  String get importFailed => 'Arsip tidak bisa diimpor';

  @override
  String get importDamaged => 'File ini rusak atau bukan arsip Kronoer.';

  @override
  String get importImage =>
      'Ada foto di arsip ini yang tidak bisa dibuka, jadi arsipnya tidak lengkap.';

  @override
  String get importNewer =>
      'Arsip ini dibuat oleh Kronoer versi yang lebih baru. Perbarui Kronoer dulu, lalu impor lagi.';

  @override
  String get importStoreFailed =>
      'Ada yang gagal saat menambahkannya. Coba lagi.';

  @override
  String get importNothingAdded =>
      'Tidak ada yang ditambahkan. Isi HP ini tetap seperti sebelumnya.';

  @override
  String get importPickAnother => 'Pilih file lain';

  @override
  String get settingsAbout => 'Tentang';

  @override
  String get aboutKronoer => 'Tentang Kronoer';

  @override
  String get aboutHint => 'Versi, lisensi';

  @override
  String get updateCheck => 'Cek versi baru';

  @override
  String get updateCheckHint => 'Sekali sehari, ke GitHub';

  @override
  String version(String version, String build) {
    return 'Versi $version ($build)';
  }

  @override
  String get privacyNote => 'Data kamu hanya ada di perangkat ini';

  @override
  String get openSourceText =>
      'Kronoer adalah aplikasi open source dengan lisensi AGPL-3.0.';

  @override
  String get licenses => 'Lisensi open source';

  @override
  String get newBook => 'Book baru';

  @override
  String get bookListEmptyTitle => 'Belum ada Book';

  @override
  String get bookListEmptyMessage =>
      'Bikin Book pertamamu, lalu mulai bercerita.';

  @override
  String get yesterday => 'Kemarin';

  @override
  String bookCardImages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foto',
      one: 'Foto',
    );
    return '$_temp0';
  }

  @override
  String get bookCardNoEntries => 'Belum ada Entry';

  @override
  String get bookName => 'Nama Book';

  @override
  String get bookNameRequired => 'Isi nama Book dulu.';

  @override
  String get createBook => 'Buat Book';

  @override
  String get bookMenu => 'Menu Book';

  @override
  String get bookInfo => 'Info Book';

  @override
  String get renameBook => 'Ubah nama';

  @override
  String get renameBookTitle => 'Ubah nama Book';

  @override
  String get saveBookName => 'Simpan nama';

  @override
  String get editBookDescription => 'Ubah deskripsi';

  @override
  String get addBookDescription => 'Tambah deskripsi';

  @override
  String get bookDescription => 'Deskripsi';

  @override
  String get saveBookDescription => 'Simpan deskripsi';

  @override
  String get showMoreDescription => 'Selengkapnya';

  @override
  String get addCover => 'Tambah sampul';

  @override
  String get openCover => 'Sampul, buka layar penuh';

  @override
  String get changeCover => 'Ubah sampul';

  @override
  String get removeCover => 'Hapus sampul';

  @override
  String get coverCropFrame =>
      'Bingkai sampul. Geser dan cubit foto untuk mengatur.';

  @override
  String get coverCropHint => 'Geser dan cubit untuk mengatur';

  @override
  String coverOf(String name) {
    return 'Sampul $name';
  }

  @override
  String get deleteBook => 'Hapus Book';

  @override
  String get deleteBookTitle => 'Hapus Book?';

  @override
  String deleteBookMessage(String name, int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '“$name” dan $count Entry di dalamnya akan disimpan di Sampah selama $days hari, lalu hilang selamanya.',
      zero:
          '“$name” akan disimpan di Sampah selama $days hari, lalu hilang selamanya.',
    );
    return '$_temp0';
  }

  @override
  String get deleteBookConfirm => 'Ya, hapus';

  @override
  String get cancel => 'Batal';

  @override
  String get writeEntry => 'Tulis Entry';

  @override
  String get bookEmptyTitle => 'Belum ada Entry';

  @override
  String get bookEmptyMessage => 'Tulis Entry pertama di Book ini.';

  @override
  String get storageErrorTitle => 'Kronoer tidak bisa dibuka';

  @override
  String get storageErrorMessage =>
      'Book dan Entry-mu masih tersimpan di perangkat ini, tidak ada yang dihapus. Coba tutup lalu buka lagi Kronoer.';

  @override
  String get editEntry => 'Ubah Entry';

  @override
  String get entryMenu => 'Menu Entry';

  @override
  String get deleteEntry => 'Hapus Entry';

  @override
  String get undo => 'Urungkan';

  @override
  String get close => 'Tutup';

  @override
  String imagePosition(int index, int count) {
    return '$index / $count';
  }

  @override
  String get done => 'Selesai';

  @override
  String get saved => 'Tersimpan';

  @override
  String get firstEntryPlaceholder =>
      'Tulis apa saja. Hanya kamu yang bisa membacanya.';

  @override
  String get entryPlaceholder => 'Mulai menulis…';

  @override
  String get entryDateQuestion => 'Kapan ini terjadi?';

  @override
  String timeTakenOffer(String dateTime) {
    return 'Foto diambil $dateTime';
  }

  @override
  String get timeTakenQuestion => 'Pakai sebagai tanggal Entry ini?';

  @override
  String get timeTakenDismiss => 'Abaikan';

  @override
  String get timeTakenUse => 'Pakai';

  @override
  String get addPhoto => 'Selipkan foto';

  @override
  String imageCount(int count, int max) {
    return '$count/$max';
  }

  @override
  String editorWordCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString kata',
    );
    return '$_temp0';
  }

  @override
  String get removeImage => 'Hapus foto';

  @override
  String get gallery => 'Galeri';

  @override
  String get camera => 'Kamera';

  @override
  String imageLimit(int max) {
    return 'Satu Entry bisa memuat paling banyak $max foto.';
  }

  @override
  String get imageNotAdded => 'Foto ini tidak bisa ditambahkan.';

  @override
  String get entryNotSaved =>
      'Entry ini belum bisa disimpan. Tulisanmu masih di sini.';

  @override
  String get entryNotOpened => 'Entry ini tidak bisa dibuka.';

  @override
  String get imagePreparing => 'Menyiapkan foto';

  @override
  String get imageUnreadable => 'Foto tidak bisa dibuka';

  @override
  String openImage(int index, int count) {
    return 'Foto $index dari $count, buka layar penuh';
  }

  @override
  String get searchAllBooks => 'Cari di semua Book';

  @override
  String searchInBook(String name) {
    return 'Cari di $name';
  }

  @override
  String get searchStartAll => 'Cari kata di semua Entry.';

  @override
  String searchStartBook(String name) {
    return 'Cari kata di Entry $name.';
  }

  @override
  String get searchClear => 'Hapus pencarian';

  @override
  String entryCount(int count) {
    return '$count Entry';
  }

  @override
  String bookCount(int count) {
    return '$count Book';
  }

  @override
  String searchFoundAll(String entries, String books) {
    return '$entries di $books';
  }

  @override
  String searchFoundBook(String entries, String name) {
    return '$entries di $name';
  }

  @override
  String searchMore(int count) {
    return 'Lihat $count Entry lainnya';
  }

  @override
  String searchNoneAll(String query) {
    return 'Tidak ada Entry yang cocok dengan “$query”';
  }

  @override
  String get searchNoneHint => 'Coba kata lain, atau awal katanya saja.';

  @override
  String searchNoneHintExample(String start) {
    return 'Coba kata lain, atau awal katanya saja, misalnya “$start”.';
  }

  @override
  String searchNoneBook(String query, String name) {
    return '“$query” tidak ada di $name';
  }

  @override
  String get searchNoneBookHint => 'Mungkin Entry-nya ada di Book lain.';

  @override
  String get styleBold => 'Tebal';

  @override
  String get styleItalic => 'Miring';

  @override
  String get styleStrikethrough => 'Coret';

  @override
  String get styleMonospace => 'Mono';

  @override
  String get styleCode => 'Kode';

  @override
  String get styleBulletedList => 'Daftar poin';

  @override
  String get styleNumberedList => 'Daftar bernomor';

  @override
  String get styleQuote => 'Kutipan';

  @override
  String get moreOptions => 'Opsi lainnya';

  @override
  String get search => 'Cari';

  @override
  String get sortEntries => 'Urutkan';

  @override
  String get newestFirst => 'Terbaru dulu';

  @override
  String get oldestFirst => 'Terlama dulu';

  @override
  String booksSelected(int count) {
    return '$count dipilih';
  }

  @override
  String get pinBooks => 'Sematkan';

  @override
  String get unpinBooks => 'Lepas sematan';

  @override
  String get deleteBooks => 'Hapus';

  @override
  String get pinnedBook => 'Disematkan';

  @override
  String tooManyPinnedBooks(int max) {
    return 'Maksimal $max Book yang disematkan';
  }

  @override
  String deleteBooksTitle(int count) {
    return 'Hapus $count Book?';
  }

  @override
  String deleteBooksMessage(int books, int entries, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      entries,
      locale: localeName,
      other:
          '$books Book dan $entries Entry di dalamnya akan disimpan di Sampah selama $days hari, lalu hilang selamanya.',
      zero:
          '$books Book akan disimpan di Sampah selama $days hari, lalu hilang selamanya.',
    );
    return '$_temp0';
  }

  @override
  String entriesSelected(int count) {
    return '$count dipilih';
  }

  @override
  String get moveEntries => 'Pindahkan';

  @override
  String get deleteEntries => 'Hapus';

  @override
  String get moveTo => 'Pindahkan ke';

  @override
  String get saveTo => 'Simpan ke';

  @override
  String get thisBook => 'Book ini';

  @override
  String get moveToAnotherBook => 'Pindahkan ke Book lain';

  @override
  String entriesMoved(int count, String book) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Entry dipindahkan ke $book',
      one: 'Entry dipindahkan ke $book',
    );
    return '$_temp0';
  }

  @override
  String get copyEntries => 'Salin';

  @override
  String get copyEntryText => 'Salin teks';

  @override
  String copiedEntryDate(String date, String time) {
    return '$date pukul $time';
  }

  @override
  String textCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Teks $count Entry disalin',
      one: 'Teks disalin',
    );
    return '$_temp0';
  }

  @override
  String get copyTooLong =>
      'Teksnya terlalu panjang untuk disalin. Pilih lebih sedikit Entry.';

  @override
  String get copyTooLongEntry => 'Teksnya terlalu panjang untuk disalin.';

  @override
  String insightEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Entry',
    );
    return '$_temp0';
  }

  @override
  String insightWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'kata',
    );
    return '$_temp0';
  }

  @override
  String insightPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'foto',
    );
    return '$_temp0';
  }

  @override
  String get showInTimeline => 'Tampilkan di Linimasa';

  @override
  String get showInTimelineOn => 'Entry Book ini muncul di Linimasa';

  @override
  String get showInTimelineOff => 'Entry Book ini tidak muncul di Linimasa';

  @override
  String get booksInTimeline => 'Book di Linimasa';

  @override
  String get timelineNoBooksShown =>
      'Tidak ada Book yang ditampilkan di Linimasa';

  @override
  String get starEntries => 'Beri bintang';

  @override
  String get unstarEntries => 'Hapus bintang';

  @override
  String get starEntry => 'Beri bintang';

  @override
  String get unstarEntry => 'Hapus bintang';

  @override
  String get starredEntry => 'Berbintang';

  @override
  String get starredEntries => 'Entry berbintang';

  @override
  String get starredEntriesEmpty => 'Belum ada Entry berbintang';

  @override
  String starsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bintang $count Entry dihapus',
      one: 'Bintang Entry dihapus',
    );
    return '$_temp0';
  }

  @override
  String entriesTrashed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Entry dipindahkan ke Sampah',
      one: 'Entry dipindahkan ke Sampah',
    );
    return '$_temp0';
  }

  @override
  String booksTrashed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Book dipindahkan ke Sampah',
      one: 'Book dipindahkan ke Sampah',
    );
    return '$_temp0';
  }

  @override
  String get trash => 'Sampah';

  @override
  String trashSummary(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count item · disimpan $days hari',
      zero: 'Kosong · disimpan $days hari',
    );
    return '$_temp0';
  }

  @override
  String get trashBooksAndEntries => 'Book dan Entry';

  @override
  String trashItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count item',
      zero: 'Kosong',
    );
    return '$_temp0';
  }

  @override
  String trashHint(int days) {
    return 'Book dan Entry yang dihapus disimpan di sini selama $days hari, lalu hilang selamanya.';
  }

  @override
  String get trashHubHint =>
      'Book dan Entry yang dihapus disimpan di sini, lalu hilang selamanya setelah waktu ini.';

  @override
  String get trashKeepFor => 'Simpan selama';

  @override
  String get trashKeepForHint =>
      'Setelah itu, Book dan Entry di Sampah hilang selamanya.';

  @override
  String trashDaysChoice(int days) {
    return '$days hari';
  }

  @override
  String shortenTrashTitle(int days) {
    return 'Simpan $days hari saja?';
  }

  @override
  String shortenTrashMessage(int count, int days) {
    return '$count item yang dihapus lebih dari $days hari lalu akan langsung hilang selamanya. Ini tidak bisa dibatalkan.';
  }

  @override
  String get shortenTrashConfirm => 'Ya, ubah';

  @override
  String get trashEmpty => 'Sampah kosong';

  @override
  String get trashMenu => 'Opsi lainnya';

  @override
  String get emptyTrash => 'Kosongkan Sampah';

  @override
  String get emptyTrashTitle => 'Kosongkan Sampah?';

  @override
  String emptyTrashMessage(int count) {
    return '$count item di Sampah akan hilang selamanya. Ini tidak bisa dibatalkan.';
  }

  @override
  String get emptyTrashConfirm => 'Kosongkan';

  @override
  String trashDaysLeft(int days) {
    return 'Tersisa $days hari';
  }

  @override
  String trashBookCount(int count) {
    return 'Book · $count Entry';
  }

  @override
  String get restore => 'Pulihkan';

  @override
  String get deleteForever => 'Hapus permanen';

  @override
  String get deleteForeverTitle => 'Hapus permanen?';

  @override
  String get deleteForeverEntry =>
      'Entry ini dan fotonya akan hilang selamanya. Ini tidak bisa dibatalkan.';

  @override
  String deleteForeverBook(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '“$name” dan $count Entry-nya akan hilang selamanya. Ini tidak bisa dibatalkan.',
      zero: '“$name” akan hilang selamanya. Ini tidak bisa dibatalkan.',
    );
    return '$_temp0';
  }

  @override
  String deleteForeverItems(int count) {
    return '$count item ini akan hilang selamanya. Ini tidak bisa dibatalkan.';
  }

  @override
  String get deleteForeverConfirm => 'Hapus';

  @override
  String trashEntryBanner(int days) {
    return 'Di Sampah · tersisa $days hari';
  }

  @override
  String trashBookBanner(int days) {
    return 'Di Sampah · tersisa $days hari. Pulihkan untuk membaca Entry-nya.';
  }

  @override
  String get trashBookTitle => 'Book di Sampah';

  @override
  String trashBookCounts(int entries, int images) {
    return '$entries Entry · $images foto';
  }

  @override
  String itemsSelected(int count) {
    return '$count dipilih';
  }

  @override
  String get restoreTo => 'Pulihkan ke';

  @override
  String restoreToHint(int count, String book) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Book $count Entry ini, $book, juga ada di Sampah.',
      one: 'Book Entry ini, $book, juga ada di Sampah.',
    );
    return '$_temp0';
  }

  @override
  String restoreToHintBooks(int count) {
    return 'Book $count Entry ini juga ada di Sampah.';
  }

  @override
  String get restoreWithBook => 'Pulihkan Book ini juga, beserta Entry-nya';

  @override
  String get restoreWithBooksTitle => 'Book masing-masing';

  @override
  String get restoreWithBooks => 'Pulihkan Book-nya juga, beserta Entry-nya';

  @override
  String get otherBooks => 'Book lain';

  @override
  String entriesRestored(int count, String book) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Entry dipulihkan ke $book',
      one: 'Entry dipulihkan ke $book',
    );
    return '$_temp0';
  }

  @override
  String bookRestored(String name) {
    return '“$name” dipulihkan';
  }

  @override
  String itemsRestored(int count) {
    return '$count item dipulihkan';
  }
}
