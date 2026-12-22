# Design: Bilibili Downloader

Dokumen pendamping [PRD.md](PRD.md). Langkah kerjanya ada di [Task.md](Task.md).

## 1. Arsitektur

```
UI (widgets)  ->  Controller (ChangeNotifier)  ->  Service  ->  Process: yt-dlp -> ffmpeg
```

State memakai `ChangeNotifier` dan `ListenableBuilder` bawaan Flutter. Aplikasi sekecil ini belum butuh library state management.

## 2. Struktur folder

```
lib/
  main.dart
  app/theme.dart
  models/          video_info.dart, download_task.dart, settings.dart
  services/        binary_locator.dart, ytdlp_service.dart, progress_parser.dart,
                   error_mapper.dart, url_validator.dart, settings_store.dart
  controllers/     analyze_controller.dart, queue_controller.dart
  screens/         home_screen.dart, settings_screen.dart
  widgets/         url_bar.dart, video_card.dart, part_list.dart, queue_tile.dart
test/              satu file test per parser/service
```

## 3. Model data

- `VideoInfo`: id, title, uploader, thumbnailUrl, duration, `List<VideoPart>`, `List<int> heights` (sisi terpendek).
- `VideoPart`: index, title, url, duration.
- `DownloadTask`: id, url, title, quality, outputDir, status, percent, speed, eta, filePath, errorMessage.
- `status`: `queued -> downloading -> merging -> done`, atau `failed` / `cancelled`.

## 4. Integrasi yt-dlp

`Process.start` dengan daftar argumen (tanpa `runInShell`). Semua pemanggilan memakai `--ignore-config --encoding utf-8`, dan URL diletakkan setelah `--`.

**Analisis**

```
yt-dlp --ignore-config --encoding utf-8 -J --flat-playlist -- <url>
```

Untuk video multi-part, hasilnya berupa playlist tanpa daftar format. Daftar resolusi diambil dengan analisis kedua pada part pertama.

**Download video**

```
yt-dlp --ignore-config --encoding utf-8 --newline --no-playlist
  -f "bv*+ba/b" -S "res:H,vcodec:h264" --merge-output-format mp4
  --ffmpeg-location <dir> -P <outputDir> -o "%(title).150B [%(id)s].%(ext)s" --windows-filenames
  --progress --progress-template "download:PROG|%(progress.downloaded_bytes)s|%(progress.total_bytes)s|%(progress.total_bytes_estimate)s|%(progress.speed)s|%(progress.eta)s"
  --print "after_move:FILE|%(filepath)s"
  -- <partUrl>
```

**Subtitle dan danmaku:** `--write-subs --sub-langs` (`all`, `all,-danmaku`, atau `danmaku`). Disimpan sebagai file terpisah. Subtitle butuh login; danmaku tetap XML.

**Audio saja:** ganti opsi format dengan `-f ba -x --audio-format mp3`.

Catatan:

- `res` adalah sisi terpendek video, sehingga video vertikal 1080x1920 dihitung 1080p.
- Video dan audio diunduh terpisah, jadi persentase kembali ke 0 untuk stream kedua. Parser menampilkan tahap "Video" lalu "Audio".
- Baris `[Merger]` mengubah status menjadi `merging`.
- Nilai `NA` pada progress diperlakukan sebagai tidak diketahui.
- Batal memakai `taskkill /PID <pid> /T /F` agar `ffmpeg` turunan ikut berhenti. File `.part` dibiarkan supaya bisa dilanjutkan.

Riwayat download selesai disimpan di `history.json` (maksimal 200, terbaru di depan).

## 5. Pencarian binary

Urutan: path manual di Pengaturan, folder `bin/` di sebelah `.exe`, `PATH`, lalu alias WinGet.

Tombol "Perbarui" di Pengaturan menjalankan `yt-dlp -U`. Untuk pemasangan WinGet, versi yang dicatat WinGet tidak ikut berubah.

## 6. Penanganan error

