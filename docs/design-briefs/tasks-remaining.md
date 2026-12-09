# Sisa Tugas & Rencana Orkestrasi Drillvy (cabang `feat/apple-wave1`)

## 1. Status Cabang & Konfigurasi Saat Ini
- **Round 5 (poin 1–23)**: Sudah ter-commit di `feat/apple-wave1` (`e3a4ad7`).
- **Round 5b (poin 25–34)**: Sudah digabung ke `feat/apple-wave1` (`8ecadaa`), termasuk `AppIcon.png` iOS dan `test/l10n/round5b_labels_test.dart` (`22abcad`).
- **Poin 24 (`task/24-home-cubits`)**: Sudah di-cherry-pick ke working tree/index (belum di-commit karena masih ada 10 tes gagal).
- **Pengaturan Token Claude**: Selesai dan terverifikasi (`~/.claude/settings.json`, hook `~/.claude/hooks/context-handoff-guard.sh` ambang 150k token, dan 4 symlink skill `superpowers`: `brainstorming`, `writing-plans`, `subagent-driven-development`, `test-driven-development`).

---

## 2. T1 — Hijaukan 10 Tes Gagal, Commit Poin 24, dan Hapus 2 Worktree Sementara
- **Mode orkestrasi**: 1 eksekutor langsung di checkout utama (tidak paralel karena menyentuh satu pohon kerja dan file tes bersama).
- **Cakupan**:
  1. Cari akar penyebab dan perbaiki 6 tes `bootstrap()` yang mengalami `pumpAndSettle timed out`:
     - `test/app/app_test.dart`
     - `test/app/router_test.dart`
     - `test/features/settings/settings_page_test.dart`
     - 3 tes di `test/features/drilling/ui/adaptive_layout_test.dart`
     - Cek juga `test/features/drilling/data/drilling_repository_stress_test.dart`.
  2. Sesuaikan 4 tes lama yang masih memeriksa desain sebelum Round 5b (catat before -> after, jangan melemahkan assertion lain):
     - `test/app/app_nav_bar_test.dart:196` — ikon nav bar sekarang seragam 24 dp (poin 33).
     - `test/features/drilling/ui/round4_card_test.dart:101` — pill status kembali di tengah vertikal kartu (poin 30).
     - `test/features/drilling/ui/round5_detail_actions_test.dart:168` — ikon Delete memakai `tokens.destructive`, bukan `tokens.danger` (poin 33).
     - `test/features/drilling/ui/batch_b_feedback_test.dart:674` — tombol Info dan teks Draf/Terkirim sekarang menyatu dalam satu pill kiri (poin 29).
  3. Commit lokal hasil poin 24 ke `feat/apple-wave1` (tanpa `git push`, tanpa atribusi AI).
  4. Hapus 2 worktree sementara: `drillvy-wt-5b` dan `drillvy-wt-24`.
- **Tanda selesai**:
  - `flutter analyze` bersih (`No issues found!`).
  - Seluruh `flutter test` hijau 100%.
  - `git worktree list` tidak lagi menampilkan `drillvy-wt-5b` atau `drillvy-wt-24`.

---

## 3. T2 — Verifikasi dan Pengukuran di HP Samsung SM-A507FN (`RR8M905AWFT`)
- **Mode orkestrasi**: 1 eksekutor dengan akses perangkat fisik.
- **Cakupan**:
  1. Jalankan build profile (`flutter run --profile -d RR8M905AWFT --no-resident`), lalu ukur `adb -s RR8M905AWFT shell am start -W -n com.drillvy.app.dev/com.drillvy.app.MainActivity` sebanyak 3 kali setelah `am force-stop` (target `TotalTime < 800 ms`).
  2. Ukur waktu frame saat scroll form dengan blur header (target p99 <= 20 ms; jika terlalu berat, ganti tint dan gradasi saja).
  3. Cek visual di HP: ikon app bergradasi, header Home satu pill, label `Incomplete`, sheet Filter & Sort (tutup lewat X, tap luar, geser header, back), AppBar detail, jarak X/Y/Z, dan alur hapus ke Home.
  4. Reproduksi bug tombol Back dari layar detail yang pernah keluar ke aplikasi lain setelah resume langsung di detail.
