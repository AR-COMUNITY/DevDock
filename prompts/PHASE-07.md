# Fase 07 • Vercel
Kerjakan fase 07 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-06.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/02-desktop-projects.png, references/03-mobile-youra.png, references/04-desktop-youra.png, references/05-mobile-home.png, references/06-desktop-aoyami.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Bangun discovery per akun dan team, import project, domain, deployment dan build events. Pisahkan target Preview dan Production dari environment lokal.
2. Petakan live alias dan latest attempt, tangani canceled, build berjalan dan log terpotong. Tambahkan sensor log dan polling yang berhenti. Tampilkan env metadata tanpa membocorkan nilai.
3. Implementasikan Edit variables dan Redeploy bila tersedia dengan review target, explicit confirmation dan rekonsiliasi. Cegah retry mutasi otomatis.

## Bukti penerimaan
Reproduksi Youra Failed saat live Ready lalu Aoyami sukses. Uji A F H I, akses read-only, pergantian tim dan log malformed. Bandingkan 03 dan 04.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-07.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
