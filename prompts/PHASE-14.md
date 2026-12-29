# Fase 14 • Developer toolbox
Kerjakan fase 14 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-13.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/02-desktop-projects.png, references/06-desktop-aoyami.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Bangun API Client dan WebSocket Client dengan profil khusus tanpa mewarisi header provider. Tampilkan request preview, response terbatas, cancel dan timeout.
2. Tambahkan JSON formatter, JWT viewer berlabel belum diverifikasi, Base64, UUID, regex terbatas, DNS lookup, cron preview, env editor dan Markdown aman.
3. Gunakan input lokal, tanpa history secret, hentikan regex mahal dan nonaktifkan HTML aktif. Akses melalui Tools dan pencarian.

## Bukti penerimaan
Uji roundtrip, input invalid, response besar, disconnect, konten berbahaya dan read-only. Gunakan server lokal dummy.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-14.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