- **Tanda selesai**:
  - Angka ukur startup dan frame p99 tercatat.
  - Hasil cek visual terverifikasi.
  - Status bug Back jelas (direproduksi dan diperbaiki atau terdokumentasi).

---

## 4. T3 — Ronde 6a: Tampilan Grid Masonry di Home
- **Kata pemilik asli (dari `docs/design-briefs/round5.md`)**:
  > "terus ini di home, bisa ada tambahan layoutnya ? skrg kan horizontal ya? muking nanti ada kyak grid view, jadi keliatan juga accelerometer dan gyrosopcenya, gridsnya ga hrus persis tingginya, jadi kayak udah ada preview gitu"
- **Mode orkestrasi**: 2 agen berurutan hemat token — Agen A (Penulis Tes/Hukum, model ringan) menulis tes gagal dulu -> Agen B (Implementer, 1 worktree baru) membangun sampai hijau.
- **Cakupan**:
  - Kartu grid berisi foto + mini akselerometer + mini giroskop statis (tanpa stream baru) + Hole ID + pill status, tinggi bebas/masonry 2 kolom lazy (tanpa paket baru tanpa izin pemilik).
  - Tombol toggle di header sebelah kiri tombol filter (40 dp dalam hit area 56 dp, jarak kiri-kanan seimbang).
  - Pilihan layout tersimpan lokal via `shared_preferences`.
  - Empty state foto mini sesuai gaya empty state detail.
  - Aman untuk 10.000 item dan spesifikasi MVP (`L01–L37`) tidak regresi.
- **Tanda selesai**:
  - Tes baru gagal dulu lalu lulus.
  - `flutter analyze` bersih dan seluruh `flutter test` hijau.
  - Cek visual di HP.

---

## 5. T4 — Ronde 6b: Header Tanggal Menempel saat Scroll di Home
- **Kata pemilik asli (dari `docs/design-briefs/round5.md`)**:
  > "jadi nanti pas di scroll jgua ada tanggalnya gitu text, paham gak?" (pilihan popup: Header tanggal menempel di atas list)
- **Prasyarat keputusan pemilik (tanya lewat popup sebelum mulai)**:
  - Urutan default L06 memakai `updated_at`, sedangkan kartu menampilkan `activityDate`. Pilih kelompok berdasarkan hari `updated_at` atau tambah opsi urutan `activityDate`.
- **Mode orkestrasi**: 2 agen berurutan (Penulis Tes -> Implementer) setelah T3 masuk agar tidak bentrok di `activity_list_widget.dart` dan `home_page.dart`.
- **Cakupan**:
  - Kelompok per hari ("Hari ini", "Kemarin", lalu tanggal format `AppDateFormat`).
  - Header menempel saat scroll hanya pada urutan Terbaru atau Terlama (datar untuk urutan lain).
  - Jalan di mode list maupun mode grid (header melintang penuh).
  - Lazy untuk 10.000 item tanpa menambah paket baru tanpa izin pemilik.
- **Tanda selesai**:
  - Tes baru gagal dulu lalu lulus.
  - `flutter analyze` bersih dan seluruh `flutter test` hijau.

---

## 6. T5 — Backlog Opsional (Menunggu Keputusan Pemilik)
- Format angka tab ringkas ("9,9 rb+") dan paginasi query DB (uji 10.000 data di HP).
- Aturan konfirmasi saat mengirim record dengan status Incomplete.
- Multi foto (membutuhkan migrasi skema database).

---

## 7. Aturan Hemat Token untuk Orkestrasi
- Satu sesi maksimal ~150k token (pengingat otomatis dari hook `context-handoff-guard.sh` di Claude Code), lalu tulis handoff sebelum pindah sesi baru.
- Jangan jalankan beberapa worker paralel pada file yang sama (`activity_list_widget.dart`, `home_page.dart`, `bootstrap.dart`).
- Delegasikan pemeriksaan tangkapan layar ke subagent yang mengembalikan ringkasan teks saja bila jumlah gambar banyak.
- Jangan pernah menulis `flutter build apk` atau `flutter build ios` dalam perintah shell (gunakan `flutter run --profile`/`--debug` atau `flutter test`).

