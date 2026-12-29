# Fase 20 • Audit dan stabilisasi
Kerjakan fase 20 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-19.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/01-mobile-projects.png, references/02-desktop-projects.png, references/03-mobile-youra.png, references/04-desktop-youra.png, references/05-mobile-home.png, references/06-desktop-aoyami.png, references/07-mobile-services.png, references/08-desktop-dns.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Audit jalur izin dari deep link, shortcut, AI, workflow, plugin sampai eksekusi. Review penyimpanan, lifecycle lock, dependency, lisensi, signing dan restore.
2. Jalankan skenario A–K, migrasi, 14 golden, pengujian regresi adapter dan smoke host. Perbaiki temuan di sumbernya, tambah regression test.
3. Buat docs/AUDIT.md dengan severity, langkah reproduksi aman, bukti, status dan batas pengujian. Bedakan risiko release blocking dan backlog.

## Bukti penerimaan
Buktikan tidak ada sentinel bocor dan tidak ada mutasi lintas akun dalam tes. Jika bukti belum lengkap, tandai PARTIAL dan jelaskan dampak rilis.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-20.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
