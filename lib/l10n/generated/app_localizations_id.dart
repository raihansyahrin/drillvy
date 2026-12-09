// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'Drillvy';

  @override
  String get tabOffline => 'Offline';

  @override
  String get tabOnline => 'Online';

  @override
  String get newActivity => 'Aktivitas baru';

  @override
  String get fieldDate => 'Tanggal';

  @override
  String get fieldHoleId => 'ID Lubang';

  @override
  String get fieldStatus => 'Status';

  @override
  String get statusComplete => 'Selesai';

  @override
  String get statusNotComplete => 'Belum Selesai';

  @override
  String get accelerometer => 'Akselerometer';

  @override
  String get gyroscope => 'Giroskop';

  @override
  String get takePicture => 'Ambil foto';

  @override
  String get camera => 'Kamera';

  @override
  String get gallery => 'Galeri';

  @override
  String get saveAsDraft => 'Simpan draf';

  @override
  String get submit => 'Kirim';

  @override
  String xyz(String x, String y, String z, String unit) {
    return 'x $x  y $y  z $z $unit';
  }

  @override
  String tiltApprox(String pitch, String roll) {
    return 'Pitch $pitch° · Roll $roll° (perkiraan, bukan alat survei)';
  }

  @override
  String get holdStill =>
      'Ponsel bergerak. Ambil ulang agar nilai lebih stabil.';

  @override
  String get sensorUnavailable => 'Sensor ini tidak tersedia di perangkat ini.';

  @override
  String get photoTooLarge =>
      'Ukuran foto gagal dikecilkan di bawah 100 KB. Coba foto lain.';

  @override
  String get photoPermissionDenied =>
      'Izinkan akses kamera atau foto di Pengaturan.';

  @override
  String get required => 'Wajib diisi';

  @override
  String savedOnDevice(String time) {
    return 'Tersimpan $time';
  }

  @override
  String get offlineNotice => 'Draf tersimpan lokal di perangkat ini.';

  @override
  String get emptyOffline =>
      'Belum ada draf. Ketuk + untuk mencatat aktivitas.';

  @override
  String get emptyOnline => 'Belum ada aktivitas terkirim.';

  @override
  String get loadSamples => 'Isi data contoh';

  @override
  String get deleteDraft => 'Hapus draf';

  @override
  String get deleted => 'Draf dihapus';

  @override
  String get undo => 'Urungkan';

  @override
  String get duplicateTitle => 'Aktivitas serupa sudah ada';

  @override
  String duplicateBody(String holeId, String date) {
    return '$holeId pada $date sudah ada.';
  }

  @override
  String get openExisting => 'Buka yang ada';

  @override
  String get saveAnyway => 'Tetap simpan';

  @override
  String get discardTitle => 'Simpan perubahan?';

  @override
  String get discard => 'Buang';

  @override
  String get keepEditing => 'Lanjut mengisi';

  @override
  String get settings => 'Pengaturan';

  @override
  String get navHome => 'Beranda';

  @override
  String get language => 'Bahasa';

  @override
  String get theme => 'Tema';

  @override
  String get system => 'Sistem';

  @override
  String get light => 'Terang';

  @override
  String get dark => 'Gelap';

  @override
  String get replayGuide => 'Tampilkan panduan lagi';

  @override
  String get coachTabs =>
      'Pindah antara draf Offline dan aktivitas terkirim Online.';

  @override
  String get coachFab => 'Ketuk + untuk mencatat aktivitas pengeboran baru.';

  @override
  String get coachSettings =>
      'Buka Pengaturan untuk mengubah bahasa, tema, atau memutar ulang panduan.';

  @override
  String get coachSensor =>
      'Ketuk untuk mengambil pembacaan akselerometer dan giroskop.';

  @override
  String get coachActions =>
      'Simpan sebagai draf kapan saja, atau kirim jika semua kolom lengkap.';

  @override
  String get readOnlySubmitted => 'Data yang sudah dikirim tidak dapat diubah.';

  @override
  String get chooseLanguage => 'Pilih bahasa';

  @override
  String get welcomePrivacy => 'Data tersimpan hanya di HP ini, tanpa akun.';

  @override
  String get continueLabel => 'Lanjut';

  @override
  String get cameraRationale =>
      'Kamera mengambil foto lubang bor sebagai bukti aktivitas. Foto tetap tersimpan di HP ini.';

  @override
  String get cameraBlocked =>
      'Akses kamera mati. Aktifkan di Pengaturan untuk mengambil foto.';

  @override
  String get openSettings => 'Buka Pengaturan';

  @override
  String get errorGeneric => 'Terjadi kesalahan. Coba lagi.';

  @override
  String get retry => 'Coba lagi';

  @override
  String get noErrorLogs => 'Belum ada kesalahan';

  @override
  String get activitiesTitle => 'Aktivitas';

  @override
  String get badgeDraft => 'Draf';

  @override
  String get badgeSubmitted => 'Terkirim';

  @override
  String fieldsCompleteCount(int count) {
    return '$count/6 lengkap';
  }

  @override
  String get captureData => 'Ambil data';

  @override
  String get photoLabel => 'Foto';

  @override
  String get replacePhoto => 'Ganti';

  @override
  String get removePhoto => 'Hapus';

  @override
  String get sensorUnitMps2 => 'meter per detik kuadrat';

  @override
  String get sensorUnitRadPerSec => 'radian per detik';

  @override
  String sensorCardSemantics(
    String title,
    String x,
    String y,
    String z,
    String unit,
  ) {
    return '$title X $x, Y $y, Z $z $unit';
  }

  @override
  String get infoButtonLabel => 'Info';

  @override
  String get offlineInfoTitle => 'Disimpan di perangkat';

  @override
  String get offlineInfoBody =>
      'Draf disimpan di perangkat ini dan masih bisa diubah. Catatan terkirim juga disimpan di perangkat dan hanya bisa dibaca. Belum ada sinkronisasi ke server.';

  @override
  String get understood => 'Mengerti';

  @override
  String get pickDateTitle => 'Pilih tanggal';

  @override
  String get previousMonth => 'Bulan sebelumnya';

  @override
  String get nextMonth => 'Bulan berikutnya';

  @override
  String get cancelAction => 'Batal';

  @override
  String get selectAction => 'Pilih';

  @override
  String datePickerDaySelected(String date) {
    return '$date, terpilih';
  }

  @override
  String get statusHint => 'Pilih status';

  @override
  String get holeIdHint => 'mis. BH-07';

  @override
  String get dateHint => 'Pilih tanggal';

  @override
  String get draftSavedSnackbar => 'Draf tersimpan di Offline';

  @override
  String get submittedSnackbar => 'Terkirim. Lihat di Online';

  @override
  String get saveDraftSemantics => 'Simpan draf, bisa dilengkapi nanti';

  @override
  String get submitSemantics => 'Kirim, catatan jadi baca-saja';

  @override
  String get unsavedChangesBody =>
      'Data yang belum disimpan akan hilang kalau kamu keluar.';

  @override
  String get unsavedNeedHoleIdBody => 'Isi Hole ID dulu untuk menyimpan draf';

  @override
  String get saveAsDraftAction => 'Simpan sebagai draf';

  @override
  String get loading => 'Memuat';

  @override
  String get changePhoto => 'Ganti foto';

  @override
  String get removePhotoLabel => 'Hapus foto';

  @override
  String get photoRemovedSnackbar => 'Foto dihapus';

  @override
  String get closeAction => 'Tutup';

  @override
  String deleteDraftConfirmTitle(String holeId) {
    return 'Hapus draf $holeId?';
  }

  @override
  String get deleteDraftConfirmBody => 'Draf ini akan dihapus dari perangkat.';

  @override
  String get deletePhotoConfirmTitle => 'Hapus foto?';

  @override
  String get deletePhotoConfirmBody => 'Foto ini akan dihapus dari draf.';

  @override
  String get editAction => 'Ubah';

  @override
  String get deleteAction => 'Hapus';

  @override
  String get suggestionCaption => 'Saran dari data terakhir';

  @override
  String useSuggestionSemantics(String holeId) {
    return 'Gunakan saran Hole ID $holeId';
  }

  @override
  String useSuggestion(String holeId) {
    return 'Gunakan $holeId';
  }

  @override
  String duplicateInlineWarning(String holeId, String date) {
    return 'Sudah ada $holeId pada $date.';
  }

  @override
  String get viewAction => 'Lihat';

  @override
  String get editDraftTitle => 'Ubah draf';

  @override
  String get recordDetailTitle => 'Detail catatan';

  @override
  String submittedAtLine(String dateTime) {
    return 'Terkirim $dateTime';
  }

  @override
  String draftEditedChipWithTime(String dateTime) {
    return 'Draf · diubah $dateTime';
  }

  @override
  String get draftChip => 'Draf';

  @override
  String get scrollToBottom => 'Gulir ke bawah';

  @override
  String get goToMissingField => 'Ke data yang belum lengkap';

  @override
  String get listCaptionDraft => 'Draf';

  @override
  String get listCaptionSubmitted => 'Terkirim';

  @override
  String get submittedInfoBody =>
      'Catatan terkirim disimpan di perangkat ini dan hanya bisa dibaca. Belum ada sinkronisasi ke server.';

  @override
  String get filterTitle => 'Filter & Urutkan';

  @override
  String get filterStatusSection => 'Status';

  @override
  String get filterDateSection => 'Tanggal';

  @override
  String get filterAll => 'Semua';

  @override
  String get filterToday => 'Hari ini';

  @override
  String get filterLast7 => '7 hari';

  @override
  String get filterLast30 => '30 hari';

  @override
  String get filterPickDate => 'Pilih tanggal';

  @override
  String get filterReset => 'Reset';

  @override
  String get filterApply => 'Terapkan';

  @override
  String get filterNoResults => 'Tidak ada hasil';

  @override
  String get filterResetAction => 'Reset filter';

  @override
  String get filterButtonLabel => 'Filter';

  @override
  String get sensorAverageCaption => 'Rata-rata 1 detik terakhir';

  @override
  String get sensorAxesCaption =>
      'Panah: percepatan terukur. Saat diam menunjuk ke atas.';

  @override
  String sensorGyroCaption(String scale) {
    return 'Bar menunjukkan kecepatan putar dari -$scale sampai +$scale rad/s';
  }

  @override
  String sensorTiltLabel(String degrees) {
    return 'Kemiringan $degrees°';
  }

  @override
  String get sensorTotalLabel => 'Total';

  @override
  String sensorTotalSemantics(String value) {
    return 'Total $value';
  }

  @override
  String get emptyPhoto => 'Belum ada foto';

  @override
  String get emptySensor => 'Belum diambil';

  @override
  String get emptyStatus => 'Belum ada status';

  @override
  String get emptyDate => 'Belum ada tanggal';

  @override
  String get emptyHoleId => 'Belum ada ID lubang';

  @override
  String get filterSortSection => 'Urutkan';

  @override
  String get sortCompleteFirst => 'Status: Selesai';

  @override
  String get sortNotCompleteFirst => 'Status: Belum selesai';

  @override
  String get sortNewest => 'Terbaru';

  @override
  String get sortOldest => 'Terlama';

  @override
  String get sortHoleIdAsc => 'Hole ID A-Z';

  @override
  String progressMissing(String fields) {
    return 'Belum: $fields';
  }

  @override
  String get progressAllFilled => 'Semua terisi';

  @override
  String progressSegmentFilled(String field) {
    return '$field, terisi';
  }

  @override
  String progressSegmentMissing(String field) {
    return '$field, belum diisi';
  }

  @override
  String get showAsGrid => 'Tampilkan sebagai grid';

  @override
  String get showAsList => 'Tampilkan sebagai daftar';

  @override
  String get errorLogs => 'Catatan kesalahan';

  @override
  String get settingsTagline => 'Pencatat aktivitas pengeboran offline';

  @override
  String settingsVersion(String version) {
    return 'Versi $version';
  }

  @override
  String get settingsSectionAppearance => 'Tampilan';

  @override
  String get settingsSectionHelp => 'Bantuan';

  @override
  String get settingsSectionDeveloper => 'Pengembang';

  @override
  String get removeSamples => 'Hapus semua data contoh';

  @override
  String get removeSamplesConfirmTitle => 'Hapus data contoh?';

  @override
  String get removeSamplesConfirmBody =>
      'Data contoh akan dihapus. Data yang kamu buat sendiri tetap ada.';

  @override
  String get removeSamplesDone => 'Data contoh dihapus';

  @override
  String get groupToday => 'Hari ini';

  @override
  String get groupYesterday => 'Kemarin';

  @override
  String get groupLast7 => '7 hari terakhir';

  @override
  String get groupLast30 => '30 hari terakhir';
}