---

## 8. Ronde 7 — Catatan Pemilik 2026-12-09 (HANYA DICATAT, BELUM DIKERJAKAN)
Status: menunggu perintah pemilik. Jangan implementasi sebelum disetujui. Kata pemilik ditulis apa adanya. Label: [katamu] = permintaan pemilik, [usulan] = saran agen.

| # | Topik | Kata pemilik (asli) | Catatan agen |
|---|-------|---------------------|--------------|
| R7-1 | Home: total pindah ke pill Draft/Submitted | "di home, ini di samping taks offline dan online kan ada total, itu pindahin aja di samping button i (draft) dan i (submitted) jadi kayak i 10 Draft, pastikan button i, teks total dan tombol draft memiliki tinggi dan tebal yang sama gar simetris" | [katamu] Tes: tinggi dan tebal ikon i, teks angka, dan pill sama. Sentuh pill di batch_b_feedback_test. |
| R7-2 | Filter: hapus kata "dulu" | "pada filter, ini kan ada urutkan selsai dan belum selesai, ini kata "dulu" di hapus" | [katamu] Ubah ARB id/en, update round5b_labels_test. |
| R7-3 | Toggle list ke grid masonry | "button utk merubah tampilan card horizontal menjadi gridview yang tingginya ga harus sama belum ada?" | Jawab: belum ada. Sudah direncanakan di T3 (bagian 4). Gabung ke T3, jangan buat tugas kedua. |
| R7-4 | Kartu: tanggal selalu 1 baris | "di card, ini kalau kata "Belum selsai" kepanjangan, tahunnya jadi ke bawah ya? ada cara utk mengakali kah agar tanngal ini selalu 1 row?" | [usulan] Tanggal pakai maxLines 1 + FittedBox scaleDown, pill status boleh Flexible/ellipsis. Uji dengan break-ui. |
| R7-5 | Preview akselerometer 3D? | "pada preview akselerometer, ini gabisa 3D kan tampilannya? soalnya kan x, y, z" | Pertanyaan. [usulan] Jawab dulu: bisa 3 sumbu (bar X/Y/Z atau vektor 3D semu). Tanya pemilik lewat popup bentuk yang dipilih. **KEPUTUSAN: Pemilik: "gabisa 3D kah? tapi tetap consider performance". Bisa 3D semu dengan CustomPainter isometrik tanpa paket baru. Syarat: repaint hanya painter, throttle sama dengan stream sekarang, ukur p99 di A50s. Fallback ke 3 bar bila p99 lebih dari 20 ms.** |
| R7-6 | Giroskop: arti skala, layout, simetri | "ini pada girsorop, maksud dari -5 0 +5 rad/s tuh apa? terus kenapa layoutnya tiba-tiba di tenah? terus dibawah kiri ada rata-rata 1 detik, kok ga simteris?" | Jelaskan: skala sumbu kecepatan sudut, rad/s. Cari akar penyebab layout tiba-tiba di tengah dan baris bawah tidak simetris. |
| R7-7 | Foto: center atau kiri? | "ini foto baiknya di center atau emg di kiri aja?" | Pertanyaan desain. Tanya pemilik lewat popup, rekomendasi dari pola sensor lain. **KEPUTUSAN: Pemilik: Center.** |
| R7-8 | Form: progress bar perlu? | "saat add new activity atau ubah daraft, ini progressbar baiknya di remove aja apa gimana ya? karna ini kan isinya cuma di 1 page aja bukan page view gitu?" | Pertanyaan. [usulan] Hapus bar, ganti hitungan "X dari Y terisi" di teks. Tanya lewat popup. Terkait _FormProgressHeader. **KEPUTUSAN: Pemilik: "taro di atas button save as draft or submit kali ya, card mana aja kalau blm di isi, dan di sebutin nama cardnya". Hapus progress bar di atas. Ganti dengan ringkasan di atas tombol Simpan Draft/Kirim: daftar nama card yang belum diisi.** |
| R7-9 | Snackbar dari atas, rounded | "terus snackbar, ini dari atas aj tampilannya,j angan di bawah, terus ini buat rounded rectangle bisa ga snackbarnya?" | Bisa. Cek helper snackbar yang sudah ada dulu, ubah satu tempat saja. |
| R7-10 | Fading dan baris tombol di atas keyboard | "saaat isi id hole, kenapa fading dan button row ke bawah itu muncul di atas keyboard, jadi keliatan menggnagu" | Bug. Reproduksi dulu di HP. Sembunyikan saat keyboard terbuka (viewInsets.bottom > 0). |
| R7-11 | Field ID Lubang: border dan warna fokus | "lalu ini saat di text field id lubang, baiknya ad border semua apa gimana? lalu ketika blm di klik, baiknya jangna warna orange dulu apa gimana? kalau udah di klik textfieldnya baru nyala gitu" | [usulan] Border penuh netral saat diam, oranye hanya saat fokus. Samakan dengan field lain via AppFieldTile. |
| R7-12 | Refactor: logika bercampur di page UI | "ini boleh ga si di refactor codenya agar saya reviewnya gampang? karna ini logic juga bercampur pada page UI ya? kenapa ya? dulu di getx di controller semua logicnya, apa saya salah?" | Boleh. Pemilik benar, logika harus di Cubit (padanan controller GetX). Mulai dari daftar ponytail-review di handoff (activity_form_page.dart, app_field_tile.dart, selector widget). Jawab "kenapa" jujur setelah baca kode. |
| R7-13 | Detail read-only: ganti kartu ke ikon i | "ketika baca detail catatan (Read only), ini ada card "Baca saja, terkirim rab 9 des 2026," itu remove aja kali ya? di ganti jadi button i di app bar pojok kanna, nanti kalau di klik baru keliatan detail meta datanya, bisa dengan bottom sheet or dialog sesuai custom ya" | [usulan] Bottom sheet. Tanya pilihan sheet atau dialog lewat popup. **KEPUTUSAN: Pemilik: Bottom sheet.** |
| R7-14 | Rapikan bootstrap.dart | "bootstrap gabisa di rapihin lagi filenya? saya bingung sih bacanya" | Pecah per tanggung jawab (database, repo, cubit, router) tanpa ubah perilaku. Ada tes bootstrap, jaga hijau. |
| R7-15 | Dokumentasi pakai template docs-bfi | "ini sekalian buat documentasi ya, ada templatenya. coba lihat di sini https://github.com/raihansyahrin/docs-bfi.git di branch template, di laptop ini ada kok foldernya" | Cari folder lokal docs-bfi, baca branch template, ikuti strukturnya. **KEPUTUSAN: Pemilik: contoh dokumentasi Batik Lens ada di /Users/raihansyahrin/Documents/BFI-Code/docs-bfi-batik-lens (branch batik-lens, situs Astro). Kode Batik Lens (read only): /Users/raihansyahrin/Documents/BFI-Code/batik-lens. Template asli ada di branch origin/template pada repo yang sama. Jangan ubah dua folder itu.** |
| R7-16 | Empty state tambahan | "empty state ketika staus kosong belum ada, tanggal kosong juga dan id lubang juga, girosokop dan akselerometer juga belum ada" | Tambah empty state: status, tanggal, id lubang, giroskop, akselerometer. Tes tiap satu. |
| R7-17 | README dan dua dokumentasi | "edit juga file readme nya ya, dan readme yang bahasa indo di hapus aja, nanti readme juga bisa sesuain ke template docs-bfi itu, agar rapih. jadi ada 2 documentasi" | Hapus README Indonesia. Sesuaikan README ke template. Konfirmasi arti "2 dokumentasi" (README + docs/ ?) lewat popup. **KEPUTUSAN: Pemilik: "README dan nanti website documetnasi yang dari template barusan". Jadi dua keluaran: README di repo + situs dokumentasi (Astro) dari template docs-bfi.** |
| R7-18 | Performa, iPad, landscape, screenshot | "jangan lupa performance di cek terus terusan dan di kasih bukti juga ke documentasi. btw ini tampilan ipad, landscape juga di test ya. terus screen shot tampilan semuanya dan masukin docuentasi juga" | Bukti ke docs: startup, frame p99, tablet/iPad, landscape, screenshot semua layar. Terkait T2. |

