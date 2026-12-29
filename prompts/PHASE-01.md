# Fase 01 • Fondasi Flutter
Kerjakan fase 01 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-00.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/01-mobile-projects.png, references/02-desktop-projects.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Buat apps/devdock untuk android,windows,linux,macos dengan flutter create pada direktori baru saja. Siapkan pub workspace atau fallback hasil fase 00.
2. Pasang Riverpod, GoRouter, lint dan struktur package minimum. Bangun bootstrap demo dan live terpisah, injeksi clock dan router, fallback error, CI dasar dan petunjuk run dari root.
3. Siapkan shell kosong responsif, navigasi utama, redirect setup dan route invalid. Jangan ulang generate runner yang telah dimodifikasi.

## Bukti penerimaan
Test start, deep link invalid, back dan resize. Jalankan analyze, widget smoke dan build debug di host siap. Catat host lain sebagai untested.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-01.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
