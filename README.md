# Surat Jalan — Surat Keterangan Ditlantas (Flutter + SQLite)

Aplikasi Flutter untuk membuat **Surat Keterangan Ditlantas Polda Sumatera
Utara** (aplikasi "Surat Jalan"): isi formulir → surat terbit sebagai PDF A4
satu halaman → tersimpan otomatis di arsip lokal SQLite.

UI mengikuti prototipe UI/UX terakhir: **retro minimalis bersidebar** —
kertas krem, bingkai tinta tegas dengan bayangan offset, aksen merah bata
dan kuning, huruf Archivo + IBM Plex Mono.

## Fitur

- **Buat Surat** — varian **SJJ** (dengan barcode QR di kop) atau **SIJ**
  (tanpa barcode). Kolom pemohon: Nama (wajib), Pekerjaan, Alamat, No. KTP.
  Kolom kendaraan a–h: Nomor Polisi, Merek, Jenis, Nomor Rangka, Nomor
  Mesin, Warna, Atas Nama Kendaraan, Alamat Kendaraan. **Setelah surat
  berhasil dibuat, formulir otomatis kosong kembali** (semua kolom teks
  dibersihkan, varian kembali ke SJJ, mode nomor kembali ke Otomatis) dan
  nomor berikutnya yang tampil adalah nomor urut terbaru — siap untuk
  input surat selanjutnya.
- **Nomor otomatis** — berurutan per tahun, tampil `/ 001 / XI / 2026 /
  LANTAS`; tanggal cetak otomatis hari ini (Asia/Jakarta).
- **Nomor manual/custom** — mode "Manual" di form Buat Surat: nomor tampil
  ditulis bebas (terisi awal format otomatis sebagai contoh) dan dipakai
  apa adanya di dokumen & arsip. Surat manual **tidak memakan nomor urut
  otomatis**. **Ajukan Ulang selalu otomatis** (nomor terbaru).
- **PDF A4 satu halaman** persis format Surat Keterangan Ditlantas Polda
  Sumut: **kop seperti dokumen asli** — blok teks kop di **sisi kiri**
  halaman ("KEPOLISIAN NEGARA REPUBLIK INDONESIA" /
  "DAERAH {daerah}" / "DIREKTORAT LALU LINTAS" / alamat kantor) dengan
  teks **rata tengah di dalam bloknya** dan **garis bawah selebar blok
  kop saja** (220 pt, 1,2 pt) di antara baris direktorat dan alamat —
  alamat di bawah garis; **tidak ada garis selebar halaman** di bawah
  kop. Garis bawah judul "SURAT KETERANGAN" hanya selebar teks judul
  dan terpusat. Logo Polri tepat di **tengah
  halaman**, QR khusus
  SJJ di kanan atas kop dengan **logo Ditlantas di tengah QR** (koreksi
  error tinggi + bantalan putih, seperti barcode instansi), latar halaman
  **watermark asli** (pola Ditlantas pucat, lambang besar di tengah),
  bagian Dasar (UU 2/2002, UU 22/2009, PP 80/2012), data pemohon &
  kendaraan tebal, keperluan, blok tanda tangan dengan **gambar cap +
  tanda tangan asli bertumpuk**, catatan merah. Pratinjau, cetak, dan
  bagikan/simpan dari aplikasi (paket `pdf` + `printing`) — pratinjau
  memakai pembuat PDF yang sama, jadi tampilannya identik.
- **Arsip (SQLite/sqflite)** — grup per bulan, pencarian semua kolom
  (ketik "mangga" menemukan alamat Jl. Mangga), aksi per surat: Lihat PDF,
  Bagikan/Simpan PDF, **Ajukan Ulang** (nomor terbaru + tanggal hari ini),
  Hapus (dengan konfirmasi).
- **Pengaturan** (tampil untuk kedua peran, isi berbeda per peran) —
  **kop surat** (khusus superadmin): Nama Daerah
  (bawaan `SUMATERA UTARA`, dirender "DAERAH SUMATERA UTARA") dan Alamat
  Kantor (bawaan `Jl. Putri Hijau No. 14 Medan 20111`); **penandatangan**
  (kedua peran): nama penandatangan, pangkat/NRP, jabatan, baris a.n., dan
  kota tempat dikeluarkan. Semua tersimpan di SQLite (tabel
  `pengaturan`) dan langsung dipakai surat berikutnya.
- **Aset dokumen** — lima aset resmi (Logo Polri, Logo Ditlantas, Logo
  Cap/Stempel, Tanda Tangan, Background Watermark) terolah dari berkas
  asli menjadi PNG bersih dan tersimpan sebagai aset bawaan di
  `assets/dokumen/`. Tiap aset bisa diganti dengan gambar
  sendiri (pratinjau thumbnail, tombol Ganti & Kembalikan Bawaan) —
  aset **Tanda Tangan boleh diganti kedua peran**, empat aset lainnya
  khusus superadmin;
  unggahan disalin ke direktori dokumen aplikasi, path-nya disimpan di
  tabel pengaturan, dan PDF memakai aset aktif (unggahan bila ada,
  bawaan bila tidak). Format gambar divalidasi dari magic bytes
  (PNG/JPEG/GIF/BMP/WebP) — berkas non-gambar ditolak.
