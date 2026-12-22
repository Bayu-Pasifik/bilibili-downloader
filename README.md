# Bilibili Downloader

Aplikasi desktop Windows untuk menyimpan video Bilibili untuk ditonton secara offline. Memakai [yt-dlp](https://github.com/yt-dlp/yt-dlp) dan [FFmpeg](https://ffmpeg.org/) sebagai mesin download. Untuk pemakaian pribadi.

## Fitur

- Link `bilibili.com`, `b23.tv`, atau ID `BV…`/`av…`
- Tempel beberapa link sekaligus (maksimal 20)
- Minimize ke tray (opsional)
- Seret link dari browser ke jendela aplikasi
- Link yang baru disalin ditawarkan otomatis (bisa dimatikan)
- Pilih kualitas video atau audio saja
- Format video MP4 atau MKV; audio MP3 atau M4A asli
- Video multi-part: pilih part yang mau diunduh
- Link koleksi/seri atau daftar video channel (maksimal 200 video); video multi-part di dalamnya diunduh semua part-nya
- Subtitle (`.srt`, butuh login) dan danmaku (`.xml` dan `.ass`) sebagai file terpisah
- Pola nama file bisa dipilih
- Subfolder per koleksi/channel (opsional)
- Batas kecepatan download
- Simpan gambar cover (opsional)
- Hapus item antrean atau bersihkan yang selesai
- Antrean dengan progress, jeda, batal, dan ulangi (bawaan 2 bersamaan, bisa diatur 1 sampai 5)
- Download yang belum selesai dilanjutkan saat aplikasi dibuka lagi
- Notifikasi Windows saat download selesai atau gagal
- Buka hasil langsung dari antrean atau riwayat
- Unduh lagi dan buka halaman video dari riwayat; video yang sudah pernah diunduh ditandai
- Jeda, lanjutkan, batalkan, atau ulangi seluruh antrean; atur urutan giliran
- Coba ulang otomatis (2 kali) saat koneksi terganggu
- Jadwalkan antrean, atau matikan PC setelah selesai (tidak diingat bila aplikasi ditutup)
- Perkiraan ukuran file dan peringatan bila disk hampir penuh
- Progress keseluruhan di ikon taskbar
- Pilih codec video (H.264, HEVC, AV1)
- Unduh rentang waktu tertentu (file utuh diunduh dulu lalu dipotong)
- Tanam judul, cover, chapter, dan subtitle ke dalam file
- Proxy untuk yt-dlp
- Pantau koleksi dan cek video barunya (200 video pertama)
- Cari video dari dalam aplikasi (10 hasil), atau buka pencarian di browser
- Hanya satu jendela aplikasi yang berjalan
- Riwayat download yang tersimpan antar sesi dan bisa dicari
- Folder tujuan dan kualitas bawaan bisa diatur
- Cek dan pasang versi baru dari Pengaturan (hanya versi installer)
- Login dengan QR, file `cookies.txt`, atau Firefox (Pengaturan)

## Persiapan

```
winget install yt-dlp.yt-dlp
winget install Gyan.FFmpeg
```

Aplikasi mencari keduanya di path yang dipilih pada Pengaturan, folder `bin\` di sebelah `.exe`, `PATH`, lalu alias WinGet.

Bila download yang biasanya berhasil mulai gagal, perbarui `yt-dlp` lewat tombol "Perbarui" di Pengaturan.

## Menjalankan dan build

Butuh Flutter dan Visual Studio Build Tools (beban kerja C++ desktop).

```
flutter pub get
flutter run -d windows
flutter build windows --release
```

Hasil build ada di `build\windows\x64\runner\Release\`. Salin seluruh folder itu, bukan hanya `.exe`.

Untuk installer dan zip portable (butuh [Inno Setup 6](https://jrsoftware.org/isinfo.php)):

```
powershell -ExecutionPolicy Bypass -File tool\package.ps1
```

Hasilnya di `build\dist\`. `yt-dlp`, `ffmpeg`, dan `ffprobe` dari `PATH` ikut disertakan; tambahkan `-NoTools` untuk melewatinya.

Rilis versi baru: naikkan `version` di `pubspec.yaml` dan `appVersion` di `lib/services/app_updater.dart`, jalankan `package.ps1`, lalu unggah hanya installer update:

```
gh release create v1.1.0 build\dist\BilibiliDownloader-1.1.0-update.exe
```

## Test

```
flutter analyze
flutter test
flutter test test/live_test.dart --dart-define=LIVE=true
flutter test integration_test -d windows
```

Dua baris terakhir mengakses Bilibili sungguhan, jadi butuh internet, `yt-dlp`, dan `ffmpeg`. Jalankan hanya saat tidak ada proses `yt-dlp` atau `ffmpeg` lain.

## Batasan

- Kualitas premium dan subtitle butuh login. Cookies Chrome/Edge tidak didukung; `cookies.txt` berisi sesi akunmu, jangan dibagikan.
- Video yang dibatasi wilayah atau sudah dihapus tidak bisa diunduh.
- Hanya diuji di Windows 11.

## Dokumen

[PRD](docs/PRD.md) · [Design](docs/DESIGN.md) · [Task](docs/Task.md)
