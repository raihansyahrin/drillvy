# Drillvy

Offline-first mobile drilling activity logger for field crews, built with Flutter. Field operators record hole IDs, activity dates, accelerometer and gyroscope readings, core photos, and work status offline, then manage drafts and submitted records locally before future cloud synchronization.

> Ringkasan Bahasa Indonesia: Aplikasi pencatatan aktivitas pengeboran berbasis offline-first untuk tim lapangan. Tab Offline menampilkan draf lokal yang masih dapat diubah, sedangkan tab Online menampilkan catatan lokal yang sudah dikirim dan bersifat baca-saja.

---

## 1. Project Overview

Drillvy is designed for field environments with unreliable or absent network connectivity. All records are persisted locally in SQLite so crews can capture, edit, and finalize drilling logs without waiting for a server connection.

- **Offline tab**: Lists local `draft` records that can be created, autosaved, edited, deleted (with undo), or submitted.
- **Online tab**: Lists local `submitted` records ready for future sync, opened in read-only mode to preserve data integrity.
- **Bilingual UI**: Supports English (`en`) and Indonesian (`id`) via Flutter localization (`flutter_localizations` + ARB files), plus Light, Dark, and System themes.

> Ringkasan: Semua data disimpan di SQLite lokal agar kru lapangan tetap dapat mencatat aktivitas tanpa koneksi internet. Tab Offline memuat draf yang dapat diedit, sedangkan tab Online memuat catatan terkirim yang terkunci baca-saja.

---

## 2. Flutter Version

```text
Flutter 3.44.6 • channel stable • https://github.com/flutter/flutter.git
Framework • revision ee80f08bbf (5 months ago) • 2026-07-08 15:02:06 -0700
Engine • hash d3a3293399556a85388faf8c6f0723a7a5597aa8 (revision 83675ed276) (5 months ago) • 2026-06-30 16:59:03.000Z
Tools • Dart 3.12.2 • DevTools 2.57.0
```

> Ringkasan: Proyek ini dibangun dan diverifikasi menggunakan Flutter 3.44.6 (stable) dan Dart 3.12.2 dengan versi paket terkunci di `pubspec.yaml`.

---

## 3. Project Structure and Architecture

The codebase follows a feature-first MVVM architecture without an extra use-case layer. UI pages and widgets observe Cubit states, Cubits coordinate repositories and core services, and repositories/services talk to Drift SQLite and platform adapters.

```text
lib/
├── main.dart
├── app/
│   ├── app.dart
│   ├── bootstrap.dart
│   ├── platform_adapters.dart
│   └── router.dart
├── core/
│   ├── constants/
│   │   └── app_limits.dart
│   ├── database/
│   │   ├── app_database.dart
│   │   └── app_database.g.dart
│   ├── layout/                    # Adaptive layout layer for phones, tablets, and foldables
│   │   └── window_size_helper.dart
│   ├── resources/
│   │   ├── app_failure.dart
│   │   └── data_state.dart
│   ├── services/
│   │   ├── image_service.dart
│   │   ├── sensor_service.dart
│   │   └── settings_service.dart
│   └── theme/
│       ├── app_colors.dart
│       ├── app_theme.dart
│       └── app_tokens.dart
├── features/
│   ├── drilling/
│   │   ├── data/
│   │   │   ├── models/
│   │   │   │   ├── activity_draft_model.dart
│   │   │   │   ├── drilling_activity_model.dart
│   │   │   │   └── sensor_reading_model.dart
│   │   │   └── repositories/
│   │   │       └── drilling_repository.dart
│   │   └── ui/
│   │       ├── cubit/
│   │       │   ├── activity_form_cubit.dart
│   │       │   ├── activity_form_state.dart
│   │       │   ├── activity_list_cubit.dart
│   │       │   ├── activity_list_state.dart
│   │       │   ├── activity_workspace_cubit.dart
│   │       │   └── activity_workspace_state.dart
│   │       ├── helper/
│   │       │   └── activity_validator_helper.dart
│   │       ├── pages/
│   │       │   ├── activity_form_page.dart
│   │       │   ├── activity_workspace_page.dart
│   │       │   ├── camera_permission_page.dart
│   │       │   └── home_page.dart
│   │       └── widgets/           # Modular form, sensor, photo, and dialog widgets
│   └── settings/
│       ├── data/
│       │   └── sample_data_seeder.dart
│       └── ui/
│           ├── cubit/
│           │   ├── sample_data_cubit.dart
│           │   ├── sample_data_state.dart
│           │   ├── settings_cubit.dart
│           │   └── settings_state.dart
│           ├── pages/
│           │   └── settings_page.dart
│           └── widgets/
└── l10n/
    ├── app_en.arb
    ├── app_id.arb
    └── generated/
```

