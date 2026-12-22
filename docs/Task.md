# Task: Bilibili Downloader

Acuan: [PRD.md](PRD.md), [DESIGN.md](DESIGN.md). Dikerjakan berurutan; satu fase selesai dan lolos verifikasi sebelum lanjut.

## Fase 0: Validasi

- [x] **T0** Pasang `yt-dlp` (`winget install yt-dlp.yt-dlp`). Jalankan perintah di DESIGN bagian 4 pada video biasa, multi-part, dan `b23.tv`. Simpan JSON, keluaran progress, dan pesan error sebagai fixture di `test/fixtures/`. Catat kualitas maksimum tanpa login.

Verifikasi: satu file MP4 bervideo dan beraudio berhasil diunduh dari terminal.

## Fase 1: Fondasi

- [x] **T1** `git init`, commit kondisi awal.
- [x] **T2** Tambah dependensi, buat struktur folder, ganti template counter dengan kerangka aplikasi dan tema.
- [x] **T3** `url_validator.dart` + test.
- [x] **T4** `binary_locator.dart` + test (F7).

Verifikasi: `flutter analyze` dan `flutter test` bersih.

## Fase 2: Mesin download

- [x] **T5** Model data dan parsing JSON metadata + test.
- [x] **T6** `progress_parser.dart` + test.
- [x] **T7** `error_mapper.dart` + test (F8).
- [x] **T8** `ytdlp_service.dart`: analisis, download, batal + test penyusunan argumen.

Verifikasi: semua test lolos memakai fixture dari T0.

## Fase 3: Antarmuka

- [x] **T9** `analyze_controller`, kolom URL, kartu video (F1, F2).
- [x] **T10** Daftar part (F3).
- [x] **T11** `queue_controller`: batas 2 bersamaan, batal, ulangi (F4, F5) + test.
- [x] **T12** Tampilan antrean.
- [x] **T13** Halaman Pengaturan dan `settings_store` (F6).
- [x] **T14** Banner dependensi hilang dan keadaan error (F7, F8).

Verifikasi: widget test lolos; aplikasi dijalankan dengan `flutter run -d windows`.

## Fase 4: Perapian

- [x] **T15** Uji manual sesuai DESIGN bagian 10, perbaiki temuan.
- [x] **T16** Nama aplikasi, ikon, ukuran jendela minimum.
- [x] **T17** README: cara pasang dependensi, menjalankan, dan build.
- [x] **T18** `flutter build windows --release`, coba `.exe` hasilnya.

## Fase 5: v1.1 (setelah MVP disetujui)

- [x] Cookies/login
- [x] Subtitle dan danmaku
- [x] Riwayat download
- [x] Update `yt-dlp` dari aplikasi
- [x] Installer dengan binary bawaan dan zip portable

## Fase 6: Penyempurnaan

- [x] Judul part asli
- [x] Antrean bertahan setelah aplikasi ditutup
- [x] Notifikasi selesai/gagal
- [x] Buka file langsung
- [x] Koleksi/seri dan video channel (belum diuji ke Bilibili)
- [x] Danmaku ke `.ass`
- [x] Tempel banyak link
- [x] Semua part video multi-part di koleksi/channel
- [x] Jumlah download bersamaan bisa diatur
- [x] Update aplikasi dari Pengaturan
- [x] ID aplikasi `com.example` diganti (data lama disalin)

## Fase 7: v1.3

- [x] Satu instance saja
- [x] Link sumber di riwayat dan tanda sudah diunduh
- [x] Aksi massal, urutan antrean, coba ulang otomatis
- [x] Codec, perkiraan ukuran, cek ruang disk, progress taskbar (tampilannya belum dilihat langsung)
- [x] Potong rentang waktu, tanam info ke file, proxy
- [x] Jadwal dan matikan PC (perintah shutdown asli belum dijalankan)
- [x] Pantau koleksi
- [x] Pencarian video di dalam aplikasi

## Catatan hasil

**T0 (22 Desember 2026, `yt-dlp` 2026.12.12, `ffmpeg` 9.0)**

- Video biasa, multi-part, dan `b23.tv` berhasil dianalisis. Unduhan MP4 480p (H.264 + AAC) dan MP3 berhasil.
- Tanpa login, format sampai 1080p tersedia pada video yang diuji.
- Entry multi-part dari `--flat-playlist` hanya berisi URL, tanpa judul. Part dilabeli "P1", "P2", dan seterusnya.
- Playlist tidak membawa thumbnail maupun durasi; keduanya diambil dari analisis part pertama.
- Video terhapus dan dibatasi wilayah bisa menghasilkan pesan yang sama.

**T15 (22 Desember 2026, uji di Windows 11 dengan `.exe` debug)**

- Lolos: link tidak valid, analisis video biasa dan multi-part, dua download bersamaan dengan progress, batal, tutup jendela saat download (tidak ada `yt-dlp`/`ffmpeg` tersisa), audio MP3 sampai selesai, halaman Pengaturan.
- Ditemukan dan diperbaiki: video vertikal tampil sebagai "1920p"; resolusi sekarang dihitung dari sisi terpendek.
- Belum diuji manual: dialog pilih folder/file.

**v1.1 (22 Desember 2026)**

- Cookies, subtitle/danmaku, riwayat, dan update `yt-dlp` selesai; `flutter analyze` dan test bersih.
- Diuji ke Bilibili: unduhan danmaku. `yt-dlp -U` diuji pada salinan `.exe` (2025.01.15 ke 2026.12.12).
- Belum diuji: login dengan akun sungguhan (cookies.txt/Firefox), file subtitle `.srt`, dan tampilan baru secara manual.

**T18 (22 Desember 2026)**

- `.exe` release: analisis `b23.tv`, unduhan 1080p (1908x1080, H.264 + AAC), dan "Buka folder" berhasil.
