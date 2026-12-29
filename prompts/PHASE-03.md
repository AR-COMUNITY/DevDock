# Fase 03 • Data lokal dan vault
Kerjakan fase 03 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-02.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/07-mobile-services.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Implementasikan schema Drift, constraint dan migrasi dari docs/ARCHITECTURE.md. Buat repository transaksi workspace, project, env, resource dan binding. Seed demo dari JSON, database demo terisolasi.
2. Buat vault interface, fake untuk tes, adapter OS tervalidasi, app lock, timeout resume, disconnect, ekspor metadata versioned dan restore atomik. Kunci data saat vault tak tersedia.
3. Bangun Settings 07C, konfirmasi restore, penanganan cancel dan error. Jangan menyimpan token di Drift.

## Bukti penerimaan
Uji migrasi, kegagalan vault, cleanup orphan, relasi lintas workspace ditolak, restart, skenario D H J dan golden 07C.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-03.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