- **Login username + kata sandi** (akun lokal di tabel `users`, tanpa
  server) — kata sandi hanya disimpan sebagai **hash SHA-256** (paket
  `crypto`). Sesi login tersimpan (id pengguna di tabel `pengaturan`),
  jadi aplikasi langsung masuk selama sesi ada; aksi **Keluar** ada di
  sidebar/menu akun. Sidebar menampilkan nama + peran pengguna yang
  masuk, plus dialog **Ganti Kata Sandi** (kedua peran boleh; kata sandi
  lama diverifikasi). Akun dummy bawaan (seed saat database pertama
  dibuat — **ganti sandinya setelah pemakaian awal**). Akun dummy ini
  **hanya terdokumentasi di README ini** — layar login tidak menampilkan
  keterangan/petunjuk akun contoh apa pun:

  | Username | Kata sandi | Peran | Nama tampil |
  | --- | --- | --- | --- |
  | `superadmin` | `superadmin123` | superadmin | Superadmin |
  | `admin` | `admin123` | admin | Admin |

- **Visibilitas menu & seksi sesuai peran** — kedua peran melihat semua
  menu (Beranda, Buat Surat, Arsip, Pengaturan di sidebar, rail, drawer,
  navigasi bawah), tetapi **isi halaman Pengaturan berbeda**: admin hanya
  melihat seksi **Penandatangan**, **Aset Tanda Tangan** (khusus aset
  TTD), dan **Database**; seksi Kop Surat dan empat aset lainnya **tidak
  dirender sama sekali** untuk admin. Superadmin melihat semua seksi.
  Pemeriksaan peran juga ditegakkan di lapisan Bloc (pertahanan
  berlapis): simpan penandatangan, ganti aset TTD, serta ekspor & impor
  database diizinkan kedua peran; simpan kop surat & ganti aset selain
  TTD ditolak bila dipanggil admin.
- **Ekspor / impor database** (di Pengaturan, kedua peran) — Ekspor
  menyalin file SQLite aktif menjadi `surat_jalan_backup.db` atau dump
  teks `surat_jalan_dump.sql`, lalu dibagikan/disimpan. Impor: memilih
  berkas .db → divalidasi (header SQLite + tabel `surat` ada) → dialog
  peringatan menimpa semua data → file diganti, koneksi dibuka ulang,
  semua Bloc (termasuk sesi login) dimuat ulang.
- **Logo aplikasi** — perisai navy + jalan emas + dokumen (generik untuk
  Ditlantas mana pun) di `assets/app_logo/logo_aplikasi.png`; menjadi ikon
  launcher Android (termasuk ikon adaptif) dan tampil di header sidebar
  serta Beranda.
- **Beranda ringkas** — fungsi utama satu kalimat, alur 4 langkah
  (Isi Data → Pilih SJJ/SIJ → Pratinjau & Unduh → Masuk Arsip), kartu nomor
  berikutnya & tanggal hari ini.

## Navigasi

| Layar | Tampilan |
| --- | --- |
| PC / layar lebar (≥1024dp) | Sidebar tetap 264px di kiri |
| Tablet (600–1023dp) | NavigationRail ikon + label |
| HP (<600dp) | Drawer dari tombol menu + navigasi bawah |

Menu sama untuk kedua peran: Beranda, Buat Surat, Arsip (lencana
jumlah surat), Pengaturan — khusus isi Pengaturan yang dibatasi per
peran (lihat Fitur). Sebelum masuk,
tampil **layar Login** (logo aplikasi + form username/kata sandi + pesan
kesalahan yang jelas bila salah; tanpa keterangan akun contoh).

## Arsitektur

Pola **flutter_bloc** berlapis: `Widget → Bloc → Service → Repository →
Datasource (sqflite)`.

