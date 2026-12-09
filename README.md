# 🏠 HousePrice Mobile App

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=flat&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-%5E3.13.2-0175C2?style=flat&logo=dart&logoColor=white)](https://dart.dev)
[![Android](https://img.shields.io/badge/Platform-Android-3DDC84?style=flat&logo=android&logoColor=white)](https://developer.android.com)
[![Firebase](https://img.shields.io/badge/Push-Firebase_FCM-FFCA28?style=flat&logo=firebase&logoColor=black)](https://firebase.google.com/)
[![Flutter Tests](https://img.shields.io/badge/Flutter_Test-51_Passed-success?style=flat&logo=flutter&logoColor=white)](test/)
[![Appium E2E](https://img.shields.io/badge/Appium_E2E-10%2F10_Passed-success?style=flat&logo=appium&logoColor=white)](appium_tests/)

Aplikasi mobile Android berbasis **Flutter** untuk sistem **HousePrice** — estimasi harga rumah wilayah DKI Jakarta berbasis Machine Learning (*XGBoost v2 + NJOP*), pengecekan kewajaran harga penawaran, simulasi angsuran KPR & rasio DSR OJK, riwayat kalkulasi per akun, serta notifikasi in-app dan push notification (**Firebase Cloud Messaging**).

Proyek ini merupakan bagian dari tugas terintegrasi *Product-Based Learning* (PBL) Semester 5 Kelas TI-3G, Jurusan Teknologi Informasi, Politeknik Negeri Malang.

---

## 📌 Daftar Isi

1. [Fitur Utama & Alur Aplikasi](#-fitur-utama--alur-aplikasi)
2. [Identitas Visual & Sistem Tema](#-identitas-visual--sistem-tema)
3. [Prasyarat & Dependensi](#-prasyarat--dependensi)
4. [Cara Menjalankan Proyek](#-cara-menjalankan-proyek)
5. [Build APK Release](#-build-apk-release)
6. [Pengujian Otomatis (Flutter Test & Appium E2E)](#-pengujian-otomatis-flutter-test--appium-e2e)
7. [Struktur Direktori](#-struktur-direktori)
8. [Ekosistem Repositori & Tim Pengembang](#-ekosistem-repositori--tim-pengembang)

---

## 🚀 Fitur Utama & Alur Aplikasi

### 1. Pre-Auth, Auth Gate & Keamanan Sesi
- **Splash & Onboarding (`SplashPage`, `OnboardingPage`):** Pemeriksaan sesi saat startup dan 3 slide pengenalan fitur (*Estimasi Harga*, *Simulasi KPR*, *Cek Kewajaran*).
- **Beranda Publik & Auth Gate (`MainNavigationPage`, `AppRoutes`):** Tab **Beranda** dapat diakses langsung oleh tamu untuk melihat statistik pasar properti DKI Jakarta, sedangkan fitur transaksional (`Estimasi`, `Kewajaran`, `KPR`, `Riwayat`, `Notifikasi`) dilindungi gerbang login JWT.
- **Penyimpanan Aman (`AuthSession`):** Token JWT Bearer disimpan terenkripsi di Android Keystore melalui `flutter_secure_storage`, dilengkapi penanganan otomatis HTTP `401 Unauthorized` dan pencabutan sesi lintas worker (`token_version`) saat logout atau ganti kata sandi.

### 2. Navigasi 5 Tab Utama (`MainNavigationPage`)
| Tab | Halaman | Fungsi Utama |
| :--- | :--- | :--- |
| **Beranda** | `HomePage` | Statistik rata-rata harga & harga/m² per kota administrasi DKI Jakarta serta kartu akses cepat |
| **Estimasi** | `PredictFormPage` → `ResultPage` | Form 7 spesifikasi properti (`Kota`, `Kecamatan`, `LT`, `LB`, `Kamar Tidur`, `Kamar Mandi`, `Carport`) dengan inferensi ML cloud & *offline fallback* |
| **Kewajaran** | `CekKewajaranPage` | Menu mandiri untuk membandingkan harga penawaran penjual terhadap estimasi model ML (*Murah*, *Wajar*, *Mahal* dengan deviasi $\pm 10\%$) |
| **KPR** | `KprFormPage` → `KprResultPage` | Simulasi cicilan KPR metode bunga anuitas (bulanan/tahunan), proporsi pokok vs bunga, serta evaluasi rasio DSR OJK ($\le 40\%$) |
| **Profil** | `ProfilePage` & `EditProfileDialog` | Informasi akun, edit profil & ubah kata sandi, pengatur mode tampilan (**Sistem / Terang / Gelap**), akses riwayat, & logout |

### 3. Header Seragam, Riwayat & Notifikasi Real-Time
- **`HousePriceAppBar`:** Header konsisten di seluruh tab utama maupun halaman hasil (`ResultPage`, `KprResultPage`), memuat logo **Roofline Analytics**, judul halaman aktif, tombol **Riwayat** (`HistoryBottomSheet` dengan isolasi data per akun), serta tombol **Masuk** (tamu) atau ikon **Notifikasi** dengan *unread badge* (login).
- **In-App & Push Notification (`PushNotificationService`):** Mendukung daftar notifikasi (`GET /api/v1/notifications`, `PATCH /read`, `PATCH /read-all`) dan notifikasi push real-time via `firebase_core`, `firebase_messaging`, dan `flutter_local_notifications` (kanal `houseprice_high_importance`).

---

## 🎨 Identitas Visual & Sistem Tema

- **Logo Resmi (`HousePriceLogo`):** Monogram vektor $64 \times 64$ **Konsep B — Roofline Analytics** dirender dengan `CustomPainter` (varian `badge`, `markLight`, `markDark`) serta ikon launcher adaptif Android (`ic_launcher_foreground.xml` & `mipmap-*`).
- **Light & Dark Mode (`AppColorPalette` & `ThemeController`):** Palet warna adaptif melalui `ThemeExtension` (`#0B192E` Navy & `#0A58CA` Royal Blue pada mode terang; `#09111F` Canvas & `#3B82F6` Accent pada mode gelap) dengan persistensi pilihan (`Sistem` / `Terang` / `Gelap`) di `SharedPreferences`.

---

## 💻 Prasyarat & Dependensi

- **Flutter SDK:** `3.x` stabil
- **Dart SDK:** `^3.13.2`
- **Android SDK & JDK 17** (untuk build Android; `applicationId`: `com.ti3g.houseprice.houseprice_mobile_app`, `compileSdk = 37`)
- **Dependensi Utama (`pubspec.yaml`):**
  - `http` (`^1.2.2`), `flutter_secure_storage` (`^11.2.0`), `shared_preferences` (`^2.5.6`)
  - `firebase_core` (`^5.2.0`), `firebase_messaging` (`^17.1.0`), `flutter_local_notifications` (`^23.0.4`)
  - `google_fonts` (`^6.2.1`), `intl` (`^0.19.0`), `cupertino_icons` (`^1.0.8`)
  - Dev: `flutter_test`, `flutter_lints` (`^6.0.0`)

---

## ⚡ Cara Menjalankan Proyek

1. **Clone repositori beserta submodule `docs`:**
   ```powershell
   git clone --recurse-submodules https://github.com/TI3G-PBL-House-Price/houseprice-mobile-app.git
   cd houseprice-mobile-app
   ```
   *(Jika sudah ter-clone tanpa submodule: `git submodule update --init --recursive`)*

2. **Unduh dependensi Flutter:**
   ```powershell
   flutter pub get
   ```

3. **Jalankan aplikasi:**
   - **Terhubung ke server produksi (`https://api.houseprice.me`):**
     ```powershell
     flutter run
     ```
   - **Terhubung ke backend Flask lokal** *(mis. emulator Android `10.0.2.2:5000` atau lokal `127.0.0.1:5000`)*:
     ```powershell
     flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000
     ```
   > **Catatan Flutter Web:** Pengujian di browser ke `https://api.houseprice.me` dari `localhost` diblokir oleh kebijakan CORS browser; untuk pengembangan web lokal, jalankan backend lokal dan tambahkan `--dart-define=API_BASE_URL=http://127.0.0.1:5000`, atau uji langsung di perangkat/emulator Android.

---

## 📦 Build APK Release

```powershell
flutter build apk --release
```
Hasil build tersedia di `build\app\outputs\flutter-apk\app-release.apk`.

---

## 🧪 Pengujian Otomatis (Flutter Test & Appium E2E)

### 1. Analisis Statis & Unit/Widget Test (`flutter test` — 51 Passed)
```powershell
flutter analyze
flutter test
```
Mencakup pengujian di `test/`:
- `api_client_and_prediction_service_test.dart` — kontrak API, `/health`, error `401`/`409`, inferensi ML & *offline fallback*.
- `auth_test.dart` — validasi form Login/Register & registrasi akun.
- `kpr_and_fairness_test.dart` — kalkulasi anuitas KPR, DSR OJK $\le 40\%$, batas $\pm 10\%$ kewajaran, dan validasi BVA/EP.
- `navigation_flow_test.dart` — alur Splash $\rightarrow$ Onboarding $\rightarrow$ 5-tab Beranda, Auth Gate, `ResultPage`/`KprResultPage`, dan isolasi riwayat.
- `bugfix_regression_test.dart` — regresi guest `ProfilePage`, Auth Gate tab `Kewajaran`, & `PushNotificationService`.
- `theme_and_branding_test.dart` — `ThemeController`, `AppColorPalette` Light/Dark, `HousePriceLogo`, `HousePriceAppBar`, & tombol *back* `CekKewajaranPage`.
- `widget_test.dart` — verifikasi 5-tab navigasi utama.

### 2. Pengujian E2E Perangkat Nyata (`Appium + UiAutomator2` — 10/10 Passed)
Seluruh input & tombol utama sudah dilengkapi `Semantics(identifier: ...)` dan `tooltip`. Untuk menjalankan 10 skenario E2E (`TC-E2E-01` s.d. `TC-E2E-10`, lengkap dengan *auto-register fallback* untuk database bersih) dan menghasilkan laporan SQA Excel ([Laporan_SQA_HousePrice_Mobile.xlsx](appium_tests/Laporan_SQA_HousePrice_Mobile.xlsx)):

1. Pastikan `adb devices` mendeteksi perangkat Android (*USB Debugging* aktif).
2. Ikuti panduan di [appium_tests/appium-setup.txt](appium_tests/appium-setup.txt), lalu jalankan:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\appium_tests\run_e2e.ps1
   ```

---

## 📂 Struktur Direktori

```text
houseprice-mobile-app/
├── android/                         # Konfigurasi Android, adaptive launcher icon & FCM metadata
├── appium_tests/                    # Suite uji E2E Appium UiAutomator2 & Laporan SQA Excel
│   ├── test_houseprice_e2e.py       # 10 skenario uji E2E otomatis
│   ├── export_qa_report.py          # Generator Excel (.xlsx) dari qa_results.json
│   ├── run_e2e.ps1                  # Pintasan 1 perintah (cek ADB, start Appium, pytest, Excel)
│   ├── appium-setup.txt             # Panduan cepat instalasi prasyarat Appium
│   ├── requirements.txt             # Appium-Python-Client, pytest, openpyxl
│   ├── qa_results.json              # Log hasil eksekusi pengujian terakhir (10/10 PASS)
│   └── Laporan_SQA_HousePrice_Mobile.xlsx
├── docs/                            # Git submodule → TI3G-PBL-House-Price/houseprice-docs
├── lib/
│   ├── main.dart                    # Inisialisasi ThemeController, AuthSession, PushNotificationService
│   ├── routes.dart                  # Peta rute publik & privat + Auth Gate onGenerateRoute
│   ├── core/                        # Konstanta, ApiClient, AuthSession, Push FCM, Tema, Widget bersama
│   └── features/                    # Fitur: auth, history, home, kpr, navigation, notification, onboarding, prediction, profile
├── test/                            # 7 berkas pengujian unit & widget Flutter (51 test cases)
├── analysis_options.yaml            # Aturan lint Dart/Flutter (`flutter_lints`)
└── pubspec.yaml                     # Manifest proyek & dependensi Flutter
```

---

## 👥 Ekosistem Repositori & Tim Pengembang

Bagian dari organisasi GitHub [**TI3G-PBL-House-Price**](https://github.com/TI3G-PBL-House-Price):
- [**`houseprice-mobile-app`**](https://github.com/TI3G-PBL-House-Price/houseprice-mobile-app) *(Repositori Ini)* — Aplikasi Mobile Flutter Android
- [**`houseprice-backend-ml`**](https://github.com/TI3G-PBL-House-Price/houseprice-backend-ml) — REST API Flask, PostgreSQL, XGBoost ML Service & Web Admin Console
- [**`houseprice-docs`**](https://github.com/TI3G-PBL-House-Price/houseprice-docs) — Dokumentasi terpusat (PRD, Arsitektur C4, OpenAPI 3.0, Design System, & Rencana Uji PMPL)
- [**`ml-model-testing`**](https://github.com/TI3G-PBL-House-Price/ml-model-testing) — Eksperimen & pelatihan model Machine Learning

**Kelompok 2 — Kelas TI-3G (D-IV Teknik Informatika, Politeknik Negeri Malang):**
- **Abdul Rahman Hanif Darmawan** (244107020232) — *Project Manager & QA Integration*
- **Muhammad Nuril Huda** (244107020004) — *ML & Networking Engineer*
- **Nurfinka Lailasari** (244107020211) — *QA Lead & Local Storage*
- **Naufal Abid Aurizky** (244107020212) — *Preprocessing & Business Logic*
- **Jasmine Nasywa Nabilah** (244107020119) — *Data Duplicate & Mobile UI*
