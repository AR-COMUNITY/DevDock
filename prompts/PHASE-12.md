# Fase 12 • Database Explorer
Kerjakan fase 12 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-11.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/06-desktop-aoyami.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Prioritaskan PostgreSQL dengan koneksi terpisah yang diverifikasi TLS. Buat navigator schema/tabel, preview berpaginasi dan SQL Editor responsif.
2. Gunakan parameter binding untuk nilai, identifier tervalidasi, limit hasil, timeout, cancel dan transaksi yang sesuai driver. Hindari cache sel sensitif.
3. Gunakan role server terbatas. Matikan SQL bebas dalam read-only. Tampilkan target dan konfirmasi sebelum eksekusi. Dukungan engine lain lewat capability sendiri.

## Bukti penerimaan
Uji database disposable, hasil kosong, banyak kolom, cancel, rollback gagal dan pergantian target. Pastikan log dan clipboard aman.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-12.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
