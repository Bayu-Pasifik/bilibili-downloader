# PRD: Bilibili Downloader

Status: MVP (v1.0) selesai; v1.1 selesai kecuali installer. Tanggal: 22 Desember 2026.

## 1. Latar belakang

Saat dokumen ini dibuat, project masih template counter bawaan Flutter. Belum ada fitur download sama sekali, jadi "membenahi" di sini berarti membangun aplikasinya dari awal di atas project yang sudah ada.

## 2. Tujuan

Aplikasi desktop Windows untuk menyimpan video Bilibili ke komputer: tempel link, pilih kualitas, download. Untuk pemakaian pribadi, tanpa perlu mengetik perintah di terminal.

## 3. Pengguna

Satu orang di Windows 11 yang ingin menonton video secara offline.

## 4. Asumsi (mohon dikoreksi bila salah)

| No | Asumsi |
|----|--------|
| A1 | Target hanya Windows. Folder platform lain dibiarkan, tidak diuji. |
| A2 | Mesin download memakai `yt-dlp` dan `ffmpeg`, bukan implementasi API Bilibili sendiri. |
| A3 | Sasaran utama `bilibili.com` dan `b23.tv`. `bilibili.tv` (versi internasional) hanya "coba saja", tidak dijamin. |
| A4 | Antarmuka berbahasa Indonesia. |
| A5 | Pemakaian pribadi, tidak didistribusikan ke publik. |

## 5. Ruang lingkup

### MVP (v1.0)

| ID | Fitur | Kriteria selesai |
|----|-------|------------------|
| F1 | Tempel dan analisis URL | Link video `BV…`/`av…` atau `b23.tv` menampilkan judul, thumbnail, uploader, durasi. Link tidak valid ditolak dengan pesan jelas. |
| F2 | Pilih kualitas | Hanya resolusi yang benar-benar tersedia yang ditampilkan, ditambah opsi "audio saja". |
| F3 | Video multi-part | Daftar part bisa dicentang satu per satu atau semua. |
| F4 | Antrean download | Persentase, kecepatan, dan sisa waktu tampil. Maksimal 2 download bersamaan. |
| F5 | Batal dan ulangi | Batal menghentikan proses tanpa menyisakan proses `ffmpeg`. Ulangi melanjutkan file parsial. |
| F6 | Folder tujuan | Bisa dipilih, diingat antar sesi, ada tombol "Buka folder". |
| F7 | Cek dependensi | Bila `yt-dlp` atau `ffmpeg` tidak ditemukan, aplikasi memberi tahu cara memasangnya. |
| F8 | Pesan error | Error umum (butuh login, dibatasi wilayah, video dihapus, jaringan) diterjemahkan ke bahasa awam, log asli bisa dilihat. |

### Berikutnya (v1.1)

- Login lewat cookies (file `cookies.txt` atau browser Firefox) untuk kualitas lebih tinggi.
- Subtitle dan danmaku.
- Riwayat download yang tersimpan.
- Update `yt-dlp` dari dalam aplikasi.
- Installer yang sudah membawa `yt-dlp` dan `ffmpeg`.

### Di luar lingkup

- Membongkar DRM atau konten berbayar yang tidak dimiliki akun pengguna.
- Upload, komentar, atau fitur sosial lain.
- Aplikasi mobile atau web.

## 6. Kebutuhan non-fungsional

- UI tetap responsif selama download (proses berjalan terpisah).
- URL tidak pernah dirangkai menjadi string perintah shell.
- Cookies tidak disalin, dicetak ke log, atau dikirim ke mana pun selain oleh `yt-dlp` ke Bilibili.
- Judul beraksara Mandarin tampil dan tersimpan dengan benar.

## 7. Risiko

| Risiko | Dampak | Penanganan |
|--------|--------|------------|
| Bilibili mengubah situsnya | Download gagal | Perbarui `yt-dlp`, tampilkan versinya di Pengaturan. |
| Kualitas tertentu (1080P+, 4K) butuh login atau premium | Opsi tidak muncul | Tanpa login, 1080p tersedia pada video uji T0. Dukungan cookies di v1.1. |
| Cookies Chrome/Edge sering gagal dibaca di Windows | Login tidak jalan | Utamakan `cookies.txt` atau Firefox. |
| Pembatasan wilayah atau rate limit | Sebagian video gagal | Pesan error yang jelas, batasi 2 download bersamaan. |

## 8. Ukuran keberhasilan

1. Dari tempel link sampai download mulai maksimal 3 klik.
2. File hasil bisa diputar, ada video dan audio.
3. Batal tidak meninggalkan proses yang masih hidup.

## 9. Pertanyaan terbuka

1. Perlu 1080p ke atas di v1.0? Kalau ya, fitur login naik ke MVP.
2. Perlu mendownload koleksi/seri atau seluruh video satu channel?
3. Aplikasi akan dibagikan ke orang lain? Kalau ya, installer perlu masuk rencana.
