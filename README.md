# 📱 Mobile Scanner - Aplikasi Scanner Check-in Event

Aplikasi **Mobile Scanner** adalah solusi berbasis Flutter yang dirancang khusus untuk tim *Event Organizer (EO)*, gatekeeper, dan petugas di lapangan untuk melakukan pemindaian (scan) QR Code tiket penonton secara cepat, akurat, dan real-time.

Aplikasi ini terhubung langsung ke backend server Laravel untuk memverifikasi keabsahan tiket, memproses *check-in* (baik secara penuh maupun sebagian / *partial check-in*), serta menampilkan statistik kehadiran secara statistik & riwayat log *check-in* terbaru.

---

## 🚀 Fitur Utama

### 1. 🔐 Authentikasi & Keamanan Staff
- **Login Staff / Operator**: Autentikasi berbasis token JWT / Bearer Token Sanctum.
- **Auto Auto-Login / Token Persistence**: Menyimpan sesi login menggunakan `SharedPreferences` sehingga petugas tidak perlu login ulang saat aplikasi dibuka kembali.
- **Logout & Sesi Aman**: Fitur keluar dari akun kapan saja untuk keamanan gatekeeper.

### 2. 📷 Pemindai QR Code (QR Scanner)
- **Kamera Real-time**: Menggunakan pustaka `mobile_scanner` dengan kontrol kamera cerdas (Flash/Senter ON-OFF & Switch Kamera depan/belakang).
- **Validasi Tiket Otomatis**: Memvalidasi QR Token secara instan begitu terdeteksi oleh kamera.
- **Multi-Status Detection**:
  - **VALID**: Tiket valid & siap di-check-in.
  - **ALREADY_USED**: Tiket sudah pernah dipakai (menampilkan info waktu & jumlah check-in sebelumnya).
  - **INVALID**: Tiket tidak terdaftar atau tidak ditemukan di sistem.

### 3. 🎯 Dukungan Partial Check-in & Mode Booking
- **Booking Mode Support**:
  - **Mode Meja (Table Booking)**: Menampilkan nama meja (misal: *Meja DUMMY-2-VVIP*) dan total kapasitas kursi meja tersebut.
  - **Mode Eceran (Seat Booking)**: Menampilkan nomor kursi spesifik penonton.
- **Partial Check-in (Cek-in Sebagian)**:
  - Petugas dapat memasukkan jumlah peserta yang hadir saat ini jika belum datang semua (misal: hadir 3 dari 10 orang).
  - Menghitung sisa kursi yang belum di-check-in secara otomatis.

### 4. 📊 Dashboard Stats & Live Log Check-in
- **Statistik Penonton Real-Time**:
  - **Ringkasan Event**: Menampilkan nama event, tanggal, total kursi, ketersediaan, kursi terjual, dan persentase *Check-in Rate*.
  - **Status Per Meja / Kategori**: Informasi detail jumlah kursi *Sold* dan *Checked-in* untuk tiap meja/kategori.
- **Log Cek-in Terbaru**:
  - Menampilkan daftar transaksi check-in terbaru yang diurutkan dari yang teraktif/terbaru.
  - **Smart Badge Status**:
    - 🟢 **`✓ LENGKAP (X/X)`**: Jika semua peserta/kursi sudah masuk (100%).
    - 🟠 **`SISA X KURSI`**: Badge oranye menonjol jika baru partial check-in.
  - **Client-side Fallback Derivation**: Jika server backend belum mengirim data recent log, aplikasi secara cerdas memproses *derivation* dari array data meja agar log tetap tampil akurat di perangkat mobile.

### 5. 🔄 Auto-Refresh & Kontrol Koneksi
- **Periodic Auto-Refresh**: Pembaruan otomatis statistik data setiap **5 detik** di latar belakang.
- **Manual Pull-to-Refresh & Retrying**: Kemampuan memperbarui data secara manual jika koneksi internet petugas sempat terputus.

---

## 🛠️ Teknologi & Packages

Aplikasi dikembangkan menggunakan Flutter SDK dan Dart dengan arsitektur yang bersih:

| Komponen / Library | Versi | Fungsi |
|---|---|---|
| **Flutter SDK** | `>=3.11.5` | Framework UI Lintas Platform |
| **mobile_scanner** | `^6.0.4` | Integrasi Pemindai Kamera QR Code native |
| **dio** | `^5.8.0` | Client HTTP Async untuk komunikasi API backend |
| **shared_preferences** | `^2.5.2` | Penyimpanan lokal untuk Token & Sesi Staff |
| **provider** | `^6.1.2` | Manajemen State & Dependency Injection |

---

## 📂 Struktur Proyek

```text
mobile-scanner/
├── android/                   # Konfigurasi Build Native Android (Gradle, Kotlin)
├── ios/                       # Konfigurasi Native iOS (Info.plist, Permissions)
├── lib/
│   └── main.dart              # Logika Utama (Auth, Scanner Tab, Stats Tab, UI Components)
├── pubspec.yaml               # Dependensi & Aset Proyek
└── README.md                  # Dokumentasi Proyek
```

---

## 📋 Jalur Integrasi API (Backend Endpoints)

Aplikasi mobile ini berkomunikasi dengan backend Laravel via endpoint RESTful berikut:

1. **`POST /api/login`** — Login petugas/gatekeeper & mendapatkan auth token.
2. **`GET /api/scanner/stats`** — Mengambil data statistik event, status meja, dan riwayat log check-in terbaru.
3. **`POST /api/scanner/validate`** — Memeriksa status QR token (`qr_token`) dan mengambil rincian nama tamu, nama meja/kursi, serta sisa kuota check-in.
4. **`POST /api/scanner/checkin`** — Eksekusi proses check-in peserta dengan parameter `qr_token` dan `check_in_count`.

---

## 💻 Cara Menjalankan Aplikasi (Getting Started)

### Prasyarat:
- Flutter SDK (Versi `>= 3.11.5`)
- Android Studio / VS Code dengan Ekstensi Flutter & Dart
- Perangkat Android/iOS fisik (disarankan untuk menguji kamera QR) atau Emulator

### Langkah-langkah:

1. **Clone / Buka Proyek**:
   ```bash
   cd "d:\PT PREMIER\Side Project\mobile-scanner"
   ```

2. **Unduh Dependensi**:
   ```bash
   flutter pub get
   ```

3. **Jalankan Aplikasi di Perangkat**:
   ```bash
   # Jalankan pada perangkat fisik / emulator terhubung
   flutter run
   ```

4. **Build APK Release (Siap Pakai untuk Staff)**:
   ```bash
   flutter build apk --release --no-tree-shake-icons
   ```
   *Output APK akan berada di:* `build/app/outputs/flutter-apk/app-release.apk`