### MVVM Architecture

```mermaid
flowchart LR
    subgraph View["View (Pages & Widgets)"]
        HomePage["HomePage"]
        WorkspacePage["ActivityWorkspacePage"]
        FormPage["ActivityFormPage & Widgets"]
        SettingsPage["SettingsPage"]
    end

    subgraph ViewModel["ViewModel (Cubits)"]
        ListCubit["ActivityListCubit"]
        WorkspaceCubit["ActivityWorkspaceCubit"]
        FormCubit["ActivityFormCubit"]
        SettingsCubit["SettingsCubit"]
        SampleCubit["SampleDataCubit"]
    end

    subgraph Model["Model (Repositories & Services)"]
        Repo["DrillingRepository"]
        SensorSvc["SensorService"]
        ImageSvc["ImageService"]
        SettingsSvc["SettingsService"]
    end

    subgraph Data["Persistence & Platform"]
        DriftDB["Drift SQLite (AppDatabase)"]
        Adapters["Platform Adapters (sensors_plus, image_picker, SharedPreferences)"]
    end

    HomePage --> ListCubit
    ListCubit --> Repo
    WorkspacePage --> WorkspaceCubit
    FormPage --> FormCubit
    SettingsPage --> SettingsCubit
    SettingsPage --> SampleCubit

    FormCubit --> Repo
    FormCubit --> SensorSvc
    FormCubit --> ImageSvc
    SettingsCubit --> SettingsSvc
    SampleCubit --> Repo

    Repo --> DriftDB
    SensorSvc --> Adapters
    ImageSvc --> Adapters
    SettingsSvc --> Adapters
```

> Ringkasan: Arsitektur memakai pola MVVM sederhana tanpa lapisan use-case terpisah. Pages/Widgets membaca state dari Cubit, Cubit memanggil Repository dan Service, lalu diteruskan ke Drift SQLite serta adapter platform.

---

## 4. Application Flow

```mermaid
flowchart TD
    Launch["Launch / Native Splash"] --> Home["Home (Offline & Online tabs)"]
    Home -->|"Tap + or tap draft"| Form["Activity Form (Editable Draft)"]
    Home -->|"Tap submitted record"| ReadOnly["Activity Form (Read-Only Submitted View)"]
    Home -->|"Tap Settings icon"| Settings["Settings (Theme, Language, Sample Data)"]
    Form -->|"800 ms debounce / Save as Draft"| DraftSaved["Saved in SQLite (record_status = draft) -> Offline tab"]
    Form -->|"All 6 fields valid -> Submit"| Submitted["Saved in SQLite (record_status = submitted) -> Online tab"]
    Submitted -->|"Reopen from Online tab"| ReadOnly
```

> Ringkasan: Aplikasi dibuka pada halaman Home dengan tab Offline dan Online. Pengguna dapat membuat atau membuka draf di Activity Form, menyimpannya sebagai draf ke tab Offline, atau mengirimkannya ke tab Online dalam mode baca-saja.

---

## 5. Additional Notes

### 2-Minute Quick-Start Guide

1. Launch the app to land on **Home** (Offline and Online tabs).
2. Tap the **Settings** icon in the top-right app bar.
3. Tap **Fill sample data** (or **Isi data contoh** in Indonesian) to seed representative draft and submitted records with bundled sample core photos.
4. Return to **Home** to inspect drafts on the **Offline** tab and submitted records on the **Online** tab.
5. Open a draft to test sensor capture, photo compression, 800 ms autosave, or **Submit** to move it to the **Online** tab as read-only.

### Key Design and Scope Choices