```
lib/
  main.dart                  Titik masuk; merakit datasource → repository → service
  app.dart                   Provider Bloc/Repository + shell navigasi sidebar
  core/
    theme/retro_theme.dart   Tema retro minimalis (warna, Archivo, IBM Plex Mono)
    utils/format_id.dart     Waktu Asia/Jakarta, angka Romawi, format nomor/tanggal
    database/app_database.dart  Skema SQLite v3 (surat, pengaturan, users + seed akun dummy)
  data/
    models/                  Surat (mode otomatis/manual), Pengaturan (termasuk kop), Pengguna & PeranPengguna, AsetDokumen
    datasources/             SuratLocalDatasource, PengaturanLocalDatasource, PenggunaLocalDatasource (sqflite)
    repositories/            SuratRepository (penomoran, ajukan ulang), PengaturanRepository, AuthRepository (login, sesi, ganti sandi)
    services/
      pdf_service.dart       Pembuat dokumen PDF (paket pdf), kop blok kiri (teks rata tengah di blok) + logo tengah + QR berlogo, memakai byte aset aktif
      aset_service.dart      Muat/simpan aset dokumen (bawaan ↔ unggahan), validasi magic bytes
      database_service.dart  Ekspor .db/.sql, validasi & impor database
  features/
    auth/                    AuthBloc + halaman Login username/kata sandi
    beranda/                 Halaman Beranda ringkas
    surat/                   Bloc + formulir Buat Surat (mode nomor otomatis/manual) + pratinjau PDF
    arsip/                   Bloc + daftar arsip berkelompok & pencarian
    pengaturan/              Bloc (pengaturan, aset, database) + halaman Pengaturan berseksi per peran
  widgets/
    kartu_kertas.dart        Kartu kertas retro (bingkai tinta + bayangan offset)
    menu_aplikasi.dart       Daftar menu aplikasi (sama untuk kedua peran; pembatasan ada di isi Pengaturan)
test/
  format_id_test.dart            Romawi, format nomor, tanggal, zona WIB
  surat_repository_test.dart     Penomoran, ajukan ulang, pencarian, pengaturan (DB in-memory)
  pdf_service_test.dart          PDF SJJ & SIJ valid 1 halaman; kop "REPUBLIK" + daerah/alamat custom; QR berlogo
  buat_surat_page_test.dart      Formulir + validasi Nama wajib + form kosong lagi setelah surat dibuat
  beranda_page_test.dart         Beranda ringkas + alur + kartu nomor
  nomor_manual_test.dart         Nomor manual tidak memakan urut; ajukan ulang tetap otomatis
  auth_repository_test.dart      Seed akun dummy, login benar/salah, hash sandi bukan plaintext, sesi & ganti sandi
  menu_peran_test.dart           Daftar menu per peran + widget shell per sesi; login tanpa keterangan akun dummy
  pengaturan_page_test.dart      Isi Pengaturan per peran: admin hanya Penandatangan + aset TTD + Database; superadmin lengkap
  pengaturan_bloc_test.dart      Gerbang peran di Bloc: kop & aset non-TTD ditolak untuk admin; penandatangan, TTD, impor DB boleh
  aset_database_service_test.dart  Magic bytes gambar, header SQLite, skema v3 (tabel users) & migrasi v1→v3
  pdf_aset_test.dart             PDF memakai aset asli (logo, cap, ttd, watermark) & nama berkas nomor manual
```

Paket utama: `flutter_bloc`, `equatable`, `sqflite` (+ `sqflite_common_ffi`
untuk test), `pdf`, `printing`, `google_fonts`, `intl`, `path`,
`path_provider`, `crypto`, `file_picker`, `share_plus`. Ikon launcher
dibangkitkan dengan `flutter_launcher_icons` (dev).

## Menjalankan

```bash
export PATH="$HOME/flutter-sdk/flutter/bin:$PATH"   # sesuaikan lokasi SDK Flutter
flutter pub get
flutter run
```

Verifikasi:

```bash
flutter analyze   # bersih
flutter test      # 57 test hijau
```

## Build APK

Android SDK terpasang persisten di `~/android-sdk` (platform-tools,
platform android-35 & 36, build-tools 35.0.0 & 36.0.0, cmdline-tools),
JDK 17 di `~/jdk-17`.

```bash
export JAVA_HOME=~/jdk-17
export ANDROID_HOME=~/android-sdk
flutter config --android-sdk ~/android-sdk
flutter config --jdk-dir ~/jdk-17
flutter build apk --release
```

Hasil build: `build/app/outputs/flutter-apk/app-release.apk` (61,5 MB),
dan salinan siap kirim di **`SuratJalan.apk`** (root project ini). APK
release ditandatangani dengan kunci debug bawaan Flutter — cukup untuk
distribusi uji; untuk rilis resmi buat keystore sendiri dan atur
`signingConfig` di `android/app/build.gradle.kts`. NDK r28c terpasang di
`~/android-sdk/ndk`. Label aplikasi Android: "Surat Jalan".

Catatan lingkungan VM ini (khusus mesin agent, abaikan di mesin lain):
jaringan Java di VM ini bermasalah lewat proxy egress (TLS direset,
tunneling sdkmanager gagal, socket IPv6 loopback daemon Gradle mati), jadi
paket SDK dipasang manual via curl, Gradle memakai `GRADLE_USER_HOME=
~/workspace/.tmp/gradle-home` (persisten; `/root` terhapus saat VM restart)
dengan mirror Maven lokal + truststore CA proxy, dan JVM perlu
`JAVA_TOOL_OPTIONS=-Djava.net.preferIPv4Stack=true ...`. Di mesin normal
cukup langkah standar di atas. (Catatan build 2026-11-12 malam: wrapper
Gradle pernah menghitung hash direktori distribusi yang berbeda dari
distribusi `gradle-9.3.1-all` yang sudah terunduh di
`GRADLE_USER_HOME/wrapper/dists/` sehingga mencoba unduh ulang dan gagal
TLS — solusinya salin isi folder distribusi lengkap ke folder hash yang
diminta wrapper dan buat berkas penanda `.ok`.)