### Temuan T2 (2026-12-09, Samsung SM_A507FN, build profile flavor dev)
- am start -W TotalTime: 3004, 3020, 2989 ms. Target di bawah 800 ms. GAGAL, akar penyebab belum diselidiki.
- Akar penyebab startup (2026-12-09): Impeller via OpenGLES di Galaxy A50 (tanpa Vulkan). Android main thread macet sekitar 1,8 detik setelah surfaceCreated (Choreographer: Skipped 108 frames), jadi SharedPreferencesAsync dan pembukaan database ikut tertahan sekitar 1,95 detik. `--no-enable-impeller`: frame pertama 561 ms (Impeller 2304 ms).
- Perbaikan: `EnableImpeller=false` di AndroidManifest.xml (commit ab8a636). am start -W TotalTime: 1366, 1395, 1608 ms (turun sekitar 53%). Target 800 ms BELUM tercapai. Sisa waktu: proses start, engine init, raster frame pertama Skia sekitar 500 ms.
- Frame (integration_test/perf_scroll_test.dart, build profile): scroll Home p50 12,8 / p90 17,0 / p99 35 sampai 41 ms. Scroll form dengan blur header p90 27,8 / p99 56,8 ms. Tanpa blur (tint 85%, pilihan pemilik): p90 17,8 sampai 18,6 / p99 26 sampai 42 ms. Target p99 20 ms BELUM tercapai. Angka p99 berubah antar-run.
- Header form: blur dihapus, tint 85% (pemilik memilih setelah melihat preview sebelum dan sesudah). Tes item 34 disesuaikan.
- Splash: versi light ditambah (splash-bg-light.png), dark tetap. Dicek di HP lewat `cmd uimode night yes/no`.
- Bug Back dari detail: belum direproduksi.