- **Hole ID validation**: Maximum 50 characters (`AppLimits.maxHoleIdLength`), trimmed before saving. Duplicate Hole IDs trigger a case-insensitive warning notice/dialog without blocking submission so crews can log re-drills or multi-shift entries on the same hole.
- **Draft vs. Submit validation**: **Save as Draft** requires only a non-empty Hole ID so crews can save partial records quickly in the field. **Submit** requires all 6 fields: activity date, Hole ID, accelerometer reading, gyroscope reading, compressed photo, and work status (`complete` or `not_complete`).
- **Photo compression (< 100,000 bytes)**: `ImageService` iteratively downscales and compresses picked images into JPEG under `100,000` bytes (`AppLimits.maxPhotoBytes`), applies EXIF orientation correction, and strips EXIF metadata (including GPS coordinates) by default.
- **Sensor capture (1-second average)**: `SensorService` averages samples over a 1-second window (`AppLimits.sensorWindow`) with a 3-second availability timeout (`AppLimits.sensorTimeout`). It records raw device X/Y/Z axes regardless of screen rotation (important for natural-landscape tablets) and flags unsteady readings when standard deviation exceeds `0.5` m/s² (accelerometer) or `0.1` rad/s (gyroscope). On emulators without live hardware sensors, use the emulator virtual sensor controls or sample data seeder.
- **Visible delete with 8-second Undo**: Drafts expose an explicit delete action backed by an 8-second (`AppLimits.undoDuration`) undo window before permanent removal.
- **800 ms autosave**: Active form edits debounce for `800 ms` (`AppLimits.autosaveDebounce`) and persist automatically when a valid Hole ID is present.

### How to Run and Verify

```bash
# Install dependencies
flutter pub get

# Optional: copy local environment templates (no secrets)
cp env/dev.json.example env/dev.json
cp env/staging.json.example env/staging.json
cp env/prod.json.example env/prod.json

# Run the application
flutter run

# Select another environment on Android or iOS
flutter run --flavor staging --dart-define-from-file=env/staging.json
flutter run --flavor prod --dart-define-from-file=env/prod.json

# Run all unit and widget tests
flutter test

# Run full verification (codegen, l10n, analyze, tests, coverage, secret scan)
bash tool/verify.sh
```

Plain `flutter run` uses the `dev` flavor on Android and iOS. Dart defaults to dev when no environment file is supplied. Local error logs are stored in the app documents directory and can be viewed from Settings in dev or staging. The templates contain no secrets; `tool/verify.sh` copies missing local files automatically.

### Architecture Decision Records (ADRs)

- [ADR-001: MVVM Without Use Cases](docs/adr/ADR-001-mvvm-without-use-cases.md)
- [ADR-002: Cubit with Five-State Status](docs/adr/ADR-002-cubit-five-state-status.md)
- [ADR-004: Drift and 3NF Schema](docs/adr/ADR-004-drift-3nf-schema.md)
- [ADR-005: Draft-to-Submitted Lifecycle](docs/adr/ADR-005-draft-to-submitted-lifecycle.md)
- [ADR-007: Photo Compression Under 100,000 Bytes](docs/adr/ADR-007-photo-under-100000-bytes.md)
- [ADR-011: Security Now and AI Backend Later](docs/adr/ADR-011-security-now-and-ai-backend-later.md)

### Roadmap

Future releases will add background synchronization with Supabase (using each record's `uuid` idempotency key and normalized status values to sync local `submitted` records and photo objects when connectivity returns) alongside Firebase observability (Crashlytics for offline-queued crash reports, Analytics for field workflow metrics, and Remote Config for minimum-version update prompts). On-device iOS testing uses personal free provisioning (7-day expiry), and a distributable signed IPA requires a paid Apple Developer account.

> Ringkasan: Panduan cepat 2 menit tersedia melalui menu Settings -> Isi data contoh. Keputusan desain utama mencakup batas Hole ID 50 karakter dengan peringatan duplikat tanpa memblokir, validasi bertahap antara Save as Draft dan Submit, kompresi foto JPEG di bawah 100.000 byte tanpa EXIF GPS, rata-rata sensor 1 detik pada sumbu mentah perangkat, tombol hapus dengan Undo 8 detik, serta autosave 800 ms.
