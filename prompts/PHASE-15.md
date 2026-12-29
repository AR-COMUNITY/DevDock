# Fase 15 • Monitoring dan notifikasi
Kerjakan fase 15 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-14.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/02-desktop-projects.png, references/06-desktop-aoyami.png, references/07-mobile-services.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Gabungkan event lintas adapter dengan ID stabil dan timestamp UTC. Bangun timeline, grafik latensi, usage dan biaya berlabel periode, sumber, mata uang dan estimasi.
2. Tambahkan health checks opt-in, foreground sync, notifikasi lokal, izin OS, quiet hours, deduplikasi dan deep link aman.
3. Dokumentasikan batas background per OS. Jangan menjanjikan pemantauan kontinu ketika aplikasi ditutup. Tampilkan last synced dan unavailable, jangan isi nilai palsu.

## Bukti penerimaan
Uji duplikat, jam berbeda, offline, resume, permission denied dan klik notifikasi saat lock. Pastikan lifecycle menghentikan timer.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-15.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
