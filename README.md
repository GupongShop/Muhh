# CodeGlass

Editor kode mini untuk Android bergaya **liquid glass** (Flutter).

## Fitur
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

## Batasan
- Node.js asli tidak ada di Android; kode dijalankan di mesin JS WebView (modul seperti `fs`/`http` belum tersedia).
- `input()` Python tidak didukung. Package Python via Pyodide diunduh dari CDN.
- Highlight komentar/string multi-baris hanya per baris.
