# CampusReport

CampusReport menghubungkan aplikasi Flutter ke API Node.js dan SQLite. Mahasiswa melaporkan kerusakan fasilitas. Petugas memantau antrean dan mencatat progres perbaikan.

## Demo P14

Gunakan Flutter 3.47.6 dan Node.js 22.14 atau versi 22 yang lebih baru. Modul HTTP dan SQLite tersedia di Node.js. Buka terminal di folder `pubspec.yaml`.

```bash
flutter pub get
flutter build web --no-web-resources-cdn
node server/index.mjs
```

Buka [CampusReport lokal](http://127.0.0.1:8787). Saat versi web sudah tersedia di `build/web`, cukup jalankan `node server/index.mjs`. Untuk mode pengembangan, jalankan API dan gunakan terminal kedua untuk `flutter run -d chrome`.

| Peran | Email lokal | Kata sandi demo lokal |
| --- | --- | --- |
| Mahasiswa | `mahasiswa@demo.campus` | `campus123` |
| Petugas | `petugas@demo.campus` | `campus123` |

1. Masuk sebagai **Mahasiswa**, pilih **Buat laporan baru**, isi formulir, lalu tekan **Kirim Laporan Fasilitas**. Buka **Lihat laporan** di pesan konfirmasi.
2. Periksa nomor laporan, edit deskripsi, lalu cari laporan tersebut di Beranda. Gunakan angka status atau tombol filter untuk menyaring hasil.
3. Buka tab kedua sebagai **Petugas**. Tekan **Lihat antrean**, buka laporan, lalu pilih **Tandai Diproses** dan **Tandai Selesai**.
4. Kembali ke **Laporan Saya** di tab mahasiswa. Gunakan tombol muat ulang untuk melihat waktu perubahan dan riwayat status. Pemilik laporan juga bisa menghapusnya melalui dialog konfirmasi.
5. Tekan **Keluar Akun** dari Profil. Data laporan tetap ada saat aplikasi atau server dijalankan ulang.

## Layanan dan keamanan

- Server memakai `127.0.0.1:8787` dan `server/campus.sqlite`. Variabel lingkungan `HOST`, `PORT` dan `DB_PATH` mengatur konfigurasi ini. Data contoh dibuat satu kali untuk basis data baru.
- Server memverifikasi kata sandi dengan scrypt dan salt acak. Login menghasilkan token acak yang disimpan di memori aplikasi, berlaku maksimal delapan jam dan dicabut saat logout. Memuat ulang halaman atau memulai ulang server memerlukan login ulang.
- Semua operasi laporan memerlukan token. Server mengambil identitas dan peran dari sesi, memeriksa kepemilikan, membatasi percobaan login, memvalidasi kolom serta menolak perubahan dengan versi lama. Kunci pengiriman mencegah laporan ganda saat permintaan yang sama diulang.
- Untuk server di luar komputer lokal, gunakan HTTPS melalui reverse proxy, tetapkan `WEB_ORIGIN` sesuai asal situs, serta `STUDENT_PASSWORD` dan `STAFF_PASSWORD` yang berbeda, masing-masing minimal 12 karakter. Masukkan nilainya lewat lingkungan server. Situs hasil build menggunakan jalur `/api` pada origin situs. Untuk API terpisah, gunakan `--dart-define=API_URL=https://domain-kampus/api` saat menjalankan atau membangun aplikasi.
- Di Android dan iOS, notifikasi lokal muncul pada perangkat yang mengirim laporan atau memperbarui status jika pengguna mengizinkan. Di web, aplikasi menampilkan pesan di layar. Data dari perangkat lain diperbarui saat membuka tab laporan, kembali ke aplikasi, menarik daftar ke bawah, atau menekan tombol muat ulang.

## Perangkat pengujian

Jalankan API terlebih dahulu. Emulator Android debug mengarah ke `10.0.2.2:8787`. Untuk ponsel Android melalui USB, jalankan `adb reverse tcp:8787 tcp:8787`, lalu `flutter run --dart-define=API_URL=http://127.0.0.1:8787/api` dan masukkan akun lokal secara manual. Simulator iOS memakai `127.0.0.1:8787`. Untuk iPhone fisik dan rilis seluler, gunakan alamat API HTTPS.

```bash
node --test server/api.test.mjs
flutter analyze
flutter test
```

## Setup Android di Windows atau macOS

1. Instal Git dan Flutter SDK. Tambahkan folder `flutter/bin` ke PATH. Buka folder project di Android Studio atau VS Code dan pasang ekstensi Flutter/Dart.
2. Di Android Studio, buka **SDK Manager**. Instal Android SDK Platform 36, Build-Tools, Command-line Tools, dan Platform-Tools. Untuk emulator, pasang Android Emulator dan pilih system image sesuai arsitektur laptop lewat **Device Manager**.
3. Jalankan perintah berikut. Ganti `DEVICE_ID` dengan ID emulator atau ponsel dari `flutter devices`. Untuk memakai ponsel Android, aktifkan USB debugging dan izinkan sambungan di ponsel.

```bash
flutter --version
flutter doctor -v
flutter doctor --android-licenses
flutter pub get
flutter devices
flutter run -d DEVICE_ID
```

Lihat [panduan Android Flutter](https://docs.flutter.dev/platform-integration/android/setup) jika `flutter doctor` menandai setup Android.

## Setup iOS di macOS

1. Instal Xcode, selesaikan setup pertama, lalu pastikan `flutter doctor -v` mengenali Xcode. Unduh runtime iOS Simulator dari pengaturan komponen Xcode.
2. Nyalakan simulator dengan `open -a DeviceHub` pada Xcode 27 atau `open -a Simulator` pada Xcode 26 dan sebelumnya.
3. Jalankan perintah berikut dengan ID simulator dari `flutter devices`.

```bash
flutter doctor -v
flutter pub get
flutter devices
flutter run -d DEVICE_ID
```

Untuk iPhone fisik, atur **Signing & Capabilities** pada target Runner di Xcode dengan Apple Developer Team milikmu. Gunakan ID bundle unik bila diperlukan. Anggota Windows dapat memakai Android atau Chrome. Lihat [panduan iOS Flutter](https://docs.flutter.dev/platform-integration/ios/setup).

## Arsitektur P14

```text
lib/
  main.dart         + MultiProvider, titik masuk dan pergantian layar berdasarkan sesi
  app/              + tema Material 3 dan format tanggal/ikon
  data/models/      + model pengguna, laporan, dan riwayat status
  data/services/    + klien API dan notifikasi lokal
  state/            + AuthStore dan ReportStore berbasis ChangeNotifier
  ui/
    auth/           + login melalui API
    shell/          + navigasi utama
    home/           + daftar, pencarian, dan filter
    detail/         + detail, riwayat, dan aksi status
    form/           + tambah dan edit laporan
    tracking/       + ringkasan dan daftar laporan yang dipantau
    profile/        + profil dan logout
    widgets/        + komponen yang dipakai lintas layar
server/             + API HTTP, sesi, validasi, SQLite, dan tes integrasi
test/               + widget test alur mahasiswa dan petugas
```

UI membaca AuthStore dan ReportStore melalui Provider. CampusApi mengirim permintaan HTTP. Server memeriksa hak akses dan menyimpan perubahan beserta riwayat status dalam transaksi SQLite.

## Kolaborasi GitHub untuk lima anggota

### Pemilik repo

Buat repo **private** kosong bernama `campus-report` di GitHub. Biarkan opsi inisialisasi README, lisensi, dan gitignore kosong karena project ini sudah punya file sendiri. Buka terminal di folder project, lalu ganti `OWNER` dengan username atau organisasi pemilik repo.

```bash
git init -b main
git add .
git commit -m "Add CampusReport Flutter starter"
git remote add origin https://github.com/OWNER/campus-report.git
git push -u origin main
git switch -c develop
git push -u origin develop
```

Undang empat anggota lain lewat **Settings → Collaborators → Add people**. Masing-masing anggota menerima undangan sebelum clone. Gunakan login GitHub saat Git meminta akses. [Panduan undangan kolaborator GitHub](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/repository-access-and-collaboration/inviting-collaborators-to-a-personal-repository)

### Semua anggota

```bash
git clone https://github.com/OWNER/campus-report.git
cd campus-report
git switch develop
flutter pub get
node server/index.mjs
```

Di terminal kedua, jalankan `flutter run -d chrome`.

Pembagian berikut bisa langsung dipakai atau disesuaikan dengan anggota kelompok.

| Anggota | Tanggung jawab | Branch |
| --- | --- | --- |
| 1 | Daftar, pencarian, detail, dan komponen UI | `feature/home-detail` |
| 2 | Model data dan integrasi backend | `feature/backend` |
| 3 | Form, CRUD, dan rencana integrasi foto | `feature/report-crud` |
| 4 | Login, profil, dan sesi | `feature/auth-profile` |
| 5 | Pelacakan status, notifikasi lokal, dan QA | `feature/tracking-qa` |

Contoh untuk anggota yang mengerjakan login.

```bash
git switch develop
git pull --ff-only origin develop
git switch -c feature/auth-profile
# Kerjakan fitur, lalu cek project.
flutter analyze
flutter test
git add lib test
git commit -m "Improve demo login and profile"
git push -u origin feature/auth-profile
```

Buka pull request dari branch fitur ke `develop`. Tulis perubahan dan hasil tes yang benar-benar dijalankan. Minta satu anggota meninjau perubahan sebelum merge. Saat demo gabungan sudah stabil, buka pull request `develop` → `main`. Simpan `pubspec.lock` dalam Git. File SDK lokal dan hasil build sudah tercakup dalam `.gitignore`.