`error_mapper.dart` mencocokkan stderr ke kategori: URL tidak didukung, butuh login/premium, dibatasi wilayah, video tidak ada, ditolak server (HTTP 412/403), jaringan, disk penuh, lainnya. Polanya disusun dari keluaran nyata yang dikumpulkan di T0.

## 7. Keamanan

- Host URL dibatasi ke `bilibili.com`, `b23.tv`, dan `bilibili.tv`.
- Nama file disanitasi oleh `yt-dlp` (`--windows-filenames`).
- Log tidak menyimpan isi cookies; baris cookies rusak yang dikutip `yt-dlp` dibuang dari detail error.
- Login memakai `--cookies <file>` atau `--cookies-from-browser firefox`. Yang disimpan hanya path file. `yt-dlp` dapat menulis ulang file cookies tersebut.

## 8. Desain UI

Satu layar utama, lebar minimum sekitar 800 px, Material 3, mengikuti tema terang/gelap sistem.

**Warna dasar: pink** (`#FB7299`, pink khas Bilibili). Dipakai sebagai `seedColor` di `ColorScheme.fromSeed`, sehingga latar, kartu, app bar, tombol, dan progress bar bernuansa pink, bukan hanya aksen.

| Peran | Tema terang | Tema gelap |
|-------|-------------|------------|
| Utama (tombol, progress bar) | `#FB7299` | `#FB7299` |
| Latar layar | `#FFF5F8` | `#1F1418` |
| Kartu | `#FFE4EC` | `#2E1D23` |
| Teks di atas pink | `#3E0018` | `#3E0018` |

Teks di atas tombol pink memakai warna gelap karena teks putih di atas `#FB7299` kurang kontras.

```
+--------------------------------------------------------------+
| Bilibili Downloader                              [Pengaturan] |
+--------------------------------------------------------------+
| [ Tempel link Bilibili di sini...        ] [Tempel] [Analisis]|
|                                                              |
| +----------+  Judul video                                    |
| | thumbnail|  Uploader - 12:34                               |
| +----------+  Kualitas [1080p v]        [ Download ]         |
|               Part: [x] P1  [x] P2  [ ] P3   (pilih semua)   |
|                                                              |
| Antrean                                                      |
|  Judul A   [########------] 58%  4.2 MB/s  0:40      [Batal] |
|  Judul B   Selesai                             [Buka folder] |
|  Judul C   Gagal: butuh login           [Detail]   [Ulangi]  |
+--------------------------------------------------------------+
```

| Keadaan | Tampilan |
|---------|----------|
| Kosong | Petunjuk singkat cara menempel link. |
| Menganalisis | Indikator loading, tombol Analisis nonaktif. |
| Error analisis | Pesan di bawah kolom URL, tombol "Coba lagi". |
| Dependensi hilang | Banner di atas berisi perintah pemasangan dan tombol "Cek ulang". |

Halaman Pengaturan: folder tujuan, kualitas bawaan, path `yt-dlp` dan `ffmpeg`, versi keduanya.

## 9. Dependensi Dart

| Paket | Guna |
|-------|------|
| `path_provider` | Lokasi folder Downloads dan data aplikasi |
| `file_selector` | Dialog pilih folder |
| `path` | Manipulasi path |

Pengaturan disimpan sebagai satu file JSON, tanpa database. `material_ui` yang sudah ada tetap dipakai.

## 10. Testing

- Unit test: validasi URL, parsing JSON metadata (dari fixture), parsing progress, pemetaan error, penyusunan argumen, antrean (dengan proses tiruan).
- Widget test: layar utama untuk keadaan kosong, hasil analisis, dan error. Test counter lama dihapus.
- Uji manual: satu video biasa, satu multi-part, satu audio saja, satu batal di tengah, satu link tidak valid.

## 11. Alternatif yang dipertimbangkan

Memanggil API Bilibili langsung dari Dart menghilangkan ketergantungan `yt-dlp`, tetapi penandatanganan request dan perubahan API harus dirawat sendiri. Karena itu dipilih `yt-dlp`.
