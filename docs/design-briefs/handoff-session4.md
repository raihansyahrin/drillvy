# Drillvy Handoff Sesi 4 (2026-12-09)

Luncurkan Claude dari /Users/raihansyahrin/Documents/Personal-Project/drillvy. Baca docs/design-briefs/tasks-remaining.md bagian 8 (Ronde 7) dulu.

## Aturan baru dari pemilik
Tes di HP Samsung SM-A507FN (RR8M905AWFT) boleh langsung jalan TANPA minta izin: QA, performance, integration, golden, dll. Build: flutter run --profile -d RR8M905AWFT --no-resident --flavor dev (applicationId com.drillvy.app.dev). Popup AskUserQuestion untuk semua pertanyaan.

## Working tree (branch feat/apple-wave1, HEAD 04e6cff, BELUM commit, BELUM cek visual di HP)
Selesai dan tes hijau (flutter analyze bersih, flutter test lulus penuh, cek ulang tail terakhir):
R7-1 pill "N Draf" (tab tanpa angka), R7-2 "dulu" dihapus (id), R7-4 tanggal kartu 1 baris (FittedBox), R7-9 banner atas via root Overlay (app_snackbar.dart, API baru showWithOverlay), R7-11 border field ID Lubang, R7-14 bootstrap.dart dipecah, R7-16 empty state (worker Haiku, read_only_detail_body.dart), R7-19 judul + nav bar Home menyusut saat scroll (home_page.dart _Collapsible).
Tes baru: round7_empty_states_test, round7_hole_id_border_test, round7_chrome_hide_test. Tes lama disesuaikan (caption, hitungan tab, snackbar, tanggal). Catatan: dart format test sempat memformat ulang banyak file, yang murni format sudah di-checkout balik.

## Langkah pertama sesi baru
1. flutter analyze + flutter test, lalu commit lokal (Inggris, tanpa atribusi AI, tanpa push), satu commit per topik bila bisa.
2. Cek visual 7 poin di atas di HP (satu subagent untuk screenshot, kembalikan teks saja).

## Tersisa
- T2: startup 3004/3020/2989 ms (target di bawah 800). Frame p99 scroll form, bug Back dari detail belum diukur.
- R7-3 grid masonry (= T3), R7-5 akselerometer 3D semu CustomPainter (fallback 3 bar bila p99 lebih dari 20 ms), R7-6 giroskop (arti -5..+5 rad/s, layout tengah, baris bawah tak simetris), R7-7 foto di tengah, R7-8 ringkasan nama card belum terisi di atas tombol Simpan (progress bar dihapus), R7-10 fading + tombol di atas keyboard, R7-12 refactor logika form ke Cubit, R7-13 ikon i di AppBar detail read-only membuka bottom sheet, R7-15/17/18 docs Astro dari /Users/raihansyahrin/Documents/BFI-Code/docs-bfi-batik-lens (branch batik-lens, template di origin/template, read only) + README, bukti performa, iPad dan landscape, semua screenshot.

## Ukur token (alat baru)
Skrip: python3 ~/.claude/scripts/token-report.py <file sesi .jsonl>. File sesi ada di ~/.claude/projects/<folder-proyek>/*.jsonl.
Baseline sesi 3 (2026-12-09): 94 giliran, cache_read 10,36 juta, cache_write 170 ribu, output 61 ribu, cache hit 98%, hasil tool terbesar hanya sekitar 6 ribu karakter.
Artinya: biaya didominasi membaca ulang konteks panjang tiap giliran. Observation masking hampir tidak menolong (rtk sudah memangkas). Tuas terbesar: konteks lebih pendek dan sesi per topik (batas kini 300k), model tidak diganti di tengah sesi.
Ulangi ukur di akhir tiap sesi dan bandingkan.
