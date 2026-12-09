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
  String get takePicture => 'Ambil Foto';

  @override
  String get camera => 'Kamera';

  @override
  String get gallery => 'Galeri';

  @override
  String get saveAsDraft => 'Simpan Draf';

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
    return 'Tersimpan di perangkat $time';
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
  String get discardTitle => 'Buang perubahan?';

  @override
  String get discard => 'Buang';

  @override
  String get keepEditing => 'Lanjut mengedit';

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
  String get errorLogs => 'Catatan kesalahan';

  @override
  String get noErrorLogs => 'Belum ada kesalahan';
}
