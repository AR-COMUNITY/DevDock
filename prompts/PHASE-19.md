# Fase 19 • Custom provider dan komunitas
Kerjakan fase 19 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-18.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/01-mobile-projects.png, references/07-mobile-services.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Buat JSON Schema versioned dan contoh adapter dummy untuk list/detail resource. Validasi origin, path relatif, method allowlist, pagination, ukuran dan mapping field.
2. Tambahkan import preview, binding secretRef khusus, capability read-only default dan disable/remove. Hindari eval, binary download dan pemuatan kode remote.
3. Sediakan template paket Dart compile-time, contoh contract tests dan panduan kontribusi adapter. Buat backlog matriks provider perluasan di docs/PROVIDERS.md.

## Bukti penerimaan
Uji schema salah, redirect lintas origin, path escape, cursor loop, respons oversized dan write tanpa policy. Pastikan plugin gagal tidak merusak app.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-19.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
