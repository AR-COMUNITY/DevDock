# Fase 08 • Cloudflare
Kerjakan fase 08 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-07.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/05-mobile-home.png, references/06-desktop-aoyami.png, references/08-desktop-dns.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Temukan account dan zone, tautkan domain ke project melalui preview. Terapkan list/search DNS paginated, edit samping desktop dan full screen mobile.
2. Implementasikan validasi record A AAAA CNAME MX TXT, priority, TTL, proxy dan preserved fields. Lakukan reread sebelum diff. Tambah create/update/delete terkonfirmasi sesuai scope.
3. Sediakan purge terbatas serta inventaris Pages, Workers dan Tunnel hanya untuk kemampuan terverifikasi. Tampilkan alasan fallback.

## Bukti penerimaan
Uji E F I, bentuk IP salah, proxy unsupported, perubahan bersamaan dan batch partial. Golden 08 dan viewport 390. Tidak ada mutasi DNS live.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-08.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
