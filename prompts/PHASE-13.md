# Fase 13 • Object storage
Kerjakan fase 13 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-12.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/06-desktop-aoyami.png, references/07-mobile-services.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Buat port bucket/object dan adapter S3-compatible tervalidasi, Supabase Storage terpisah. Petakan R2 dan B2 hanya setelah cek kompatibilitas.
2. Tampilkan prefix, breadcrumb, list paginated, metadata, upload/download streaming dan progres. Gunakan file picker OS, validasi tujuan, cancel dan cleanup parsial.
3. Konfirmasi overwrite dan delete, jangan log signed URL. Tangani endpoint, region dan akun berbeda.

## Bukti penerimaan
Uji key Unicode, objek kosong, file besar bertahap, jaringan putus, scope terbatas dan path traversal dengan fake.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-13.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
