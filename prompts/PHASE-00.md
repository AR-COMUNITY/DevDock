# Fase 00 • Discovery dan keputusan teknis
Kerjakan fase 00 DevDock di repo aktif sebagai engineer Flutter. Mulai dari inventaris repo. Tidak ada prasyarat implementasi.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/01-mobile-projects.png, references/02-desktop-projects.png, references/03-mobile-youra.png, references/04-desktop-youra.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Inventaris repo, flutter --version, dart --version, flutter doctor -v dan host yang tersedia. Jangan scaffold dulu.
2. Susun docs/DECISIONS.md, docs/COMPATIBILITY.md dan empat matriks provider inti dari template. Cek dokumentasi Flutter, pub.dev dan provider tentang native auth, secure storage, driver SQLite, font, chart, terminal dan dukungan OS. Tandai paket belum pasti.
3. Tetapkan versi yang dapat direproduksi, strategi dependency, package ID sementara untuk debug, batas akses dan urutan deliverable. Jangan meminta token.

## Bukti penerimaan
Buktikan keputusan dengan URL resmi dan tanggal. Bedakan asumsi dan fakta, daftar gap toolchain per host serta langkah pemulihan. Pastikan fondasi demo dapat dimulai tanpa akun.

## Cara menutup fase
Hasil fase ini berupa keputusan dan dokumentasi, tanpa perubahan runtime.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-00.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