### Usulan urutan (menunggu persetujuan)
1. Kecil, bisa jalan cepat: R7-2, R7-9, R7-4, R7-1.
2. Butuh keputusan pemilik lewat popup: R7-5, R7-7, R7-8, R7-13, R7-17.
3. Bug dan UI form: R7-10, R7-11, R7-6.
4. Besar: T3 + R7-3, R7-12, R7-14, R7-16.
5. Penutup: R7-15, R7-17, R7-18, plus perbaikan startup dari T2.

### Status Ronde 7 (2026-12-09)
- SELESAI di working tree (belum commit, belum dicek visual di HP): R7-1 (hitungan pindah ke caption pill, tab tanpa angka), R7-2 (kata "dulu" dihapus di sort id), R7-4 (tanggal kartu 1 baris dengan FittedBox), R7-9 (banner atas rounded via root Overlay, ganti SnackBar).
- Tes: flutter analyze bersih, flutter test 551 lulus. Tes lama yang menjaga desain lama disesuaikan (caption, hitungan tab, snackbar, tanggal).
- Sisa: R7-3 (T3), R7-5..R7-8, R7-10..R7-18, T2 (startup 3 detik).
- R7-19 (baru, SELESAI di working tree, belum cek HP): kata pemilik "ketika di scroll kebawah, kalau lebih dari size hp, ini bottom navbar di hide aja smooth, jadi tampilnya jadi lebih clean kan, terus app bar yang texs activites juga di hide smooth". Baris judul dan nav bar di Home menyusut 220 ms saat scroll turun pada list yang lebih panjang dari layar, muncul lagi saat scroll naik, di puncak, atau ganti tab. Tes: round7_chrome_hide_test. Belum dicakup: halaman Settings.
- Selesai juga di working tree: R7-11, R7-14, R7-16.
