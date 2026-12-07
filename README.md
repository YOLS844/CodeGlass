# CodeGlass

Editor kode mini untuk Android bergaya **liquid glass** (Flutter).

## Fitur
- **Tab bar liquid glass** (Home · Proyek · Asisten AI). Tekan lama lalu geser untuk berpindah tab; di dalam proyek muncul tab **Keluar**.
- **Asisten AI** (API enrai, model Chatgpt / Deepseek / GLM): ceritakan proyek yang diinginkan, AI membuat semua file lalu tombol *Buka proyek*. Saat proyek terbuka, AI bisa mengubahnya.
- **Izin akses file HP**: proyek disimpan di `/storage/emulated/0/CodeGlass/Proyek` (Android 11+ lewat "Akses semua file").
- Bar simbol ringkas + tombol grid 4 kotak untuk menampilkan semua simbol.
- Tampilan abu-hitam netral tanpa blur berat (ringan & mulus), font Plus Jakarta Sans (UI) & JetBrains Mono (kode).
- Proyek **Website** (HTML + folder css/js/gambar) dengan **preview** langsung (tombol ▶ atau menu → "Preview website").
- Menjalankan **JavaScript / Node.js** (mode browser: `console`, `process`, `require('util'|'events')`) dan **Python** (Pyodide, butuh internet sekali).
- **Cek syntax error**: JS/Node (parser asli WebView), Python (Pyodide; fallback pemeriksaan dasar offline), JSON, CSS, HTML (tag + `<script>` inline).
- Cek otomatis saat mengetik, tombol cek manual, dan "Cek semua file".
- Pohon file dengan folder: buat/ganti nama/hapus (tekan lama), impor & ekspor **ZIP**.
- Syntax highlight, nomor baris, baris error ditandai merah, bar simbol cepat.

## Build APK lewat GitHub
1. Ekstrak zip ini, upload **semua isinya** ke repo GitHub baru (pastikan folder `.github` ikut).
2. Buka tab **Actions** → workflow **Build APK** (jalan otomatis saat push, atau klik *Run workflow*).
3. Setelah hijau, unduh `CodeGlass-apk` dari bagian **Artifacts**.
4. Buat tag `v1.0.0` untuk otomatis membuat GitHub Release berisi APK.

Folder `android/` dibuat otomatis oleh workflow (`flutter create`) dan izin INTERNET ditambahkan otomatis.

## Memakai Asisten AI
- API key sudah tertanam di aplikasi (`lib/config.dart`), tidak ada input key di UI.
- Tab **Asisten AI** → ikon pengaturan → pilih model (daftar diambil dari `GET /v1/models`) → Simpan.
- Ganti key saat build tanpa edit kode: `flutter build apk --release --dart-define=ENRAI_API_KEY=sk-enrai-...`
- Batas server: 20 permintaan/menit per key. Jaga repo tetap **private** karena key ada di source.

## Build App (APK lewat GitHub Actions)

Tab **Build App** memiliki dua pilihan utama:

- **Build Zip To App**: upload ZIP lalu pilih **Flutter** atau **Native Android**. Flutter ZIP harus berisi `pubspec.yaml` dan `lib/`; Native Android ZIP harus menyertakan `gradlew`, `settings.gradle`/`settings.gradle.kts`, dan modul Android yang bisa dibangun dengan `assembleRelease`.
- **Build Web To App**: masukkan URL website, nama aplikasi, dan upload foto/logo ikon. Aplikasi membuat wrapper WebView dan membangun APK.

Workflow `.github/workflows/build.yml` harus sudah tersedia di repository developer. Aplikasi mengirim `build-config.json` dan, untuk mode ZIP, `uploaded-project.zip`, lalu memantau GitHub Actions dan mengunduh artifact APK.

Kredensial GitHub disediakan developer saat kompilasi melalui `CODEGLASS_GITHUB_TOKEN`, `CODEGLASS_GITHUB_USERNAME`, dan `CODEGLASS_GITHUB_REPOSITORY` (format `owner/repo`). Token yang ditanam di APK bisa diekstrak; untuk distribusi publik gunakan backend proxy dengan token disimpan di server.

## Notifikasi
Izin notifikasi diminta saat pertama dibuka. Notifikasi muncul saat Asisten AI selesai/gagal dan saat build selesai/gagal (aplikasi harus masih berjalan di latar belakang).

## Batasan
- Font diunduh sekali dari Google Fonts lalu di-cache; saat pertama kali offline dipakai font sistem.
- Node.js asli tidak ada di Android; kode dijalankan di mesin JS WebView (modul seperti `fs`/`http` belum tersedia).
- `input()` Python tidak didukung. Package Python via Pyodide diunduh dari CDN.
- Highlight komentar/string multi-baris hanya per baris.


## CodeGlass 1.2.0 update

- Tab Pengaturan dengan identitas aplikasi, rating/ulasan lokal, dan tautan bantuan Telegram.
- Splash screen animasi dengan ikon CodeGlass.
- Build App menerima file ZIP proyek Flutter native (ZIP harus berisi `pubspec.yaml`, `lib/`, dan file sumber yang diperlukan); hasil APK dibangun melalui GitHub Actions.
- Ikon PNG pilihan saat build diterapkan ke launcher icon Android.
- Asisten AI diarahkan untuk mendukung proyek Flutter dan menyertakan kode tiap file dalam blok kode berlabel agar mudah disalin.

Catatan: ulasan pada versi ini masih lokal di perangkat/sesi, belum tersinkron ke semua pengguna. Sinkronisasi ulasan bersama membutuhkan backend/database. Preview native Flutter langsung di perangkat juga belum sama dengan menjalankan aplikasi Flutter; ZIP native ditujukan untuk proses build APK.


## Build App: ZIP / Website

Tab Build menyediakan **Build Zip To App** (Flutter atau Native Android) dan **Build Web To App** sesuai alur di atas. Workflow `.github/workflows/build.yml` harus tersedia di repository developer dan tidak perlu diunggah dari aplikasi.

Konfigurasi developer compile-time: `CODEGLASS_GITHUB_TOKEN`, `CODEGLASS_GITHUB_USERNAME`, dan `CODEGLASS_GITHUB_REPOSITORY` (format `owner/repo`). Contoh: `flutter build apk --release --dart-define=CODEGLASS_GITHUB_TOKEN=... --dart-define=CODEGLASS_GITHUB_USERNAME=... --dart-define=CODEGLASS_GITHUB_REPOSITORY=owner/repo`. Token yang ditanam di APK dapat diekstrak; untuk aplikasi yang didistribusikan ke publik, gunakan backend/proxy dengan token disimpan di server.
